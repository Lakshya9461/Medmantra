import pytest
import uuid
from datetime import datetime, timedelta
from app.services.forecasting_service import get_product_forecast

class MockProduct:
    def __init__(self, **kwargs):
        self.id = uuid.uuid4()
        self.pharmacy_id = uuid.uuid4()
        self.forecasting_rolling_window_days = kwargs.get('window', 30)
        self.forecasting_lead_time_days = kwargs.get('lead_time', 7)
        self.forecasting_safety_stock = kwargs.get('safety_stock', 10)

class MockResult:
    def __init__(self, value):
        self._value = value
        
    def scalar_one_or_none(self):
        return self._value
        
    def scalar(self):
        return self._value

class MockSession:
    def __init__(self, product, stock, sales):
        self.product = product
        self.stock = stock
        self.sales = sales
        self.call_count = 0
        
    async def execute(self, stmt):
        # Extremely simple mock since we know the order of queries in get_product_forecast
        self.call_count += 1
        if self.call_count == 1:
            return MockResult(self.product)
        elif self.call_count == 2:
            return MockResult(self.stock)
        elif self.call_count == 3:
            return MockResult(self.sales)
        return MockResult(None)

@pytest.mark.asyncio
async def test_forecasting_steady_sales():
    # 30 days window, 300 total sales -> 10/day
    # stock = 50
    # lead time = 7 days
    # safety stock = 10
    # reorder = (10 * 7) + 10 - 50 = 70 + 10 - 50 = 30
    product = MockProduct(window=30, lead_time=7, safety_stock=10)
    db = MockSession(product, 50, 300)
    
    forecast = await get_product_forecast(db, product.id, product.pharmacy_id)
    
    assert forecast.average_daily_sales == 10.0
    assert forecast.stock_remaining == 50
    assert forecast.suggested_reorder_quantity == 30
    assert forecast.estimated_stock_out_date is not None

@pytest.mark.asyncio
async def test_forecasting_sparse_sales():
    # 30 days window, 5 total sales -> 0.17/day
    # stock = 2
    # lead time = 14 days
    # safety stock = 5
    # reorder = (0.166 * 14) + 5 - 2 = 2.33 + 5 - 2 = 5.33 -> 5
    product = MockProduct(window=30, lead_time=14, safety_stock=5)
    db = MockSession(product, 2, 5)
    
    forecast = await get_product_forecast(db, product.id, product.pharmacy_id)
    
    # 5/30 = 0.1666... rounded to 0.17
    assert forecast.average_daily_sales == 0.17
    # unrounded internal is 0.1666... * 14 = 2.333...
    # 2.333 + 5 - 2 = 5.333
    assert forecast.suggested_reorder_quantity == 5

@pytest.mark.asyncio
async def test_forecasting_no_sales():
    # 30 days window, 0 total sales -> 0/day
    # stock = 20
    # lead time = 7 days
    # safety stock = 10
    # reorder = (0 * 7) + 10 - 20 = -10 -> clamped to 0
    product = MockProduct(window=30, lead_time=7, safety_stock=10)
    db = MockSession(product, 20, 0)
    
    forecast = await get_product_forecast(db, product.id, product.pharmacy_id)
    
    assert forecast.average_daily_sales == 0.0
    assert forecast.suggested_reorder_quantity == 0
    assert forecast.estimated_stock_out_date is None
