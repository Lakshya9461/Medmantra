import uuid
from typing import List, Optional
from datetime import datetime
from fastapi import HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload

from app.models.domain import (
    PurchaseOrder, PurchaseOrderItem, ProductBatch, InventoryTransaction, Product
)
from app.models.enums import PurchaseOrderStatus, InventoryTransactionType
from app.schemas.purchasing import (
    PurchaseOrderCreate, PurchaseOrderReceive, PurchaseOrderReconcile
)

async def create_po(db: AsyncSession, pharmacy_id: uuid.UUID, data: PurchaseOrderCreate) -> PurchaseOrder:
    po = PurchaseOrder(
        pharmacy_id=pharmacy_id,
        supplier_id=data.supplier_id,
        status=PurchaseOrderStatus.draft,
        purchase_date=datetime.utcnow()
    )
    db.add(po)
    await db.flush()

    for item_data in data.items:
        po_item = PurchaseOrderItem(
            purchase_order_id=po.id,
            product_id=item_data.product_id,
            quantity_ordered=item_data.quantity_ordered,
            purchase_price=item_data.purchase_price,
            gst_percent=item_data.gst_percent,
            discount=item_data.discount
        )
        db.add(po_item)
    
    await db.commit()
    await db.refresh(po, attribute_names=['items'])
    return po

async def send_po(db: AsyncSession, po_id: uuid.UUID, pharmacy_id: uuid.UUID) -> PurchaseOrder:
    result = await db.execute(select(PurchaseOrder).options(selectinload(PurchaseOrder.items)).where(PurchaseOrder.id == po_id, PurchaseOrder.pharmacy_id == pharmacy_id))
    po = result.scalar_one_or_none()
    if not po:
        raise HTTPException(status_code=404, detail="PO not found")
    if po.status != PurchaseOrderStatus.draft:
        raise HTTPException(status_code=400, detail="Only draft POs can be sent")
    
    po.status = PurchaseOrderStatus.sent
    await db.commit()
    await db.refresh(po)
    return po

async def receive_po(db: AsyncSession, po_id: uuid.UUID, pharmacy_id: uuid.UUID, user_id: uuid.UUID, data: PurchaseOrderReceive) -> PurchaseOrder:
    result = await db.execute(select(PurchaseOrder).options(selectinload(PurchaseOrder.items)).where(PurchaseOrder.id == po_id, PurchaseOrder.pharmacy_id == pharmacy_id))
    po = result.scalar_one_or_none()
    if not po:
        raise HTTPException(status_code=404, detail="PO not found")
    if po.status not in (PurchaseOrderStatus.sent, PurchaseOrderStatus.partially_received):
        raise HTTPException(status_code=400, detail="PO must be sent to receive")

    po.invoice_number = data.invoice_number

    # Map items
    items_map = {str(item.product_id): item for item in po.items}
    all_fully_received = True

    for received_item in data.items:
        if str(received_item.product_id) not in items_map:
            raise HTTPException(status_code=400, detail=f"Item {received_item.product_id} not in PO")
        
        po_item = items_map[str(received_item.product_id)]
        
        # Determine how many are actually newly received
        new_qty = received_item.quantity_received - po_item.quantity_received
        if new_qty <= 0:
            continue
        
        po_item.quantity_received = received_item.quantity_received
        if po_item.quantity_received < po_item.quantity_ordered:
            all_fully_received = False
            
        if received_item.purchase_price is not None:
            po_item.purchase_price = received_item.purchase_price

        # Fetch product to see if batch is required
        prod_res = await db.execute(select(Product).where(Product.id == po_item.product_id))
        product = prod_res.scalar_one_or_none()
        
        if not product:
            continue

        if not received_item.batch_number or not received_item.expiry_date:
            raise HTTPException(status_code=400, detail=f"Batch info required for {product.name}")
        
        po_item.batch_number = received_item.batch_number
        po_item.expiry_date = received_item.expiry_date
        
        batch = ProductBatch(
            product_id=product.id,
            batch_number=received_item.batch_number,
            expiry_date=received_item.expiry_date,
            current_stock=new_qty,
            purchase_price_at_batch=po_item.purchase_price
        )
        db.add(batch)
        await db.flush()

        # Record Inventory Transaction for batch
        txn = InventoryTransaction(
            product_batch_id=batch.id,
            type=InventoryTransactionType.purchase,
            quantity_delta=new_qty,
            user_id=user_id,
            reason="PO Received"
        )
        db.add(txn)

    po.status = PurchaseOrderStatus.received if all_fully_received else PurchaseOrderStatus.partially_received
    await db.commit()
    await db.refresh(po)
    return po

async def reconcile_po(db: AsyncSession, po_id: uuid.UUID, pharmacy_id: uuid.UUID, data: PurchaseOrderReconcile) -> dict:
    result = await db.execute(select(PurchaseOrder).options(selectinload(PurchaseOrder.items)).where(PurchaseOrder.id == po_id, PurchaseOrder.pharmacy_id == pharmacy_id))
    po = result.scalar_one_or_none()
    if not po:
        raise HTTPException(status_code=404, detail="PO not found")
    if po.status not in (PurchaseOrderStatus.received, PurchaseOrderStatus.partially_received):
        raise HTTPException(status_code=400, detail="PO must be received to reconcile")
    
    discrepancies = []
    recon_map = {i.product_id: i for i in data.items}

    for po_item in po.items:
        r_item = recon_map.get(po_item.product_id)
        if r_item:
            if r_item.invoiced_quantity != po_item.quantity_received:
                discrepancies.append({
                    "product_id": str(po_item.product_id),
                    "issue": "Quantity Mismatch",
                    "received": po_item.quantity_received,
                    "invoiced": r_item.invoiced_quantity
                })
            if r_item.invoiced_price != po_item.purchase_price:
                discrepancies.append({
                    "product_id": str(po_item.product_id),
                    "issue": "Price Mismatch",
                    "received_price": po_item.purchase_price,
                    "invoiced_price": r_item.invoiced_price
                })
                
    po.status = PurchaseOrderStatus.reconciled
    await db.commit()

    return {
        "status": "reconciled",
        "discrepancies": discrepancies
    }
