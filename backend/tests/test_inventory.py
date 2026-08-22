import pytest
import uuid
import datetime
from fastapi import HTTPException

from app.services.inventory_service import get_sellable_batch
from app.models.domain import ProductBatch

class MockSession:
    def __init__(self, batches):
        self.batches = batches

    def execute(self, query):
        class Result:
            def __init__(self, items):
                self.items = items
            def scalars(self):
                class Scalars:
                    def __init__(self, items):
                        self.items = items
                    def all(self):
                        return self.items
                return Scalars(self.items)
        return Result(self.batches)

def create_batch(stock: int, expiry_days: int = None, id_str: str = None):
    b = ProductBatch()
    b.id = uuid.UUID(id_str) if id_str else uuid.uuid4()
    b.current_stock = stock
    b.expiry_date = datetime.date.today() + datetime.timedelta(days=expiry_days) if expiry_days is not None else None
    return b

def test_fefo_single_batch():
    b1 = create_batch(stock=10, expiry_days=30, id_str="00000000-0000-0000-0000-000000000001")
    db = MockSession([b1])
    
    allocations = get_sellable_batch(db, uuid.uuid4(), quantity=5)
    
    assert len(allocations) == 1
    assert allocations[0][0].id == b1.id
    assert allocations[0][1] == 5

def test_fefo_multiple_batches():
    b1 = create_batch(stock=5, expiry_days=10, id_str="00000000-0000-0000-0000-000000000001")
    b2 = create_batch(stock=10, expiry_days=20, id_str="00000000-0000-0000-0000-000000000002")
    db = MockSession([b1, b2]) # Mocking already sorted list as per SQLAlchemy order_by
    
    allocations = get_sellable_batch(db, uuid.uuid4(), quantity=12)
    
    assert len(allocations) == 2
    assert allocations[0][0].id == b1.id
    assert allocations[0][1] == 5
    assert allocations[1][0].id == b2.id
    assert allocations[1][1] == 7

def test_fefo_insufficient_stock():
    b1 = create_batch(stock=5, expiry_days=10)
    db = MockSession([b1])
    
    with pytest.raises(HTTPException) as exc:
        get_sellable_batch(db, uuid.uuid4(), quantity=10)
        
    assert exc.value.status_code == 400
    assert "Insufficient total stock" in exc.value.detail
