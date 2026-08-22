# NOTE: This file is intentionally unused.
#
# Python resolves `app.api` to the app/api/ *package* (its __init__.py),
# not this module file. The central APIRouter is defined in app/api/__init__.py.
# This file is kept only to avoid git confusion — do not import from it.
# from app.api.v1.inventory import router as inventory_router

router = APIRouter()

router.include_router(health_router, tags=["Health"])
