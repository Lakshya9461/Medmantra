import uuid
from typing import List, Optional
from datetime import datetime
from pydantic import BaseModel, ConfigDict
from app.models.enums import PurchaseOrderStatus

class PurchaseOrderItemCreate(BaseModel):
    product_id: uuid.UUID
    quantity_ordered: int
    purchase_price: Optional[float] = None
    gst_percent: Optional[float] = None
    discount: Optional[float] = None

class PurchaseOrderCreate(BaseModel):
    supplier_id: uuid.UUID
    items: List[PurchaseOrderItemCreate]

class PurchaseOrderReceiveItem(BaseModel):
    product_id: uuid.UUID
    quantity_received: int
    batch_number: str
    expiry_date: datetime
    purchase_price: float

class PurchaseOrderReceive(BaseModel):
    invoice_number: str
    items: List[PurchaseOrderReceiveItem]

class PurchaseOrderReconcileItem(BaseModel):
    product_id: uuid.UUID
    invoiced_quantity: int
    invoiced_price: float

class PurchaseOrderReconcile(BaseModel):
    items: List[PurchaseOrderReconcileItem]

class PurchaseOrderItemOut(BaseModel):
    id: uuid.UUID
    product_id: uuid.UUID
    quantity_ordered: int
    quantity_received: int
    purchase_price: Optional[float]
    batch_number: Optional[str]
    expiry_date: Optional[datetime]

    model_config = ConfigDict(from_attributes=True)

class PurchaseOrderOut(BaseModel):
    id: uuid.UUID
    supplier_id: uuid.UUID
    status: PurchaseOrderStatus
    invoice_number: Optional[str]
    purchase_date: Optional[datetime]
    created_at: datetime
    items: List[PurchaseOrderItemOut]

    model_config = ConfigDict(from_attributes=True)
