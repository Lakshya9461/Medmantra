"""API package — central router lives here so 'from app.api import router' resolves correctly.

Python gives the package (directory) precedence over a same-named module file,
so app/api.py was shadowed by this package. All router registration belongs here.
"""

from fastapi import APIRouter
from app.api import health, pharmacies, products, auth, users, inventory, sales, finance, purchasing, suppliers, customers, expiry, forecasting

router = APIRouter(prefix="/api/v1")

router.include_router(health.router, tags=["health"])
router.include_router(auth.router, prefix="/auth", tags=["auth"])
router.include_router(users.router, prefix="/users", tags=["users"])
router.include_router(pharmacies.router, prefix="/pharmacies", tags=["pharmacies"])
router.include_router(products.router, prefix="/products", tags=["products"])
router.include_router(inventory.router, prefix="/inventory", tags=["inventory"])
router.include_router(sales.router, prefix="/sales", tags=["sales"])
router.include_router(finance.router, prefix="/finance", tags=["finance"])
router.include_router(purchasing.router, prefix="/purchase-orders", tags=["purchasing"])
router.include_router(suppliers.router, prefix="/suppliers", tags=["suppliers"])
router.include_router(customers.router, prefix="/customers", tags=["customers"])
router.include_router(expiry.router, tags=["expiry"])
router.include_router(forecasting.router, prefix="/forecasting", tags=["forecasting"])
