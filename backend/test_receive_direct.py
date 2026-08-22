import asyncio
import uuid
from app.db.session import AsyncSessionLocal
from app.services.purchasing_service import receive_po
from app.schemas.purchasing import PurchaseOrderReceive, PurchaseOrderReceiveItem
from datetime import datetime

async def test():
    async with AsyncSessionLocal() as db:
        # Just use dummy IDs from the DB
        from sqlalchemy import select
        from sqlalchemy.orm import selectinload
        from app.models.domain import PurchaseOrder, User
        
        # Get a sent PO
        res = await db.execute(select(PurchaseOrder).options(selectinload(PurchaseOrder.items)).where(PurchaseOrder.status == 'sent'))
        po = res.scalars().first()
        if not po:
            print("No sent PO found")
            return
            
        user_res = await db.execute(select(User))
        user = user_res.scalars().first()
        
        # Build receive data
        items = []
        for item in po.items:
            items.append(PurchaseOrderReceiveItem(
                product_id=item.product_id,
                quantity_received=item.quantity_ordered,
                batch_number="BATCH1",
                expiry_date=datetime.now(),
                purchase_price=100.0
            ))
            
        data = PurchaseOrderReceive(
            invoice_number="12345",
            items=items
        )
        
        try:
            await receive_po(db, po.id, po.pharmacy_id, user.id, data)
            print("Success")
        except Exception as e:
            import traceback
            traceback.print_exc()

asyncio.run(test())
