"""Health check endpoint."""

from __future__ import annotations

from fastapi import APIRouter
from pydantic import BaseModel

router = APIRouter()


class HealthResponse(BaseModel):
    status: str
    service: str
    version: str


@router.get(
    "/health",
    response_model=HealthResponse,
    summary="Health Check",
    description="Returns the health status of the MedMantra API.",
)
async def health_check() -> HealthResponse:
    """Liveness probe — always returns 200 OK when the server is running."""
    return HealthResponse(
        status="ok",
        service="MedMantra",
        version="0.1.0",
    )
