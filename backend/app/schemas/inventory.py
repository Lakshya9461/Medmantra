from typing import Optional, List
import uuid
from datetime import datetime
from pydantic import BaseModel, ConfigDict
from app.models.enums import InventoryTransactionType

class InventoryTransactionBase(BaseModel):
    product_batch_id: uuid.UUID
    type: InventoryTransactionType
    quantity_delta: int
    reason: Optional[str] = None
    user_id: Optional[uuid.UUID] = None

class InventoryTransactionCreate(InventoryTransactionBase):
    pass

class InventoryTransactionOut(InventoryTransactionBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime
    
    model_config = ConfigDict(from_attributes=True)

class AdjustmentRequest(BaseModel):
    batch_id: uuid.UUID
    quantity_delta: int
    reason: str

class DamageRequest(BaseModel):
    batch_id: uuid.UUID
    quantity_damaged: int

class StockTakeItem(BaseModel):
    product_id: uuid.UUID
    counted_quantity: int

class StockTakeRequest(BaseModel):
    items: List[StockTakeItem]

class StockTakeVarianceItem(BaseModel):
    product_id: uuid.UUID
    product_name: str
    system_stock: int
    counted_stock: int
    variance: int
    variance_value: float

class StockTakeReport(BaseModel):
    report_id: str
    items: List[StockTakeVarianceItem]
    total_variance_value: float

class StockTakeApplyRequest(BaseModel):
    report_id: str
