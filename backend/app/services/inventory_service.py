from typing import List, Tuple, Optional
import uuid
import datetime
from sqlalchemy.orm import Session
from sqlalchemy import select, and_, or_, func
from fastapi import HTTPException

from app.models.domain import InventoryTransaction, ProductBatch, Product
from app.models.enums import InventoryTransactionType

def record_transaction(
    db: Session,
    batch_id: uuid.UUID,
    transaction_type: InventoryTransactionType,
    quantity_delta: int,
    user_id: Optional[uuid.UUID] = None,
    reason: Optional[str] = None
) -> InventoryTransaction:
    """
    Creates an inventory transaction and updates the batch stock.
    WARNING: quantity_delta should be positive for additions, negative for reductions.
    """
    batch = db.get(ProductBatch, batch_id)
    if not batch:
        raise HTTPException(status_code=404, detail="Batch not found")

    # Update stock
    new_stock = batch.current_stock + quantity_delta
    if new_stock < 0:
        raise HTTPException(
            status_code=400, 
            detail=f"Insufficient stock in batch {batch.batchNumber}. Available: {batch.current_stock}, Requested reduction: {abs(quantity_delta)}"
        )
    
    batch.current_stock = new_stock
    
    # Create transaction record
    transaction = InventoryTransaction(
        product_batch_id=batch_id,
        type=transaction_type,
        quantity_delta=quantity_delta,
        reason=reason,
        user_id=user_id
    )
    db.add(transaction)
    
    # Flush to ensure constraints are checked immediately within the ongoing DB transaction
    db.flush()
    return transaction


def get_sellable_batch(
    db: Session,
    product_id: uuid.UUID,
    quantity: int
) -> List[Tuple[ProductBatch, int]]:
    """
    FEFO (First-Expired, First-Out) batch selection algorithm.
    Returns a list of tuples: [(batch, allocated_quantity)]
    """
    if quantity <= 0:
        return []

    today = datetime.date.today()
    
    # Fetch all batches for the product that have stock > 0 and are not expired
    # Order by expiry_date ASC (nulls last)
    query = select(ProductBatch).where(
        and_(
            ProductBatch.product_id == product_id,
            ProductBatch.current_stock > 0,
            or_(
                ProductBatch.expiry_date == None,
                ProductBatch.expiry_date >= today
            )
        )
    ).order_by(ProductBatch.expiry_date.asc().nulls_last())
    
    batches = db.execute(query).scalars().all()
    
    allocations = []
    remaining_quantity = quantity
    
    for batch in batches:
        if remaining_quantity <= 0:
            break
            
        alloc = min(batch.current_stock, remaining_quantity)
        allocations.append((batch, alloc))
        remaining_quantity -= alloc
        
    if remaining_quantity > 0:
        raise HTTPException(
            status_code=400, 
            detail=f"Insufficient total stock. Requested: {quantity}, Missing: {remaining_quantity}"
        )
        
    return allocations
