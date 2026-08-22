"""All domain models for the MedMantra schema."""

from __future__ import annotations
from typing import Optional, List
import uuid
from datetime import datetime

from sqlalchemy import (
    String,
    Boolean,
    Float,
    Integer,
    ForeignKey,
    Enum,
    DateTime,
    Text,
    Date
)
from sqlalchemy.orm import Mapped, mapped_column, relationship
from sqlalchemy.dialects.postgresql import JSONB

from app.db.base import Base, TimestampMixin
from app.models.enums import (
    UserRole,
    SubscriptionTier,
    ScheduleClassification,
    InventoryTransactionType,
    PurchaseOrderStatus,
    PaymentMethod,
    SaleStatus,
    ExpenseCategory
)


def uuid_gen() -> uuid.UUID:
    return uuid.uuid4()


class Pharmacy(Base, TimestampMixin):
    __tablename__ = "pharmacies"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    drug_license_number: Mapped[Optional[str]] = mapped_column(String(255))
    address: Mapped[Optional[str]] = mapped_column(Text)
    gst_number: Mapped[Optional[str]] = mapped_column(String(50))
    subscription_tier: Mapped[SubscriptionTier] = mapped_column(Enum(SubscriptionTier), nullable=False)
    
    users: Mapped[List["User"]] = relationship(back_populates="pharmacy")
    products: Mapped[List["Product"]] = relationship(back_populates="pharmacy")
    suppliers: Mapped[List["Supplier"]] = relationship(back_populates="pharmacy")
    purchase_orders: Mapped[List["PurchaseOrder"]] = relationship(back_populates="pharmacy")
    customers: Mapped[List["Customer"]] = relationship(back_populates="pharmacy")
    sales: Mapped[List["Sale"]] = relationship(back_populates="pharmacy")
    expenses: Mapped[List["Expense"]] = relationship(back_populates="pharmacy")


class User(Base, TimestampMixin):
    __tablename__ = "users"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    phone: Mapped[Optional[str]] = mapped_column(String(50))
    email: Mapped[Optional[str]] = mapped_column(String(255), unique=True, index=True)
    password_hash: Mapped[str] = mapped_column(String(255), nullable=False)
    role: Mapped[UserRole] = mapped_column(Enum(UserRole), nullable=False)
    pharmacy_id: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("pharmacies.id"))
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)

    pharmacy: Mapped[Optional["Pharmacy"]] = relationship(back_populates="users")
    inventory_transactions: Mapped[List["InventoryTransaction"]] = relationship(back_populates="user")
    sales: Mapped[List["Sale"]] = relationship(back_populates="user")
    audit_logs: Mapped[List["AuditLog"]] = relationship(back_populates="user")


class Product(Base, TimestampMixin):
    __tablename__ = "products"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    pharmacy_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("pharmacies.id"), index=True)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    generic_name: Mapped[Optional[str]] = mapped_column(String(255))
    brand_name: Mapped[Optional[str]] = mapped_column(String(255))
    category: Mapped[Optional[str]] = mapped_column(String(100))
    manufacturer: Mapped[Optional[str]] = mapped_column(String(255))
    strength: Mapped[Optional[str]] = mapped_column(String(50))
    dosage_form: Mapped[Optional[str]] = mapped_column(String(50))
    pack_size: Mapped[Optional[str]] = mapped_column(String(50))
    schedule_classification: Mapped[Optional[ScheduleClassification]] = mapped_column(Enum(ScheduleClassification))
    purchase_price: Mapped[Optional[float]] = mapped_column(Float)
    mrp: Mapped[Optional[float]] = mapped_column(Float)
    selling_price: Mapped[Optional[float]] = mapped_column(Float)
    min_selling_price: Mapped[Optional[float]] = mapped_column(Float)
    gst_percent: Mapped[Optional[float]] = mapped_column(Float)
    hsn_code: Mapped[Optional[str]] = mapped_column(String(50))
    barcode: Mapped[Optional[str]] = mapped_column(String(255), index=True)
    image_url: Mapped[Optional[str]] = mapped_column(Text)
    prescription_required: Mapped[bool] = mapped_column(Boolean, default=False)
    min_stock_level: Mapped[Optional[int]] = mapped_column(Integer)
    rack_number: Mapped[Optional[str]] = mapped_column(String(50))
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)

    # Forecasting Settings
    forecasting_rolling_window_days: Mapped[int] = mapped_column(Integer, default=30)
    forecasting_lead_time_days: Mapped[int] = mapped_column(Integer, default=7)
    forecasting_safety_stock: Mapped[int] = mapped_column(Integer, default=0)

    pharmacy: Mapped["Pharmacy"] = relationship(back_populates="products")
    batches: Mapped[List["ProductBatch"]] = relationship(back_populates="product")
    purchase_order_items: Mapped[List["PurchaseOrderItem"]] = relationship(back_populates="product")


