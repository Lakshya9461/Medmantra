import csv
import io
import uuid
import datetime
from typing import Optional, List
from fastapi import UploadFile, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import select, func

from app.models.domain import Sale, SaleItem, ProductBatch, Expense, SaleStatus
from app.models.enums import PaymentMethod
from app.schemas.finance import (
    ProfitLossReport, CashFlowReport, ReconciliationResult, 
    ReconciliationMatch, ReconciliationUnmatchedBank, ReconciliationUnmatchedSale
)

from sqlalchemy.ext.asyncio import AsyncSession

async def get_profit_loss(db: AsyncSession, pharmacy_id: uuid.UUID, from_date: Optional[datetime.datetime], to_date: Optional[datetime.datetime]) -> ProfitLossReport:
    """Calculate P&L by netting COGS from sales revenue and subtracting expenses."""
    # 1. Total Revenue (Grand Total of Sales)
    sales_query = select(Sale).where(Sale.pharmacy_id == pharmacy_id, Sale.status != SaleStatus.returned)
    if from_date: sales_query = sales_query.where(Sale.created_at >= from_date)
    if to_date: sales_query = sales_query.where(Sale.created_at <= to_date)
    
    sales_result = await db.execute(sales_query)
    sales = sales_result.scalars().all()
    total_revenue = sum(s.grand_total for s in sales)
    
    # 2. Total COGS
    cogs_query = select(
        SaleItem.quantity, ProductBatch.purchase_price_at_batch
    ).join(ProductBatch, SaleItem.product_batch_id == ProductBatch.id).join(
        Sale, SaleItem.sale_id == Sale.id
    ).where(Sale.pharmacy_id == pharmacy_id, Sale.status != SaleStatus.returned)
    
    if from_date: cogs_query = cogs_query.where(Sale.created_at >= from_date)
    if to_date: cogs_query = cogs_query.where(Sale.created_at <= to_date)
    
    cogs_result = await db.execute(cogs_query)
    cogs_rows = cogs_result.all()
    # If purchase_price_at_batch is missing, assume 0 for MVP
    cogs = sum(qty * (pp if pp else 0.0) for qty, pp in cogs_rows)
    
    gross_profit = total_revenue - cogs
    
    # 3. Total Expenses
    exp_query = select(Expense).where(Expense.pharmacy_id == pharmacy_id)
    if from_date: exp_query = exp_query.where(Expense.date >= from_date)
    if to_date: exp_query = exp_query.where(Expense.date <= to_date)
    
    expenses_result = await db.execute(exp_query)
    expenses = expenses_result.scalars().all()
    total_expenses = sum(e.amount for e in expenses)
    
    net_profit = gross_profit - total_expenses
    
    return ProfitLossReport(
        from_date=from_date,
        to_date=to_date,
        total_revenue=total_revenue,
        cogs=cogs,
        gross_profit=gross_profit,
        total_expenses=total_expenses,
        net_profit=net_profit
    )

async def get_cash_flow(db: AsyncSession, pharmacy_id: uuid.UUID, from_date: Optional[datetime.datetime], to_date: Optional[datetime.datetime]) -> CashFlowReport:
    """Calculate basic cash flow (inflows from sales, outflows from expenses)."""
    # Simplified MVP: all non-credit sales are inflows
    sales_query = select(Sale).where(Sale.pharmacy_id == pharmacy_id, Sale.status != SaleStatus.returned)
    if from_date: sales_query = sales_query.where(Sale.created_at >= from_date)
    if to_date: sales_query = sales_query.where(Sale.created_at <= to_date)
    
    sales_result = await db.execute(sales_query)
    sales = sales_result.scalars().all()
    cash_inflows = sum(s.grand_total for s in sales)
    
    exp_query = select(Expense).where(Expense.pharmacy_id == pharmacy_id)
    if from_date: exp_query = exp_query.where(Expense.date >= from_date)
    if to_date: exp_query = exp_query.where(Expense.date <= to_date)
    
    expenses_result = await db.execute(exp_query)
    expenses = expenses_result.scalars().all()
    cash_outflows = sum(e.amount for e in expenses)
    
    return CashFlowReport(
        from_date=from_date,
        to_date=to_date,
        cash_inflows=cash_inflows,
        cash_outflows=cash_outflows,
        net_cash_flow=cash_inflows - cash_outflows
    )

async def reconcile_statement(db: AsyncSession, pharmacy_id: uuid.UUID, file: UploadFile) -> ReconciliationResult:
    """Parse CSV, extract credits, match against UPI/Card sales."""
    content = await file.read()
    try:
        text = content.decode('utf-8')
    except UnicodeDecodeError:
        raise HTTPException(400, "CSV file must be UTF-8 encoded")
        
    reader = csv.DictReader(io.StringIO(text))
    
    # We look for some standard columns or guess
    # Expecting "Date", "Description", "Credit" (or "Amount")
    bank_credits = []
    
    for idx, row in enumerate(reader, start=1):
        # Extremely simplified mapping for MVP
        date_str = row.get('Date', '') or row.get('date', '')
        desc = row.get('Description', '') or row.get('description', '')
        credit_str = row.get('Credit', '') or row.get('credit', '')
        
        if not credit_str:
            # If no Credit column, maybe a signed Amount column
            amt_str = row.get('Amount', '') or row.get('amount', '')
            try:
                amt = float(amt_str.replace(',', ''))
                if amt > 0:
                    bank_credits.append({'idx': idx, 'date': date_str, 'desc': desc, 'amount': amt})
            except ValueError:
                pass
        else:
            try:
                amt = float(credit_str.replace(',', ''))
                if amt > 0:
                    bank_credits.append({'idx': idx, 'date': date_str, 'desc': desc, 'amount': amt})
            except ValueError:
                pass
                
    # Fetch recent UPI/Card sales
    sales_result = await db.execute(
        select(Sale).where(
            Sale.pharmacy_id == pharmacy_id,
            Sale.payment_method.in_([PaymentMethod.upi, PaymentMethod.card]),
            Sale.status != SaleStatus.returned
        )
    )
    sales = sales_result.scalars().all()
    
    matched = []
    unmatched_bank = []
    unmatched_sales = []
    
    # Convert sales to a mutable pool for matching
    sales_pool = list(sales)
    
    for b_row in bank_credits:
        b_amt = b_row['amount']
        
        # Try to find an exact amount match
        match_sale = None
        for s in sales_pool:
            if abs(s.grand_total - b_amt) < 0.01:
                match_sale = s
                break
                
        if match_sale:
            sales_pool.remove(match_sale)
            matched.append(ReconciliationMatch(
                sale_id=match_sale.id,
                invoice_number=match_sale.invoice_number or "",
                sale_date=match_sale.created_at,
                sale_amount=match_sale.grand_total,
                bank_date=b_row['date'],
                bank_amount=b_amt
            ))
        else:
            unmatched_bank.append(ReconciliationUnmatchedBank(
                row_index=b_row['idx'],
                date=b_row['date'],
                description=b_row['desc'],
                amount=b_amt
            ))
            
    for s in sales_pool:
        unmatched_sales.append(ReconciliationUnmatchedSale(
            sale_id=s.id,
            invoice_number=s.invoice_number or "",
            date=s.created_at,
            amount=s.grand_total,
            payment_method=s.payment_method
        ))
        
    return ReconciliationResult(
        matched=matched,
        unmatched_bank_rows=unmatched_bank,
        unmatched_sales=unmatched_sales
    )
