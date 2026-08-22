import uuid
from typing import Optional
from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db, get_current_user
from app.models.domain import User
from app.schemas.forecasting import ProductForecast, ReorderSuggestionsResponse
from app.services import forecasting_service

router = APIRouter()

@router.get("/reorder-suggestions", response_model=ReorderSuggestionsResponse)
async def get_reorder_suggestions(
    days: int = Query(7, description="Number of days to forecast stock outs"),
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """
    Get a pharmacy-wide list of products projected to stock out within N days, sorted by urgency.
    """
    if not current_user.pharmacy_id:
        return ReorderSuggestionsResponse(suggestions=[])
        
    return await forecasting_service.get_reorder_suggestions(db, current_user.pharmacy_id, days=days)

@router.get("/{product_id}", response_model=ProductForecast)
async def get_product_forecast(
    product_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """
    Get forecasting metrics for a single product.
    """
    return await forecasting_service.get_product_forecast(db, product_id, current_user.pharmacy_id)
