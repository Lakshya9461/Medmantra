"""ORM models package.

Import all model modules here so Alembic autogenerate detects them.
Example:
    from app.models.user import User          # noqa: F401
    from app.models.product import Product    # noqa: F401
"""

from app.db.base import Base  # noqa: F401
from app.models.domain import ( # noqa: F401
    Pharmacy, User, Product, ProductBatch, InventoryTransaction,
    Supplier, PurchaseOrder, PurchaseOrderItem, Customer,
    Prescription, Sale, SaleItem, Expense, ScheduleH1Register, AuditLog
)
