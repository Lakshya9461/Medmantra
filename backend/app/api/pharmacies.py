"""Pharmacies router."""

import uuid
from typing import List

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db
from app.models.domain import Pharmacy
from app.schemas.domain import PharmacyInDB

router = APIRouter()

@router.get("/", response_model=List[PharmacyInDB])
async def get_pharmacies(
    skip: int = 0, limit: int = 100, db: AsyncSession = Depends(get_db)
):
    """Retrieve all pharmacies."""
    stmt = select(Pharmacy).offset(skip).limit(limit)
    result = await db.execute(stmt)
    return result.scalars().all()

@router.get("/{pharmacy_id}", response_model=PharmacyInDB)
async def get_pharmacy(pharmacy_id: uuid.UUID, db: AsyncSession = Depends(get_db)):
    """Retrieve a specific pharmacy by ID."""
    stmt = select(Pharmacy).where(Pharmacy.id == pharmacy_id)
    result = await db.execute(stmt)
    pharmacy = result.scalars().first()
    if not pharmacy:
        raise HTTPException(status_code=404, detail="Pharmacy not found")
    return pharmacy
