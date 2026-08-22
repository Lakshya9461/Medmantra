from typing import Optional, List, Dict, Any
import uuid
from datetime import datetime
from pydantic import BaseModel, ConfigDict
from app.models.enums import PaymentMethod, SaleStatus

class ScheduleH1Data(BaseModel):
    patient_name: str
    doctor_name: str
    prescription_reference: Optional[str] = None

class SaleItemRequest(BaseModel):
    product_id: uuid.UUID
    quantity: int
    discount: float = 0.0
    h1_data: Optional[ScheduleH1Data] = None

class SaleCreateRequest(BaseModel):
    customer_id: Optional[uuid.UUID] = None
    items: List[SaleItemRequest]
    discount: float = 0.0
    payment_method: PaymentMethod
    payment_details: Optional[Dict[str, Any]] = None

class SaleItemOut(BaseModel):
    id: uuid.UUID
    product_batch_id: uuid.UUID
    quantity: int
    unit_price: float
    discount: float
    gst_percent: float
    line_total: float
    
    model_config = ConfigDict(from_attributes=True)

class SaleOut(BaseModel):
    id: uuid.UUID
    invoice_number: Optional[str]
    subtotal: float
    discount: float
    gst_total: float
    grand_total: float
    payment_method: PaymentMethod
    payment_details: Optional[Dict[str, Any]] = None
    status: SaleStatus
    created_at: datetime
    items: List[SaleItemOut]
    
    model_config = ConfigDict(from_attributes=True)

class ReturnItemRequest(BaseModel):
    sale_item_id: uuid.UUID
    quantity_to_return: int

class ReturnRequest(BaseModel):
    items: List[ReturnItemRequest]
    reason: Optional[str] = None
