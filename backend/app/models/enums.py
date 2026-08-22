"""All domain enums used across the MedMantra schema."""

from __future__ import annotations
import enum


class UserRole(str, enum.Enum):
    owner = "owner"
    staff = "staff"
    accountant = "accountant"


class SubscriptionTier(str, enum.Enum):
    starter = "starter"
    growth = "growth"
    pro = "pro"


class ScheduleClassification(str, enum.Enum):
    otc = "otc"
    h = "h"
    h1 = "h1"
    x = "x"


class InventoryTransactionType(str, enum.Enum):
    purchase = "purchase"
    sale = "sale"
    return_ = "return"   # 'return' is a Python keyword; stored value = "return"
    damage = "damage"
    expired = "expired"
    adjustment = "adjustment"


class PurchaseOrderStatus(str, enum.Enum):
    draft = "draft"
    sent = "sent"
    partially_received = "partially_received"
    received = "received"
    reconciled = "reconciled"


class PaymentMethod(str, enum.Enum):
    cash = "cash"
    card = "card"
    upi = "upi"
    split = "split"


class SaleStatus(str, enum.Enum):
    completed = "completed"
    held = "held"
    returned = "returned"
    partially_returned = "partially_returned"


class ExpenseCategory(str, enum.Enum):
    rent = "rent"
    electricity = "electricity"
    internet = "internet"
    transport = "transport"
    purchases = "purchases"
    misc = "misc"