class ProductBatch(Base, TimestampMixin):
    __tablename__ = "product_batches"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    product_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("products.id"), index=True)
    batch_number: Mapped[str] = mapped_column(String(100), nullable=False)
    manufacturing_date: Mapped[Optional[datetime]] = mapped_column(Date)
    expiry_date: Mapped[Optional[datetime]] = mapped_column(Date, index=True)
    current_stock: Mapped[int] = mapped_column(Integer, default=0)
    purchase_price_at_batch: Mapped[Optional[float]] = mapped_column(Float)
    clearance_discount_percent: Mapped[Optional[float]] = mapped_column(Float)

    product: Mapped["Product"] = relationship(back_populates="batches")
    transactions: Mapped[List["InventoryTransaction"]] = relationship(back_populates="batch")
    sale_items: Mapped[List["SaleItem"]] = relationship(back_populates="batch")


class InventoryTransaction(Base, TimestampMixin):
    __tablename__ = "inventory_transactions"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    product_batch_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("product_batches.id"), index=True)
    type: Mapped[InventoryTransactionType] = mapped_column(Enum(InventoryTransactionType), nullable=False)
    quantity_delta: Mapped[int] = mapped_column(Integer, nullable=False)
    reason: Mapped[Optional[str]] = mapped_column(Text)
    reference_document_url: Mapped[Optional[str]] = mapped_column(Text)
    witness_name: Mapped[Optional[str]] = mapped_column(String(255))
    user_id: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("users.id"))

    batch: Mapped["ProductBatch"] = relationship(back_populates="transactions")
    user: Mapped[Optional["User"]] = relationship(back_populates="inventory_transactions")


class Supplier(Base, TimestampMixin):
    __tablename__ = "suppliers"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    pharmacy_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("pharmacies.id"), index=True)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    contact_details: Mapped[Optional[str]] = mapped_column(Text)
    gst_number: Mapped[Optional[str]] = mapped_column(String(50))
    address: Mapped[Optional[str]] = mapped_column(Text)
    drug_license_number: Mapped[Optional[str]] = mapped_column(String(255))
    payment_terms: Mapped[Optional[str]] = mapped_column(String(255))
    outstanding_balance: Mapped[float] = mapped_column(Float, default=0.0)

    pharmacy: Mapped["Pharmacy"] = relationship(back_populates="suppliers")
    purchase_orders: Mapped[List["PurchaseOrder"]] = relationship(back_populates="supplier")
    returns: Mapped[List["SupplierReturn"]] = relationship(back_populates="supplier")


class PurchaseOrder(Base, TimestampMixin):
    __tablename__ = "purchase_orders"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    pharmacy_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("pharmacies.id"), index=True)
    supplier_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("suppliers.id"))
    status: Mapped[PurchaseOrderStatus] = mapped_column(Enum(PurchaseOrderStatus), default=PurchaseOrderStatus.draft)
    invoice_number: Mapped[Optional[str]] = mapped_column(String(100))
    purchase_date: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))

    pharmacy: Mapped["Pharmacy"] = relationship(back_populates="purchase_orders")
    supplier: Mapped["Supplier"] = relationship(back_populates="purchase_orders")
    items: Mapped[List["PurchaseOrderItem"]] = relationship(back_populates="purchase_order")


