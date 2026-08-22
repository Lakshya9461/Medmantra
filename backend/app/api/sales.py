import uuid
import datetime
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from sqlalchemy import select, and_

from app.db.session import get_db
from app.api.deps import get_current_user
from app.models.domain import User, Sale
from app.models.enums import PaymentMethod
from app.schemas.sales import SaleCreateRequest, SaleOut, ReturnRequest
from app.services.sales_service import process_sale, process_return

router = APIRouter()

@router.post("/", response_model=SaleOut)
def create_sale(
    req: SaleCreateRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Process a new sale with atomic stock deduction and H1 check."""
    try:
        sale = process_sale(db, req, current_user.id, current_user.pharmacy_id)
        db.commit()
        db.refresh(sale)
        return sale
    except HTTPException as e:
        db.rollback()
        raise e
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/{sale_id}/return", response_model=SaleOut)
def return_sale(
    sale_id: uuid.UUID,
    req: ReturnRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Process a full or partial return."""
    try:
        sale = process_return(db, sale_id, req, current_user.id, current_user.pharmacy_id)
        db.commit()
        db.refresh(sale)
        return sale
    except HTTPException as e:
        db.rollback()
        raise e
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/", response_model=List[SaleOut])
def list_sales(
    start_date: Optional[datetime.datetime] = Query(None),
    end_date: Optional[datetime.datetime] = Query(None),
    payment_method: Optional[PaymentMethod] = Query(None),
    customer_id: Optional[uuid.UUID] = Query(None),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """List and filter sales."""
    query = select(Sale).where(Sale.pharmacy_id == current_user.pharmacy_id)
    
    if start_date:
        query = query.where(Sale.created_at >= start_date)
    if end_date:
        query = query.where(Sale.created_at <= end_date)
    if payment_method:
        query = query.where(Sale.payment_method == payment_method)
    if customer_id:
        query = query.where(Sale.customer_id == customer_id)
        
    query = query.order_by(Sale.created_at.desc())
    sales = db.execute(query).scalars().unique().all()
    return sales

@router.get("/{sale_id}", response_model=SaleOut)
def get_sale(
    sale_id: uuid.UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Get a single sale with its items."""
    sale = db.get(Sale, sale_id)
    if not sale or sale.pharmacy_id != current_user.pharmacy_id:
        raise HTTPException(status_code=404, detail="Sale not found")
    return sale
