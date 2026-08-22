from pydantic import BaseModel
import uuid
from typing import Optional, List
from datetime import datetime
from app.schemas.domain import ProductInDB

class ProductForecast(BaseModel):
    product_id: uuid.UUID
    average_daily_sales: float
    stock_remaining: int
    estimated_stock_out_date: Optional[datetime]
    suggested_reorder_quantity: int
    
    # Settings used for calculation
    rolling_window_days: int
    lead_time_days: int
    safety_stock: int

class ReorderSuggestion(BaseModel):
    product: ProductInDB
    forecast: ProductForecast

class ReorderSuggestionsResponse(BaseModel):
    suggestions: List[ReorderSuggestion]
