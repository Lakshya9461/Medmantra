import uuid
import boto3
from botocore.exceptions import NoCredentialsError
from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, UploadFile, File, status, Form
from sqlalchemy import select, or_
from sqlalchemy.orm import selectinload
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db, get_current_user
from app.models.domain import Customer, User, Sale, Prescription, Reminder
from app.schemas.customers import (
    CustomerCreate, CustomerUpdate, CustomerOut,
    PrescriptionOut, ReminderCreate, ReminderOut, RedeemPointsRequest
)
from app.core.config import settings

router = APIRouter()

def get_s3_client():
    try:
        if not settings.S3_BUCKET:
            return None
        return boto3.client(
            "s3",
            endpoint_url=settings.S3_ENDPOINT_URL if settings.S3_ENDPOINT_URL else None,
            aws_access_key_id=settings.S3_ACCESS_KEY,
            aws_secret_access_key=settings.S3_SECRET_KEY,
        )
    except Exception as e:
        print(f"Warning: Failed to initialize S3 client: {e}")
        return None

s3_client = get_s3_client()

@router.get("/", response_model=List[CustomerOut])
async def list_customers(
    search: Optional[str] = None,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    query = select(Customer).where(Customer.pharmacy_id == current_user.pharmacy_id)
    if search:
        search_pattern = f"%{search}%"
        query = query.where(or_(
            Customer.name.ilike(search_pattern),
            Customer.phone.ilike(search_pattern)
        ))
    query = query.order_by(Customer.name.asc())
    result = await db.execute(query)
    return result.scalars().all()

@router.post("/", response_model=CustomerOut, status_code=status.HTTP_201_CREATED)
async def create_customer(
    req: CustomerCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    customer = Customer(**req.model_dump(), pharmacy_id=current_user.pharmacy_id)
    db.add(customer)
    await db.commit()
    await db.refresh(customer)
    return customer

@router.get("/{customer_id}", response_model=CustomerOut)
async def get_customer(
    customer_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    customer = await db.scalar(select(Customer).where(Customer.id == customer_id, Customer.pharmacy_id == current_user.pharmacy_id))
    if not customer:
        raise HTTPException(status_code=404, detail="Customer not found")
    return customer

@router.put("/{customer_id}", response_model=CustomerOut)
async def update_customer(
    customer_id: uuid.UUID,
    req: CustomerUpdate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    customer = await db.scalar(select(Customer).where(Customer.id == customer_id, Customer.pharmacy_id == current_user.pharmacy_id))
    if not customer:
        raise HTTPException(status_code=404, detail="Customer not found")
    
    update_data = req.model_dump(exclude_unset=True)
    for k, v in update_data.items():
        setattr(customer, k, v)
        
    await db.commit()
    await db.refresh(customer)
    return customer

@router.delete("/{customer_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_customer(
    customer_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    customer = await db.scalar(select(Customer).where(Customer.id == customer_id, Customer.pharmacy_id == current_user.pharmacy_id))
    if not customer:
        raise HTTPException(status_code=404, detail="Customer not found")
    await db.delete(customer)
    await db.commit()

@router.get("/{customer_id}/purchase-history")
async def get_customer_purchase_history(
    customer_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    # Returning Sale list
    from app.schemas.sales import SaleResponse
    # Inline import to avoid circular dependency
    query = select(Sale).options(selectinload(Sale.items)).where(Sale.customer_id == customer_id, Sale.pharmacy_id == current_user.pharmacy_id).order_by(Sale.created_at.desc())
    result = await db.execute(query)
    sales = result.scalars().all()
    # Need to convert to SaleResponse schema explicitly because we return a list, but we can rely on Pydantic
    return [SaleResponse.model_validate(s) for s in sales]

@router.post("/{customer_id}/prescriptions", response_model=PrescriptionOut)
async def upload_prescription(
    customer_id: uuid.UUID,
    file: UploadFile = File(...),
    notes: Optional[str] = Form(None),
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    from fastapi import Form
    
    customer = await db.scalar(select(Customer).where(Customer.id == customer_id, Customer.pharmacy_id == current_user.pharmacy_id))
    if not customer:
        raise HTTPException(status_code=404, detail="Customer not found")

    url = f"https://via.placeholder.com/600x800?text=Prescription+{file.filename}"
    if settings.S3_BUCKET and s3_client:
        try:
            file_key = f"pharmacies/{current_user.pharmacy_id}/customers/{customer_id}/prescriptions/{uuid.uuid4()}-{file.filename}"
            s3_client.upload_fileobj(
                file.file, 
                settings.S3_BUCKET, 
                file_key,
                ExtraArgs={'ContentType': file.content_type}
            )
            url = f"https://{settings.S3_BUCKET}.s3.amazonaws.com/{file_key}"
            if settings.S3_ENDPOINT_URL:
                 url = f"{settings.S3_ENDPOINT_URL}/{settings.S3_BUCKET}/{file_key}"
        except Exception as e:
            raise HTTPException(status_code=500, detail=f"Image upload failed: {str(e)}")

    prescription = Prescription(
        customer_id=customer_id,
        image_url=url,
        notes=notes
    )
    db.add(prescription)
    await db.commit()
    await db.refresh(prescription)
    return prescription

@router.get("/{customer_id}/prescriptions", response_model=List[PrescriptionOut])
async def get_prescriptions(
    customer_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    query = select(Prescription).where(Prescription.customer_id == customer_id).order_by(Prescription.uploaded_at.desc())
    result = await db.execute(query)
    return result.scalars().all()

@router.post("/{customer_id}/reminders", response_model=ReminderOut)
async def create_reminder(
    customer_id: uuid.UUID,
    req: ReminderCreate,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    import datetime
    customer = await db.scalar(select(Customer).where(Customer.id == customer_id, Customer.pharmacy_id == current_user.pharmacy_id))
    if not customer:
        raise HTTPException(status_code=404, detail="Customer not found")

    next_due_date = datetime.datetime.utcnow() + datetime.timedelta(days=req.frequency_days)
    
    reminder = Reminder(
        customer_id=customer_id,
        pharmacy_id=current_user.pharmacy_id,
        medicine_name=req.medicine_name,
        frequency_days=req.frequency_days,
        next_due_date=next_due_date,
        notes=req.notes
    )
    db.add(reminder)
    await db.commit()
    await db.refresh(reminder)
    return reminder

@router.get("/{customer_id}/reminders", response_model=List[ReminderOut])
async def get_reminders(
    customer_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    query = select(Reminder).where(Reminder.customer_id == customer_id, Reminder.is_active == True).order_by(Reminder.next_due_date.asc())
    result = await db.execute(query)
    return result.scalars().all()

@router.post("/{customer_id}/redeem-points")
async def redeem_points(
    customer_id: uuid.UUID,
    req: RedeemPointsRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    customer = await db.scalar(select(Customer).where(Customer.id == customer_id, Customer.pharmacy_id == current_user.pharmacy_id))
    if not customer:
        raise HTTPException(status_code=404, detail="Customer not found")
        
    if customer.loyalty_points < req.points:
        raise HTTPException(status_code=400, detail="Not enough loyalty points")
        
    customer.loyalty_points -= req.points
    await db.commit()
    await db.refresh(customer)
    return {"message": "Points redeemed", "remaining_points": customer.loyalty_points}
