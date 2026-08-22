from pydantic import BaseModel
from typing import Optional
import uuid

class SupplierBase(BaseModel):
    pharmacy_id: uuid.UUID
    name: str
    contact_details: Optional[str] = None

class SupplierCreate(SupplierBase):
    pharmacy_id: Optional[uuid.UUID] = None

try:
    s = SupplierCreate(name="Test")
    print("Success:", s.model_dump())
except Exception as e:
    print("Error:", e)
