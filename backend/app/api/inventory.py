import uuid
from typing import List, Dict
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import select

from app.db.session import get_db
from app.api.deps import get_current_user, require_role
from app.models.domain import User, ProductBatch, InventoryTransaction, Product
from app.models.enums import InventoryTransactionType
from app.schemas.inventory import (
    InventoryTransactionOut, 
    AdjustmentRequest, 
    DamageRequest,
    StockTakeRequest,
    StockTakeReport,
    StockTakeVarianceItem,
    StockTakeApplyRequest
)
from app.services.inventory_service import record_transaction

router = APIRouter()

# In-memory store for stock-take reports. 
# For production, use Redis or save it to a database table.
_stock_take_reports: Dict[str, StockTakeReport] = {}


@router.get("/history/{product_id}", response_model=List[InventoryTransactionOut])
def get_inventory_history(
    product_id: uuid.UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Get the full transaction history for a specific product."""
    query = (
        select(InventoryTransaction)
        .join(ProductBatch)
        .where(
            ProductBatch.product_id == product_id,
            ProductBatch.product.has(pharmacy_id=current_user.pharmacy_id)
        )
        .order_by(InventoryTransaction.created_at.desc())
    )
    transactions = db.execute(query).scalars().all()
    return transactions


@router.post("/adjustments", response_model=InventoryTransactionOut)
def manual_adjustment(
    req: AdjustmentRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(require_role(["owner"]))
):
    """Owner-only: manually adjust stock with a mandatory reason."""
    # Ensure the batch belongs to the owner's pharmacy
    batch = db.get(ProductBatch, req.batch_id)
    if not batch or batch.product.pharmacy_id != current_user.pharmacy_id:
        raise HTTPException(status_code=404, detail="Batch not found")

    try:
        tx = record_transaction(
            db=db,
            batch_id=req.batch_id,
            transaction_type=InventoryTransactionType.adjustment,
            quantity_delta=req.quantity_delta,
            user_id=current_user.id,
            reason=req.reason
        )
        db.commit()
        db.refresh(tx)
        return tx
    except HTTPException as e:
        db.rollback()
        raise e


@router.post("/damage", response_model=InventoryTransactionOut)
def report_damage(
    req: DamageRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Report damaged items, removing them from sellable stock."""
    if req.quantity_damaged <= 0:
        raise HTTPException(status_code=400, detail="Damaged quantity must be positive")
        
    batch = db.get(ProductBatch, req.batch_id)
    if not batch or batch.product.pharmacy_id != current_user.pharmacy_id:
        raise HTTPException(status_code=404, detail="Batch not found")

    try:
        tx = record_transaction(
            db=db,
            batch_id=req.batch_id,
            transaction_type=InventoryTransactionType.damage,
            quantity_delta=-req.quantity_damaged,
            user_id=current_user.id,
            reason="Damaged item write-off"
        )
        db.commit()
        db.refresh(tx)
        return tx
    except HTTPException as e:
        db.rollback()
        raise e


@router.post("/stock-take", response_model=StockTakeReport)
def generate_stock_take(
    req: StockTakeRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """
    Step 1 of physical count. 
    Accepts counted quantities, compares to system stock, returns variance report.
    """
    variances = []
    total_value = 0.0
    
    for item in req.items:
        # Get total system stock for this product
        product = db.get(Product, item.product_id)
        if not product or product.pharmacy_id != current_user.pharmacy_id:
            continue
            
        system_stock = sum(b.current_stock for b in product.batches)
        variance = item.counted_quantity - system_stock
        
        # Approximate variance value using selling_price
        val = variance * (product.selling_price or 0.0)
        total_value += val
        
        variances.append(StockTakeVarianceItem(
            product_id=product.id,
            product_name=product.name,
            system_stock=system_stock,
            counted_stock=item.counted_quantity,
            variance=variance,
            variance_value=val
        ))
        
    report = StockTakeReport(
        report_id=str(uuid.uuid4()),
        items=variances,
        total_variance_value=total_value
    )
    
    # Save to memory cache
    _stock_take_reports[report.report_id] = report
    return report


@router.post("/stock-take/apply")
def apply_stock_take(
    req: StockTakeApplyRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(require_role(["owner", "staff"]))
):
    """
    Step 2 of physical count.
    Applies the variances generated in Step 1 as actual stock adjustments.
    """
    report = _stock_take_reports.get(req.report_id)
    if not report:
        raise HTTPException(status_code=404, detail="Report not found or expired")
        
    try:
        for item in report.items:
            if item.variance == 0:
                continue
                
            product = db.get(Product, item.product_id)
            if not product:
                continue
                
            variance_remaining = item.variance
            
            # If negative variance (lost stock), remove from oldest batches first (FEFO)
            if variance_remaining < 0:
                # Sort batches oldest expiry first
                batches = sorted(
                    [b for b in product.batches if b.current_stock > 0],
                    key=lambda x: x.expiry_date or datetime.date.max
                )
                
                for batch in batches:
                    if variance_remaining == 0:
                        break
                        
                    # How much can we remove from this batch?
                    qty_to_remove = min(batch.current_stock, abs(variance_remaining))
                    
                    record_transaction(
                        db=db,
                        batch_id=batch.id,
                        transaction_type=InventoryTransactionType.adjustment,
                        quantity_delta=-qty_to_remove,
                        user_id=current_user.id,
                        reason=f"Stock-Take Variance: {req.report_id}"
                    )
                    variance_remaining += qty_to_remove
                    
            # If positive variance (found stock), add to newest batch (or first available)
            elif variance_remaining > 0:
                batches = sorted(
                    product.batches,
                    key=lambda x: x.expiry_date or datetime.date.max,
                    reverse=True # Newest first
                )
                
                target_batch = batches[0] if batches else None
                if not target_batch:
                    # If product has NO batches at all, we can't really add stock without a batch number.
                    # This edge case might require creating a "default" batch or skipping.
                    continue
                    
                record_transaction(
                    db=db,
                    batch_id=target_batch.id,
                    transaction_type=InventoryTransactionType.adjustment,
                    quantity_delta=variance_remaining,
                    user_id=current_user.id,
                    reason=f"Stock-Take Variance: {req.report_id}"
                )
                
        db.commit()
        # Clean up cache
        del _stock_take_reports[req.report_id]
        return {"status": "success", "applied": len(report.items)}
        
    except HTTPException as e:
        db.rollback()
        raise e
