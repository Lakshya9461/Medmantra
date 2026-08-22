import uuid
from typing import List, Optional
from datetime import datetime
from pydantic import BaseModel, ConfigDict

# Customer Schemas
class CustomerCreate(BaseModel):
    name: str
    phone: Optional[str] = None
    address: Optional[str] = None

class CustomerUpdate(BaseModel):
    name: Optional[str] = None
    phone: Optional[str] = None
    address: Optional[str] = None

class CustomerOut(BaseModel):
    id: uuid.UUID
    name: str
    phone: Optional[str]
    address: Optional[str]
    credit_balance: float
    loyalty_points: int
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)

# Prescription Schemas
class PrescriptionOut(BaseModel):
    id: uuid.UUID
    customer_id: uuid.UUID
    image_url: str
    uploaded_at: datetime
    notes: Optional[str]

    model_config = ConfigDict(from_attributes=True)

# Reminder Schemas
class ReminderCreate(BaseModel):
    medicine_name: str
    frequency_days: int
    notes: Optional[str] = None

class ReminderOut(BaseModel):
    id: uuid.UUID
    customer_id: uuid.UUID
    medicine_name: str
    frequency_days: int
    next_due_date: datetime
    is_active: bool
    notes: Optional[str]
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)

class RedeemPointsRequest(BaseModel):
    points: int
