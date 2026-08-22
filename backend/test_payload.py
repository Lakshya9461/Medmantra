from app.schemas.domain import SupplierCreate
from pydantic import ValidationError

payload = {
    "name": "Test Supplier",
    "contact_details": None,
    "gst_number": "5678998755",
    "address": None,
    "drug_license_number": None,
    "payment_terms": None
}

try:
    supplier = SupplierCreate(**payload)
    print("Success:", supplier.model_dump())
except ValidationError as e:
    print("Validation Error:", e.json())
except Exception as e:
    print("Other Error:", e)
