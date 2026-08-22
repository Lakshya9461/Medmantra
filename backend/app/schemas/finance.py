import uuid
from typing import List, Optional
from datetime import datetime
from pydantic import BaseModel, ConfigDict
from app.models.enums import ExpenseCategory, PaymentMethod

class ExpenseCreate(BaseModel):
    category: ExpenseCategory
    amount: float
    description: Optional[str] = None
    date: Optional[datetime] = None

class ExpenseOut(BaseModel):
    id: uuid.UUID
    pharmacy_id: uuid.UUID
    category: ExpenseCategory
    amount: float
    description: Optional[str]
    date: datetime
    
    model_config = ConfigDict(from_attributes=True)

class ProfitLossReport(BaseModel):
    from_date: Optional[datetime]
    to_date: Optional[datetime]
    total_revenue: float
    cogs: float
    gross_profit: float
    total_expenses: float
    net_profit: float

class CashFlowReport(BaseModel):
    from_date: Optional[datetime]
    to_date: Optional[datetime]
    cash_inflows: float  # Only cash/upi sales, perhaps split
    cash_outflows: float # Expenses
    net_cash_flow: float

class ReconciliationMatch(BaseModel):
    sale_id: uuid.UUID
    invoice_number: str
    sale_date: datetime
    sale_amount: float
    bank_date: str
    bank_amount: float

class ReconciliationUnmatchedBank(BaseModel):
    row_index: int
    date: str
    description: str
    amount: float

class ReconciliationUnmatchedSale(BaseModel):
    sale_id: uuid.UUID
    invoice_number: str
    date: datetime
    amount: float
    payment_method: PaymentMethod

class ReconciliationResult(BaseModel):
    matched: List[ReconciliationMatch]
    unmatched_bank_rows: List[ReconciliationUnmatchedBank]
    unmatched_sales: List[ReconciliationUnmatchedSale]
