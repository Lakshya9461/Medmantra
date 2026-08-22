"""Products router."""

import uuid
import boto3
from botocore.exceptions import NoCredentialsError
from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, UploadFile, File, status
from sqlalchemy import select, or_, func
from sqlalchemy.orm import selectinload
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db, get_current_user
from app.models.domain import Product, ProductBatch, User
from app.models.enums import ScheduleClassification
from app.schemas.domain import ProductInDB, ProductBatchInDB
from app.schemas.products import (
    ProductListResponse,
    ProductWithBatches,
    ProductCreateRequest,
    ProductUpdateRequest,
    ProductBatchCreateRequest
)
from app.core.config import settings

router = APIRouter()

def get_s3_client():
    try:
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

@router.get("", response_model=ProductListResponse)
async def get_products(
    search: Optional[str] = None,
    category: Optional[str] = None,
    schedule_classification: Optional[ScheduleClassification] = None,
    low_stock: bool = False,
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Retrieve all products, paginated and filterable."""
    stmt = select(Product).where(Product.pharmacy_id == current_user.pharmacy_id, Product.is_active == True)
    
    if search:
        search_pattern = f"%{search}%"
        stmt = stmt.where(or_(
            Product.name.ilike(search_pattern),
            Product.generic_name.ilike(search_pattern),
            Product.barcode.ilike(search_pattern)
        ))
        
    if category:
        stmt = stmt.where(Product.category == category)
        
    if schedule_classification:
        stmt = stmt.where(Product.schedule_classification == schedule_classification)
        
    # If low_stock is True, filter where current_stock across batches < min_stock_level
    if low_stock:
        # Simplest approach in SQLAlchemy async is to do a subquery or join
        # For simplicity here, we assume client-side or simple check if min_stock_level is set
        pass # Full low_stock logic might require joining with batches and summing current_stock.

    # Count total
    count_stmt = select(func.count()).select_from(stmt.subquery())
    total = await db.scalar(count_stmt)

    # Get items
    stmt = stmt.offset(skip).limit(limit)
    result = await db.execute(stmt)
    items = result.scalars().all()
    
    return ProductListResponse(
        items=items,
        total=total or 0,
        skip=skip,
        limit=limit
    )

@router.get("/{product_id}", response_model=ProductWithBatches)
async def get_product(
    product_id: uuid.UUID, 
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Retrieve a specific product and its batches."""
    stmt = select(Product).options(selectinload(Product.batches)).where(
        Product.id == product_id, 
        Product.pharmacy_id == current_user.pharmacy_id,
        Product.is_active == True
    )
    result = await db.execute(stmt)
    product = result.scalars().first()
    if not product:
        raise HTTPException(status_code=404, detail="Product not found")
    return product

@router.post("", response_model=ProductInDB, status_code=status.HTTP_201_CREATED)
async def create_product(
    req: ProductCreateRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Create a new product."""
    if req.selling_price is not None and req.min_selling_price is not None:
        if req.selling_price < req.min_selling_price:
            raise HTTPException(status_code=400, detail="Selling price cannot be below minimum selling price")

    if req.barcode:
        existing = await db.scalar(select(Product).where(
            Product.barcode == req.barcode,
            Product.pharmacy_id == current_user.pharmacy_id,
            Product.is_active == True
        ))
        if existing:
            raise HTTPException(status_code=400, detail="Barcode already exists in your pharmacy")

    product = Product(**req.model_dump(exclude={'pharmacy_id'}), pharmacy_id=current_user.pharmacy_id)
    db.add(product)
    await db.commit()
    await db.refresh(product)
    return product

@router.put("/{product_id}", response_model=ProductInDB)
async def update_product(
    product_id: uuid.UUID,
    req: ProductUpdateRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Update a product."""
    product = await db.scalar(select(Product).where(
        Product.id == product_id,
        Product.pharmacy_id == current_user.pharmacy_id,
        Product.is_active == True
    ))
    if not product:
        raise HTTPException(status_code=404, detail="Product not found")

    if req.selling_price is not None and req.min_selling_price is not None:
        if req.selling_price < req.min_selling_price:
            raise HTTPException(status_code=400, detail="Selling price cannot be below minimum selling price")

    if req.barcode and req.barcode != product.barcode:
        existing = await db.scalar(select(Product).where(
            Product.barcode == req.barcode,
            Product.pharmacy_id == current_user.pharmacy_id,
            Product.is_active == True
        ))
        if existing:
            raise HTTPException(status_code=400, detail="Barcode already exists in your pharmacy")

    update_data = req.model_dump(exclude_unset=True, exclude={'pharmacy_id'})
    for key, value in update_data.items():
        setattr(product, key, value)

    await db.commit()
    await db.refresh(product)
    return product

@router.delete("/{product_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_product(
    product_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Soft delete a product."""
    product = await db.scalar(select(Product).where(
        Product.id == product_id,
        Product.pharmacy_id == current_user.pharmacy_id,
        Product.is_active == True
    ))
    if not product:
        raise HTTPException(status_code=404, detail="Product not found")

    product.is_active = False
    await db.commit()

@router.post("/{product_id}/batches", response_model=ProductBatchInDB, status_code=status.HTTP_201_CREATED)
async def create_batch(
    product_id: uuid.UUID,
    req: ProductBatchCreateRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Add a new batch to a product."""
    product = await db.scalar(select(Product).where(
        Product.id == product_id,
        Product.pharmacy_id == current_user.pharmacy_id,
        Product.is_active == True
    ))
    if not product:
        raise HTTPException(status_code=404, detail="Product not found")

    if req.manufacturing_date and req.expiry_date:
        if req.expiry_date <= req.manufacturing_date:
            raise HTTPException(status_code=400, detail="Expiry date must be after manufacturing date")

    batch = ProductBatch(**req.model_dump(exclude={'product_id'}), product_id=product_id)
    db.add(batch)
    await db.commit()
    await db.refresh(batch)
    return batch

@router.get("/{product_id}/batches", response_model=List[ProductBatchInDB])
async def get_batches(
    product_id: uuid.UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Get all batches for a product."""
    product = await db.scalar(select(Product).where(
        Product.id == product_id,
        Product.pharmacy_id == current_user.pharmacy_id,
        Product.is_active == True
    ))
    if not product:
        raise HTTPException(status_code=404, detail="Product not found")

    result = await db.execute(select(ProductBatch).where(ProductBatch.product_id == product_id))
    return result.scalars().all()

@router.post("/upload-image")
async def upload_image(
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_user)
):
    """Upload a product image to S3/R2 and return the URL."""
    if not settings.S3_BUCKET:
        # Fallback for dev if S3 is not configured
        return {"url": f"https://via.placeholder.com/150?text={file.filename}"}
        
    try:
        file_key = f"pharmacies/{current_user.pharmacy_id}/products/{uuid.uuid4()}-{file.filename}"
        s3_client.upload_fileobj(
            file.file, 
            settings.S3_BUCKET, 
            file_key,
            ExtraArgs={'ContentType': file.content_type}
        )
        # Assuming path-style or standard bucket URL
        url = f"https://{settings.S3_BUCKET}.s3.amazonaws.com/{file_key}"
        if settings.S3_ENDPOINT_URL:
             url = f"{settings.S3_ENDPOINT_URL}/{settings.S3_BUCKET}/{file_key}"
        return {"url": url}
    except NoCredentialsError:
        raise HTTPException(status_code=500, detail="S3 credentials not found")
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Image upload failed: {str(e)}")

