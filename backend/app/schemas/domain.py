"""Pydantic schemas for the MedMantra domain models."""

from typing import Optional, List, Dict, Any
import uuid
from datetime import datetime, date
from pydantic import BaseModel, ConfigDict, Field, EmailStr

from app.models.enums import (
    UserRole, SubscriptionTier, ScheduleClassification,
    InventoryTransactionType, PurchaseOrderStatus, PaymentMethod,
    SaleStatus, ExpenseCategory
)


# ── Common ───────────────────────────────────────────────────────────────────

class OrmBase(BaseModel):
    """Base for all schemas reading from ORM models."""
    model_config = ConfigDict(from_attributes=True)


# ── Pharmacy ─────────────────────────────────────────────────────────────────

class PharmacyBase(BaseModel):
    name: str
    drug_license_number: Optional[str] = None
    address: Optional[str] = None
    gst_number: Optional[str] = None
    subscription_tier: SubscriptionTier


class PharmacyCreate(PharmacyBase):
    pass


class PharmacyUpdate(PharmacyBase):
    name: Optional[str] = None
    subscription_tier: Optional[SubscriptionTier] = None


class PharmacyInDB(PharmacyBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime


# ── User ─────────────────────────────────────────────────────────────────────

class UserBase(BaseModel):
    name: str
    phone: Optional[str] = None
    email: Optional[EmailStr] = None
    role: UserRole
    pharmacy_id: Optional[uuid.UUID] = None
    is_active: bool = True


class UserCreate(UserBase):
    password: str


class UserUpdate(UserBase):
    name: Optional[str] = None
    role: Optional[UserRole] = None
    is_active: Optional[bool] = None
    password: Optional[str] = None


class UserInDB(UserBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime


# ── Product ──────────────────────────────────────────────────────────────────

class ProductBase(BaseModel):
    pharmacy_id: uuid.UUID
    name: str
    generic_name: Optional[str] = None
    brand_name: Optional[str] = None
    category: Optional[str] = None
    manufacturer: Optional[str] = None
    strength: Optional[str] = None
    dosage_form: Optional[str] = None
    pack_size: Optional[str] = None
    schedule_classification: Optional[ScheduleClassification] = None
    purchase_price: Optional[float] = None
    mrp: Optional[float] = None
    selling_price: Optional[float] = None
    min_selling_price: Optional[float] = None
    gst_percent: Optional[float] = None
    hsn_code: Optional[str] = None
    barcode: Optional[str] = None
    image_url: Optional[str] = None
    prescription_required: bool = False
    min_stock_level: Optional[int] = None
    rack_number: Optional[str] = None
    is_active: bool = True

    # Forecasting Settings
    forecasting_rolling_window_days: int = 30
    forecasting_lead_time_days: int = 7
    forecasting_safety_stock: int = 0


class ProductCreate(ProductBase):
    pass


class ProductUpdate(ProductBase):
    pharmacy_id: Optional[uuid.UUID] = None
    name: Optional[str] = None


class ProductInDB(ProductBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime


# ── Product Batch ────────────────────────────────────────────────────────────

class ProductBatchBase(BaseModel):
    product_id: uuid.UUID
    batch_number: str
    manufacturing_date: Optional[date] = None
    expiry_date: Optional[date] = None
    current_stock: int = 0
    purchase_price_at_batch: Optional[float] = None


class ProductBatchCreate(ProductBatchBase):
    pass


class ProductBatchUpdate(ProductBatchBase):
    product_id: Optional[uuid.UUID] = None
    batch_number: Optional[str] = None


class ProductBatchInDB(ProductBatchBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime


# ── Inventory Transaction ────────────────────────────────────────────────────

class InventoryTransactionBase(BaseModel):
    product_batch_id: uuid.UUID
    type: InventoryTransactionType
    quantity_delta: int
    reason: Optional[str] = None
    user_id: Optional[uuid.UUID] = None


class InventoryTransactionCreate(InventoryTransactionBase):
    pass


class InventoryTransactionInDB(InventoryTransactionBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime


# ── Supplier ─────────────────────────────────────────────────────────────────

class SupplierBase(BaseModel):
    pharmacy_id: uuid.UUID
    name: str
    contact_details: Optional[str] = None
    gst_number: Optional[str] = None
    address: Optional[str] = None
    drug_license_number: Optional[str] = None
    payment_terms: Optional[str] = None
    outstanding_balance: float = 0.0


class SupplierCreate(SupplierBase):
    pharmacy_id: Optional[uuid.UUID] = None


class SupplierUpdate(SupplierBase):
    pharmacy_id: Optional[uuid.UUID] = None
    name: Optional[str] = None


class SupplierInDB(SupplierBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime



class SupplierReturnItemBase(BaseModel):
    product_id: uuid.UUID
    batch_number: Optional[str] = None
    quantity: int
    refund_amount: float = 0.0

class SupplierReturnItemCreate(SupplierReturnItemBase):
    pass

class SupplierReturnItemInDB(SupplierReturnItemBase, OrmBase):
    id: uuid.UUID
    supplier_return_id: uuid.UUID
    created_at: datetime
    updated_at: datetime

class SupplierReturnBase(BaseModel):
    pharmacy_id: uuid.UUID
    supplier_id: uuid.UUID
    reason: Optional[str] = None
    status: str = "pending"
    total_amount: float = 0.0

class SupplierReturnCreate(SupplierReturnBase):
    items: List[SupplierReturnItemCreate]

class SupplierReturnInDB(SupplierReturnBase, OrmBase):
    id: uuid.UUID
    return_date: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime
    items: List[SupplierReturnItemInDB] = []

class SupplierOutstandingBalanceResponse(BaseModel):
    outstanding_balance: float

# ── Purchase Order ───────────────────────────────────────────────────────────

class PurchaseOrderBase(BaseModel):
    pharmacy_id: uuid.UUID
    supplier_id: uuid.UUID
    status: PurchaseOrderStatus = PurchaseOrderStatus.draft
    invoice_number: Optional[str] = None
    purchase_date: Optional[datetime] = None


class PurchaseOrderCreate(PurchaseOrderBase):
    pass


class PurchaseOrderUpdate(PurchaseOrderBase):
    pharmacy_id: Optional[uuid.UUID] = None
    supplier_id: Optional[uuid.UUID] = None


class PurchaseOrderInDB(PurchaseOrderBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime


# ── Purchase Order Item ──────────────────────────────────────────────────────

class PurchaseOrderItemBase(BaseModel):
    purchase_order_id: uuid.UUID
    product_id: uuid.UUID
    batch_number: Optional[str] = None
    expiry_date: Optional[date] = None
    quantity_ordered: int
    quantity_received: int = 0
    purchase_price: Optional[float] = None
    gst_percent: Optional[float] = None
    discount: Optional[float] = None


class PurchaseOrderItemCreate(PurchaseOrderItemBase):
    pass


class PurchaseOrderItemUpdate(PurchaseOrderItemBase):
    purchase_order_id: Optional[uuid.UUID] = None
    product_id: Optional[uuid.UUID] = None
    quantity_ordered: Optional[int] = None


class PurchaseOrderItemInDB(PurchaseOrderItemBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime


# ── Customer ─────────────────────────────────────────────────────────────────

class CustomerBase(BaseModel):
    pharmacy_id: uuid.UUID
    name: str
    phone: Optional[str] = None
    address: Optional[str] = None
    credit_balance: float = 0.0
    loyalty_points: int = 0


class CustomerCreate(CustomerBase):
    pass


class CustomerUpdate(CustomerBase):
    pharmacy_id: Optional[uuid.UUID] = None
    name: Optional[str] = None


class CustomerInDB(CustomerBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime


# ── Prescription ─────────────────────────────────────────────────────────────

class PrescriptionBase(BaseModel):
    customer_id: uuid.UUID
    image_url: str
    notes: Optional[str] = None


class PrescriptionCreate(PrescriptionBase):
    pass


class PrescriptionUpdate(PrescriptionBase):
    customer_id: Optional[uuid.UUID] = None
    image_url: Optional[str] = None


class PrescriptionInDB(PrescriptionBase, OrmBase):
    id: uuid.UUID
    uploaded_at: datetime
    created_at: datetime
    updated_at: datetime


# ── Sale ─────────────────────────────────────────────────────────────────────

class SaleBase(BaseModel):
    pharmacy_id: uuid.UUID
    customer_id: Optional[uuid.UUID] = None
    user_id: uuid.UUID
    invoice_number: Optional[str] = None
    subtotal: float = 0.0
    discount: float = 0.0
    gst_total: float = 0.0
    grand_total: float = 0.0
    payment_method: PaymentMethod
    status: SaleStatus = SaleStatus.completed


class SaleCreate(SaleBase):
    pass


class SaleUpdate(SaleBase):
    pharmacy_id: Optional[uuid.UUID] = None
    user_id: Optional[uuid.UUID] = None
    payment_method: Optional[PaymentMethod] = None


class SaleInDB(SaleBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime


# ── Sale Item ────────────────────────────────────────────────────────────────

class SaleItemBase(BaseModel):
    sale_id: uuid.UUID
    product_batch_id: uuid.UUID
    quantity: int
    unit_price: float
    discount: float = 0.0
    gst_percent: float = 0.0
    line_total: float


class SaleItemCreate(SaleItemBase):
    pass


class SaleItemInDB(SaleItemBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime


# ── Expense ──────────────────────────────────────────────────────────────────

class ExpenseBase(BaseModel):
    pharmacy_id: uuid.UUID
    category: ExpenseCategory
    amount: float
    description: Optional[str] = None


class ExpenseCreate(ExpenseBase):
    date: Optional[datetime] = None


class ExpenseUpdate(ExpenseBase):
    pharmacy_id: Optional[uuid.UUID] = None
    category: Optional[ExpenseCategory] = None
    amount: Optional[float] = None


class ExpenseInDB(ExpenseBase, OrmBase):
    id: uuid.UUID
    date: datetime
    created_at: datetime
    updated_at: datetime


# ── Schedule H1 Register ─────────────────────────────────────────────────────

class ScheduleH1RegisterBase(BaseModel):
    sale_item_id: uuid.UUID
    patient_name: str
    doctor_name: str
    prescription_reference: Optional[str] = None
    quantity_dispensed: int


class ScheduleH1RegisterCreate(ScheduleH1RegisterBase):
    recorded_at: Optional[datetime] = None


class ScheduleH1RegisterInDB(ScheduleH1RegisterBase, OrmBase):
    id: uuid.UUID
    recorded_at: datetime
    created_at: datetime
    updated_at: datetime


# ── Audit Log ────────────────────────────────────────────────────────────────

class AuditLogBase(BaseModel):
    user_id: Optional[uuid.UUID] = None
    action: str
    entity_type: str
    entity_id: Optional[str] = None
    before_value: Optional[Dict[str, Any]] = None
    after_value: Optional[Dict[str, Any]] = None


class AuditLogCreate(AuditLogBase):
    pass


class AuditLogInDB(AuditLogBase, OrmBase):
    id: uuid.UUID
    created_at: datetime
    updated_at: datetime