class PurchaseOrderItem(Base, TimestampMixin):
    __tablename__ = "purchase_order_items"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    purchase_order_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("purchase_orders.id"), index=True)
    product_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("products.id"))
    batch_number: Mapped[Optional[str]] = mapped_column(String(100))
    expiry_date: Mapped[Optional[datetime]] = mapped_column(Date)
    quantity_ordered: Mapped[int] = mapped_column(Integer, nullable=False)
    quantity_received: Mapped[int] = mapped_column(Integer, default=0)
    purchase_price: Mapped[Optional[float]] = mapped_column(Float)
    gst_percent: Mapped[Optional[float]] = mapped_column(Float)
    discount: Mapped[Optional[float]] = mapped_column(Float)

    purchase_order: Mapped["PurchaseOrder"] = relationship(back_populates="items")
    product: Mapped["Product"] = relationship(back_populates="purchase_order_items")


class SupplierReturn(Base, TimestampMixin):
    __tablename__ = "supplier_returns"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    pharmacy_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("pharmacies.id"), index=True)
    supplier_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("suppliers.id"), index=True)
    return_date: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), default=datetime.utcnow)
    reason: Mapped[Optional[str]] = mapped_column(Text)
    status: Mapped[str] = mapped_column(String(50), default="pending")  # pending, completed, rejected
    total_amount: Mapped[float] = mapped_column(Float, default=0.0)

    supplier: Mapped["Supplier"] = relationship(back_populates="returns")
    items: Mapped[List["SupplierReturnItem"]] = relationship(back_populates="supplier_return")


class SupplierReturnItem(Base, TimestampMixin):
    __tablename__ = "supplier_return_items"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    supplier_return_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("supplier_returns.id"), index=True)
    product_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("products.id"))
    batch_number: Mapped[Optional[str]] = mapped_column(String(100))
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    refund_amount: Mapped[float] = mapped_column(Float, default=0.0)

    supplier_return: Mapped["SupplierReturn"] = relationship(back_populates="items")
    product: Mapped["Product"] = relationship()


class Customer(Base, TimestampMixin):
    __tablename__ = "customers"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    pharmacy_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("pharmacies.id"), index=True)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    phone: Mapped[Optional[str]] = mapped_column(String(50))
    address: Mapped[Optional[str]] = mapped_column(Text)
    credit_balance: Mapped[float] = mapped_column(Float, default=0.0)
    loyalty_points: Mapped[int] = mapped_column(Integer, default=0)

    pharmacy: Mapped["Pharmacy"] = relationship(back_populates="customers")
    prescriptions: Mapped[List["Prescription"]] = relationship(back_populates="customer")
    sales: Mapped[List["Sale"]] = relationship(back_populates="customer")
    reminders: Mapped[List["Reminder"]] = relationship(back_populates="customer")


class Prescription(Base, TimestampMixin):
    __tablename__ = "prescriptions"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    customer_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("customers.id"), index=True)
    image_url: Mapped[str] = mapped_column(Text, nullable=False)
    uploaded_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow)
    notes: Mapped[Optional[str]] = mapped_column(Text)

    customer: Mapped["Customer"] = relationship(back_populates="prescriptions")


class Sale(Base, TimestampMixin):
    __tablename__ = "sales"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    pharmacy_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("pharmacies.id"), index=True)
    customer_id: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("customers.id"))
    user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id"))
    invoice_number: Mapped[Optional[str]] = mapped_column(String(100), index=True)
    subtotal: Mapped[float] = mapped_column(Float, default=0.0)
    discount: Mapped[float] = mapped_column(Float, default=0.0)
    gst_total: Mapped[float] = mapped_column(Float, default=0.0)
    grand_total: Mapped[float] = mapped_column(Float, default=0.0)
    payment_method: Mapped[PaymentMethod] = mapped_column(Enum(PaymentMethod), nullable=False)
    payment_details: Mapped[Optional[dict]] = mapped_column(JSONB)
    status: Mapped[SaleStatus] = mapped_column(Enum(SaleStatus), default=SaleStatus.completed)

    pharmacy: Mapped["Pharmacy"] = relationship(back_populates="sales")
    customer: Mapped[Optional["Customer"]] = relationship(back_populates="sales")
    user: Mapped["User"] = relationship(back_populates="sales")
    items: Mapped[List["SaleItem"]] = relationship(back_populates="sale")


