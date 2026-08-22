from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from datetime import datetime, timedelta
import uuid
from typing import List, Optional

from app.models.domain import Product, ProductBatch, Sale, SaleItem
from app.schemas.forecasting import ProductForecast, ReorderSuggestion, ReorderSuggestionsResponse

async def get_product_forecast(db: AsyncSession, product_id: uuid.UUID, pharmacy_id: uuid.UUID) -> ProductForecast:
    # 1. Fetch the product
    res = await db.execute(select(Product).where(Product.id == product_id, Product.pharmacy_id == pharmacy_id))
    product = res.scalar_one_or_none()
    if not product:
        raise ValueError("Product not found")

    # 2. Get stock remaining
    res = await db.execute(
        select(func.coalesce(func.sum(ProductBatch.current_stock), 0))
        .where(ProductBatch.product_id == product_id)
    )
    stock_remaining = res.scalar() or 0

    # 3. Calculate average daily sales over the rolling window
    window_days = product.forecasting_rolling_window_days
    cutoff_date = datetime.utcnow() - timedelta(days=window_days)
    
    res = await db.execute(
        select(func.coalesce(func.sum(SaleItem.quantity), 0))
        .join(Sale)
        .where(
            SaleItem.batch.has(product_id=product_id),
            Sale.created_at >= cutoff_date,
            Sale.status == "completed"
        )
    )
    total_sales_in_window = res.scalar() or 0
    average_daily_sales = total_sales_in_window / window_days if window_days > 0 else 0.0

    # 4. Calculate estimated stock out date
    estimated_stock_out_date: Optional[datetime] = None
    if average_daily_sales > 0:
        days_remaining = stock_remaining / average_daily_sales
        estimated_stock_out_date = datetime.utcnow() + timedelta(days=days_remaining)

    # 5. Calculate suggested reorder quantity
    lead_time_days = product.forecasting_lead_time_days
    safety_stock = product.forecasting_safety_stock
    
    reorder_qty = (average_daily_sales * lead_time_days) + safety_stock - stock_remaining
    suggested_reorder_quantity = max(0, int(round(reorder_qty)))

    return ProductForecast(
        product_id=product.id,
        average_daily_sales=round(average_daily_sales, 2),
        stock_remaining=stock_remaining,
        estimated_stock_out_date=estimated_stock_out_date,
        suggested_reorder_quantity=suggested_reorder_quantity,
        rolling_window_days=window_days,
        lead_time_days=lead_time_days,
        safety_stock=safety_stock
    )

async def get_reorder_suggestions(db: AsyncSession, pharmacy_id: uuid.UUID, days: int = 7) -> ReorderSuggestionsResponse:
    # 1. Fetch all active products for the pharmacy
    res = await db.execute(select(Product).where(Product.pharmacy_id == pharmacy_id, Product.is_active == True))
    products = res.scalars().all()
    
    suggestions = []
    
    for product in products:
        forecast = await get_product_forecast(db, product.id, pharmacy_id)
        
        # Determine if it stocks out within `days`
        # 1. If stock is 0 now
        # 2. Or if estimated_stock_out_date is within `days`
        
        is_urgent = False
        if forecast.stock_remaining <= 0:
            is_urgent = True
        elif forecast.estimated_stock_out_date:
            delta = forecast.estimated_stock_out_date - datetime.utcnow()
            if delta.days <= days:
                is_urgent = True
                
        if is_urgent and forecast.suggested_reorder_quantity > 0:
            suggestions.append(ReorderSuggestion(
                product=product,
                forecast=forecast
            ))
            
    # Sort by urgency (soonest stock out first, or 0 stock first)
    suggestions.sort(key=lambda s: s.forecast.estimated_stock_out_date or datetime.min)
    
    return ReorderSuggestionsResponse(suggestions=suggestions)
