import uuid
from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func

from app.db.session import get_db
from app.api.deps import get_current_user
from app.models.domain import User, Supplier, PurchaseOrder, SupplierReturn, PurchaseOrderItem
from app.models.enums import PurchaseOrderStatus
from app.schemas.domain import (
    SupplierCreate, SupplierUpdate, SupplierInDB,
    SupplierReturnInDB, SupplierOutstandingBalanceResponse
)
from app.schemas.purchasing import PurchaseOrderOut

router = APIRouter()

@router.get("/", response_model=List[SupplierInDB])
async def list_suppliers(
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    query = select(Supplier).where(Supplier.pharmacy_id == current_user.pharmacy_id)
    result = await db.execute(query)
    return result.scalars().all()

@router.post("/", response_model=SupplierInDB, status_code=status.HTTP_201_CREATED)
async def create_supplier(
    supplier_in: SupplierCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    supplier_data = supplier_in.model_dump(exclude={"pharmacy_id"})
    supplier = Supplier(**supplier_data, pharmacy_id=current_user.pharmacy_id)
    db.add(supplier)
    await db.commit()
    await db.refresh(supplier)
    return supplier

@router.get("/{supplier_id}", response_model=SupplierInDB)
async def get_supplier(
    supplier_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    query = select(Supplier).where(
        Supplier.id == supplier_id,
        Supplier.pharmacy_id == current_user.pharmacy_id
    )
    result = await db.execute(query)
    supplier = result.scalar_one_or_none()
    if not supplier:
        raise HTTPException(status_code=404, detail="Supplier not found")
    return supplier

@router.put("/{supplier_id}", response_model=SupplierInDB)
async def update_supplier(
    supplier_id: uuid.UUID,
    supplier_in: SupplierUpdate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    query = select(Supplier).where(
        Supplier.id == supplier_id,
        Supplier.pharmacy_id == current_user.pharmacy_id
    )
    result = await db.execute(query)
    supplier = result.scalar_one_or_none()
    if not supplier:
        raise HTTPException(status_code=404, detail="Supplier not found")
    
    update_data = supplier_in.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(supplier, key, value)
        
    await db.commit()
    await db.refresh(supplier)
    return supplier

@router.delete("/{supplier_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_supplier(
    supplier_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    query = select(Supplier).where(
        Supplier.id == supplier_id,
        Supplier.pharmacy_id == current_user.pharmacy_id
    )
    result = await db.execute(query)
    supplier = result.scalar_one_or_none()
    if not supplier:
        raise HTTPException(status_code=404, detail="Supplier not found")
    
    await db.delete(supplier)
    await db.commit()
    return None

@router.get("/{supplier_id}/purchase-history", response_model=List[PurchaseOrderOut])
async def get_supplier_purchase_history(
    supplier_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    from sqlalchemy.orm import selectinload
    query = select(PurchaseOrder).options(selectinload(PurchaseOrder.items)).where(
        PurchaseOrder.supplier_id == supplier_id,
        PurchaseOrder.pharmacy_id == current_user.pharmacy_id
    ).order_by(PurchaseOrder.created_at.desc())
    result = await db.execute(query)
    return result.scalars().all()

@router.get("/{supplier_id}/return-history", response_model=List[SupplierReturnInDB])
async def get_supplier_return_history(
    supplier_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    from sqlalchemy.orm import selectinload
    query = select(SupplierReturn).options(selectinload(SupplierReturn.items)).where(
        SupplierReturn.supplier_id == supplier_id,
        SupplierReturn.pharmacy_id == current_user.pharmacy_id
    ).order_by(SupplierReturn.return_date.desc())
    result = await db.execute(query)
    return result.scalars().all()

@router.get("/{supplier_id}/outstanding-balance", response_model=SupplierOutstandingBalanceResponse)
async def get_supplier_outstanding_balance(
    supplier_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    # Outstanding balance = sum of received quantities * purchase price for POs that are received but NOT reconciled
    query = (
        select(
            func.sum(
                (PurchaseOrderItem.quantity_received * PurchaseOrderItem.purchase_price) 
                - PurchaseOrderItem.discount 
                + (PurchaseOrderItem.quantity_received * PurchaseOrderItem.purchase_price * PurchaseOrderItem.gst_percent / 100)
            )
        )
        .join(PurchaseOrder, PurchaseOrder.id == PurchaseOrderItem.purchase_order_id)
        .where(
            PurchaseOrder.supplier_id == supplier_id,
            PurchaseOrder.pharmacy_id == current_user.pharmacy_id,
            PurchaseOrder.status == PurchaseOrderStatus.received
        )
    )
    result = await db.execute(query)
    balance = result.scalar() or 0.0
    
    return {"outstanding_balance": float(balance)}