class SaleItem(Base, TimestampMixin):
    __tablename__ = "sale_items"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    sale_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("sales.id"), index=True)
    product_batch_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("product_batches.id"))
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    unit_price: Mapped[float] = mapped_column(Float, nullable=False)
    discount: Mapped[float] = mapped_column(Float, default=0.0)
    gst_percent: Mapped[float] = mapped_column(Float, default=0.0)
    line_total: Mapped[float] = mapped_column(Float, nullable=False)

    sale: Mapped["Sale"] = relationship(back_populates="items")
    batch: Mapped["ProductBatch"] = relationship(back_populates="sale_items")
    h1_registers: Mapped[List["ScheduleH1Register"]] = relationship(back_populates="sale_item")


class Expense(Base, TimestampMixin):
    __tablename__ = "expenses"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    pharmacy_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("pharmacies.id"), index=True)
    category: Mapped[ExpenseCategory] = mapped_column(Enum(ExpenseCategory), nullable=False)
    amount: Mapped[float] = mapped_column(Float, nullable=False)
    description: Mapped[Optional[str]] = mapped_column(Text)
    date: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow)

    pharmacy: Mapped["Pharmacy"] = relationship(back_populates="expenses")


class ScheduleH1Register(Base, TimestampMixin):
    __tablename__ = "schedule_h1_register"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    sale_item_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("sale_items.id"), index=True)
    patient_name: Mapped[str] = mapped_column(String(255), nullable=False)
    doctor_name: Mapped[str] = mapped_column(String(255), nullable=False)
    prescription_reference: Mapped[Optional[str]] = mapped_column(String(255))
    quantity_dispensed: Mapped[int] = mapped_column(Integer, nullable=False)
    recorded_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow)

    sale_item: Mapped["SaleItem"] = relationship(back_populates="h1_registers")


class AuditLog(Base, TimestampMixin):
    __tablename__ = "audit_logs"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    user_id: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("users.id"))
    action: Mapped[str] = mapped_column(String(100), nullable=False)
    entity_type: Mapped[str] = mapped_column(String(100), nullable=False)
    entity_id: Mapped[Optional[str]] = mapped_column(String(255))
    before_value: Mapped[Optional[dict]] = mapped_column(JSONB)
    after_value: Mapped[Optional[dict]] = mapped_column(JSONB)

    user: Mapped[Optional["User"]] = relationship(back_populates="audit_logs")

class RevokedToken(Base, TimestampMixin):
    __tablename__ = "revoked_tokens"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    token: Mapped[str] = mapped_column(String(500), unique=True, index=True, nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)


class Reminder(Base, TimestampMixin):
    __tablename__ = "reminders"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    customer_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("customers.id"), index=True)
    pharmacy_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("pharmacies.id"), index=True)
    medicine_name: Mapped[str] = mapped_column(String(255), nullable=False)
    frequency_days: Mapped[int] = mapped_column(Integer, nullable=False)
    next_due_date: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    notes: Mapped[Optional[str]] = mapped_column(Text)

    customer: Mapped["Customer"] = relationship(back_populates="reminders")


class Notification(Base, TimestampMixin):
    __tablename__ = "notifications"

    id: Mapped[uuid.UUID] = mapped_column(primary_key=True, default=uuid_gen)
    pharmacy_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("pharmacies.id"), index=True)
    title: Mapped[str] = mapped_column(String(255), nullable=False)
    message: Mapped[str] = mapped_column(Text, nullable=False)
    is_read: Mapped[bool] = mapped_column(Boolean, default=False)
    type: Mapped[str] = mapped_column(String(50), default="info") # info, warning, alert

    pharmacy: Mapped["Pharmacy"] = relationship()
