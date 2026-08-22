import datetime
from typing import List, Optional
from fastapi import APIRouter, Depends, Query, UploadFile, File, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import select

from app.db.session import get_db
from app.api.deps import get_current_user, require_role
from app.models.domain import User, Expense
from app.models.enums import UserRole, ExpenseCategory
from app.schemas.finance import (
    ExpenseCreate, ExpenseOut, ProfitLossReport, CashFlowReport, ReconciliationResult
)
from app.services.finance_service import get_profit_loss, get_cash_flow, reconcile_statement

router = APIRouter()

# Dependency enforcing owner/accountant role
finance_deps = [Depends(require_role([UserRole.owner, UserRole.accountant]))]

@router.post("/expenses", response_model=ExpenseOut, dependencies=finance_deps)
async def create_expense(
    req: ExpenseCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Create a new expense."""
    expense = Expense(
        pharmacy_id=current_user.pharmacy_id,
        category=req.category,
        amount=req.amount,
        description=req.description,
        date=req.date or datetime.datetime.utcnow()
    )
    db.add(expense)
    await db.commit()
    await db.refresh(expense)
    return expense

@router.get("/expenses", response_model=List[ExpenseOut], dependencies=finance_deps)
async def list_expenses(
    category: Optional[ExpenseCategory] = Query(None),
    from_date: Optional[datetime.datetime] = Query(None),
    to_date: Optional[datetime.datetime] = Query(None),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """List expenses with filters."""
    query = select(Expense).where(Expense.pharmacy_id == current_user.pharmacy_id)
    if category:
        query = query.where(Expense.category == category)
    if from_date:
        query = query.where(Expense.date >= from_date)
    if to_date:
        query = query.where(Expense.date <= to_date)
        
    query = query.order_by(Expense.date.desc())
    result = await db.execute(query)
    return result.scalars().all()

@router.get("/reports/profit-loss", response_model=ProfitLossReport, dependencies=finance_deps)
async def get_pl_report(
    from_date: Optional[datetime.datetime] = Query(None),
    to_date: Optional[datetime.datetime] = Query(None),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Get Profit and Loss report."""
    return await get_profit_loss(db, current_user.pharmacy_id, from_date, to_date)

@router.get("/reports/cash-flow", response_model=CashFlowReport, dependencies=finance_deps)
async def get_cf_report(
    from_date: Optional[datetime.datetime] = Query(None),
    to_date: Optional[datetime.datetime] = Query(None),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Get Cash Flow report."""
    return await get_cash_flow(db, current_user.pharmacy_id, from_date, to_date)

@router.post("/bank-statement/import", response_model=ReconciliationResult, dependencies=finance_deps)
async def import_bank_statement(
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Upload CSV to reconcile bank statement against sales."""
    if not file.filename.endswith('.csv'):
        raise HTTPException(400, "Only CSV files are supported")
    return await reconcile_statement(db, current_user.pharmacy_id, file)
