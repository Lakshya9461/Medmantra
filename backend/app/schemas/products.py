"""Schemas for Products and Batches."""

from typing import List, Optional
import uuid
from pydantic import BaseModel, ConfigDict
from app.schemas.domain import ProductInDB, ProductBatchInDB, ProductCreate, ProductUpdate, ProductBatchCreate

class ProductListResponse(BaseModel):
    items: List[ProductInDB]
    total: int
    skip: int
    limit: int

class ProductWithBatches(ProductInDB):
    batches: List[ProductBatchInDB] = []

class ProductCreateRequest(ProductCreate):
    # Remove pharmacy_id because we get it from token
    pharmacy_id: Optional[uuid.UUID] = None

class ProductUpdateRequest(ProductUpdate):
    pharmacy_id: Optional[uuid.UUID] = None

class ProductBatchCreateRequest(ProductBatchCreate):
    product_id: Optional[uuid.UUID] = None
