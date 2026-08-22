import uuid
from typing import List, Optional
from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload

from app.db.session import get_db
from app.api.deps import get_current_user
from app.models.domain import User, PurchaseOrder
from app.models.enums import PurchaseOrderStatus
from app.schemas.purchasing import (
    PurchaseOrderCreate, PurchaseOrderOut, PurchaseOrderReceive, PurchaseOrderReconcile
)
from app.services.purchasing_service import (
    create_po, send_po, receive_po, reconcile_po
)

router = APIRouter()

@router.get("/", response_model=List[PurchaseOrderOut])
async def list_pos(
    status: Optional[PurchaseOrderStatus] = Query(None),
    supplier_id: Optional[uuid.UUID] = Query(None),
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    query = select(PurchaseOrder).where(PurchaseOrder.pharmacy_id == current_user.pharmacy_id).options(selectinload(PurchaseOrder.items))
    if status:
        query = query.where(PurchaseOrder.status == status)
    if supplier_id:
        query = query.where(PurchaseOrder.supplier_id == supplier_id)
    
    query = query.order_by(PurchaseOrder.created_at.desc())
    result = await db.execute(query)
    return result.scalars().all()

@router.post("/", response_model=PurchaseOrderOut)
async def create_purchase_order(
    req: PurchaseOrderCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    return await create_po(db, current_user.pharmacy_id, req)

@router.put("/{po_id}/send", response_model=PurchaseOrderOut)
async def send_purchase_order(
    po_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    return await send_po(db, po_id, current_user.pharmacy_id)

@router.post("/{po_id}/receive", response_model=PurchaseOrderOut)
async def receive_purchase_order(
    po_id: uuid.UUID,
    req: PurchaseOrderReceive,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    return await receive_po(db, po_id, current_user.pharmacy_id, current_user.id, req)

@router.post("/{po_id}/reconcile")
async def reconcile_purchase_order(
    po_id: uuid.UUID,
    req: PurchaseOrderReconcile,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    return await reconcile_po(db, po_id, current_user.pharmacy_id, req)
