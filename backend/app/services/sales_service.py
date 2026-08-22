import uuid
import datetime
from sqlalchemy.orm import Session
from sqlalchemy import select
from fastapi import HTTPException

from app.models.domain import (
    Sale, SaleItem, Product, ScheduleH1Register, SaleStatus
)
from app.models.enums import InventoryTransactionType, ScheduleClassification
from app.schemas.sales import SaleCreateRequest, ReturnRequest
from app.services.inventory_service import get_sellable_batch, record_transaction


def process_sale(db: Session, req: SaleCreateRequest, user_id: uuid.UUID, pharmacy_id: uuid.UUID) -> Sale:
    """Atomic process to create a sale and manage inventory."""
    # 1. Setup the sale
    sale = Sale(
        pharmacy_id=pharmacy_id,
        customer_id=req.customer_id,
        user_id=user_id,
        payment_method=req.payment_method,
        payment_details=req.payment_details,
        discount=req.discount,
        status=SaleStatus.completed,
    )
    db.add(sale)
    db.flush() # get sale.id
    
    subtotal = 0.0
    gst_total = 0.0
    
    for item_req in req.items:
        product = db.get(Product, item_req.product_id)
        if not product or product.pharmacy_id != pharmacy_id:
            raise HTTPException(status_code=400, detail=f"Product {item_req.product_id} not found")
            
        # Check Schedule H1
        if product.schedule_classification in (ScheduleClassification.h1, ScheduleClassification.x):
            if not item_req.h1_data:
                raise HTTPException(status_code=400, detail=f"Product {product.name} requires H1 prescription data")
        
        # 2. FEFO Batch Resolution
        # Returns list of (ProductBatch, allocated_quantity)
        allocations = get_sellable_batch(db, product.id, item_req.quantity)
        
        for batch, qty in allocations:
            # Create SaleItem
            unit_price = product.selling_price or 0.0
            gst_percent = product.gst_percent or 0.0
            
            # Simple line calculation (discount is applied here or proportional)
            # We assume item_req.discount is a total flat discount for this line item, so we apportion it
            proportion = qty / item_req.quantity
            line_discount = item_req.discount * proportion
            
            gross = (unit_price * qty) - line_discount
            gst_amount = gross * (gst_percent / 100.0)
            
            subtotal += gross
            gst_total += gst_amount
            
            sale_item = SaleItem(
                sale_id=sale.id,
                product_batch_id=batch.id,
                quantity=qty,
                unit_price=unit_price,
                discount=line_discount,
                gst_percent=gst_percent,
                line_total=gross + gst_amount,
            )
            db.add(sale_item)
            db.flush() # get sale_item.id
            
            # 3. Deduct Stock via atomic transaction logging
            record_transaction(
                db=db,
                batch_id=batch.id,
                transaction_type=InventoryTransactionType.sale,
                quantity_delta=-qty,
                user_id=user_id,
                reason=f"Sale Invoice"
            )
            
            # 4. Write Schedule H1 Register if applicable
            if product.schedule_classification in (ScheduleClassification.h1, ScheduleClassification.x) and item_req.h1_data:
                h1_reg = ScheduleH1Register(
                    sale_item_id=sale_item.id,
                    patient_name=item_req.h1_data.patient_name,
                    doctor_name=item_req.h1_data.doctor_name,
                    prescription_reference=item_req.h1_data.prescription_reference,
                    quantity_dispensed=qty,
                )
                db.add(h1_reg)
                
    # Finalize totals
    sale.subtotal = subtotal
    sale.gst_total = gst_total
    
    # Bill-level discount applies to the subtotal before GST? 
    # Usually GST is applied after all discounts. The requirements say "applies bill-level discount"
    # To be precise, req.discount is already subtracted from subtotal? No, req.discount is at the cart level.
    # We will just subtract it from grand_total directly for simplicity.
    sale.grand_total = (subtotal + gst_total) - req.discount
    if sale.grand_total < 0:
        sale.grand_total = 0.0
        
    sale.invoice_number = f"INV-{datetime.datetime.now().strftime('%Y%m%d')}-{str(sale.id)[:8].upper()}"
    
    if sale.customer_id:
        import math
        from app.models.domain import Customer
        customer = db.get(Customer, sale.customer_id)
        if customer:
            points = math.floor(sale.grand_total / 100.0)
            customer.loyalty_points += points
            db.add(customer)
            
    return sale


def process_return(db: Session, sale_id: uuid.UUID, req: ReturnRequest, user_id: uuid.UUID, pharmacy_id: uuid.UUID) -> Sale:
    """Restores stock and marks sale status."""
    sale = db.get(Sale, sale_id)
    if not sale or sale.pharmacy_id != pharmacy_id:
        raise HTTPException(status_code=404, detail="Sale not found")
        
    if sale.status in (SaleStatus.returned,):
        raise HTTPException(status_code=400, detail="Sale is already fully returned")
        
    total_returned_qty = 0
    total_sale_qty = sum(item.quantity for item in sale.items)
    
    for return_item in req.items:
        sale_item = db.get(SaleItem, return_item.sale_item_id)
        if not sale_item or sale_item.sale_id != sale_id:
            raise HTTPException(status_code=400, detail=f"SaleItem {return_item.sale_item_id} not found in this sale")
            
        if return_item.quantity_to_return <= 0 or return_item.quantity_to_return > sale_item.quantity:
            raise HTTPException(status_code=400, detail="Invalid return quantity")
            
        # Restore stock
        record_transaction(
            db=db,
            batch_id=sale_item.product_batch_id,
            transaction_type=InventoryTransactionType.return_,
            quantity_delta=return_item.quantity_to_return,
            user_id=user_id,
            reason=req.reason or f"Return for invoice {sale.invoice_number}"
        )
        total_returned_qty += return_item.quantity_to_return
        
    if total_returned_qty >= total_sale_qty:
        sale.status = SaleStatus.returned
    elif total_returned_qty > 0:
        sale.status = SaleStatus.partially_returned
        
    return sale
