from datetime import datetime, date, timedelta
from typing import Dict, List, Optional
import uuid
from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, update
from pydantic import BaseModel

from app.api.auth import get_current_user
from app.db.session import get_db
from app.models.domain import User, ProductBatch, SupplierReturn, SupplierReturnItem, InventoryTransaction, InventoryTransactionType

router = APIRouter(prefix="/expiry", tags=["expiry"])

class BatchAlertResponse(BaseModel):
    batch_id: uuid.UUID
    product_name: str
    batch_number: str
    expiry_date: date
    days_remaining: int
    current_stock: int

class ExpiryAlertsResponse(BaseModel):
    buckets: Dict[str, List[BatchAlertResponse]]

class ReturnItemReq(BaseModel):
    batch_id: uuid.UUID
    quantity: int

class ReturnToSupplierReq(BaseModel):
    supplier_id: uuid.UUID
    batches: List[ReturnItemReq]
    reason: Optional[str] = None

class ClearanceDiscountReq(BaseModel):
    batch_ids: List[uuid.UUID]
    discount_percent: float

@router.get("/alerts", response_model=ExpiryAlertsResponse)
async def get_expiry_alerts(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    from app.models.domain import Product
    # Fetch all batches with expiry dates and stock > 0
    stmt = select(ProductBatch, Product).join(Product).where(
        ProductBatch.current_stock > 0,
        ProductBatch.expiry_date.is_not(None),
        Product.pharmacy_id == current_user.pharmacy_id
    )
    result = await db.execute(stmt)
    records = result.all()
    
    buckets = {
        "180": [],
        "90": [],
        "60": [],
        "30": [],
        "15": [],
        "expired": []
    }
    
    today = date.today()
    
    for batch, product in records:
        days_remaining = (batch.expiry_date - today).days
        item = BatchAlertResponse(
            batch_id=batch.id,
            product_name=product.name,
            batch_number=batch.batch_number,
            expiry_date=batch.expiry_date,
            days_remaining=days_remaining,
            current_stock=batch.current_stock
        )
        
        if days_remaining <= 0:
            buckets["expired"].append(item)
        elif days_remaining <= 15:
            buckets["15"].append(item)
        elif days_remaining <= 30:
            buckets["30"].append(item)
        elif days_remaining <= 60:
            buckets["60"].append(item)
        elif days_remaining <= 90:
            buckets["90"].append(item)
        elif days_remaining <= 180:
            buckets["180"].append(item)
            
    return ExpiryAlertsResponse(buckets=buckets)

@router.get("/clearance-list", response_model=List[BatchAlertResponse])
async def get_clearance_list(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    from app.models.domain import Product
    today = date.today()
    threshold = today + timedelta(days=60)
    
    stmt = select(ProductBatch, Product).join(Product).where(
        ProductBatch.current_stock > 0,
        ProductBatch.expiry_date <= threshold,
        ProductBatch.expiry_date > today,
        Product.pharmacy_id == current_user.pharmacy_id
    )
    result = await db.execute(stmt)
    records = result.all()
    
    res = []
    for batch, product in records:
        days_remaining = (batch.expiry_date - today).days
        res.append(BatchAlertResponse(
            batch_id=batch.id,
            product_name=product.name,
            batch_number=batch.batch_number,
            expiry_date=batch.expiry_date,
            days_remaining=days_remaining,
            current_stock=batch.current_stock
        ))
    return res

@router.post("/return-to-supplier")
async def return_to_supplier(
    req: ReturnToSupplierReq,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    new_return = SupplierReturn(
        pharmacy_id=current_user.pharmacy_id,
        supplier_id=req.supplier_id,
        reason=req.reason or "Expiring batches",
        status="pending"
    )
    db.add(new_return)
    await db.flush()
    
    for item in req.batches:
        stmt = select(ProductBatch).where(ProductBatch.id == item.batch_id)
        res = await db.execute(stmt)
        batch = res.scalar_one_or_none()
        if not batch:
            continue
            
        ret_item = SupplierReturnItem(
            supplier_return_id=new_return.id,
            product_id=batch.product_id,
            batch_number=batch.batch_number,
            quantity=item.quantity,
            refund_amount=0.0 # Will be calculated/reconciled later
        )
        db.add(ret_item)
        
        # Deduct stock and add transaction
        batch.current_stock -= item.quantity
        txn = InventoryTransaction(
            product_batch_id=batch.id,
            type=InventoryTransactionType.return_,
            quantity_delta=-item.quantity,
            reason="Returned to supplier via expiry dashboard",
            user_id=current_user.id
        )
        db.add(txn)
        
    await db.commit()
    return {"message": "Return list generated", "return_id": new_return.id}

@router.post("/clearance-discount")
async def apply_clearance_discount(
    req: ClearanceDiscountReq,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    stmt = update(ProductBatch).where(
        ProductBatch.id.in_(req.batch_ids)
    ).values(clearance_discount_percent=req.discount_percent)
    await db.execute(stmt)
    await db.commit()
    return {"message": "Discounts applied successfully"}

@router.post("/disposal")
async def record_disposal(
    batch_id: uuid.UUID = Form(...),
    quantity: int = Form(...),
    witness_name: str = Form(...),
    photo: UploadFile = File(...),
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    # In a real app, upload the photo to S3/R2 and get URL.
    # We will simulate the URL for now.
    photo_url = f"https://storage.medmantra.com/disposals/{uuid.uuid4()}_{photo.filename}"
    
    stmt = select(ProductBatch).where(ProductBatch.id == batch_id)
    res = await db.execute(stmt)
    batch = res.scalar_one_or_none()
    if not batch:
        raise HTTPException(status_code=404, detail="Batch not found")
        
    if batch.current_stock < quantity:
        raise HTTPException(status_code=400, detail="Not enough stock")
        
    batch.current_stock -= quantity
    
    txn = InventoryTransaction(
        product_batch_id=batch.id,
        type=InventoryTransactionType.expired,
        quantity_delta=-quantity,
        reason=f"Disposed by {current_user.name}",
        reference_document_url=photo_url,
        witness_name=witness_name,
        user_id=current_user.id
    )
    db.add(txn)
    await db.commit()
    
    return {"message": "Disposal recorded successfully", "photo_url": photo_url}
