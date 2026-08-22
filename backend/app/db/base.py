"""SQLAlchemy declarative base.

All ORM models should import from here so Alembic's autogenerate
discovers them via the Base.metadata registry.
"""

from __future__ import annotations

from sqlalchemy.orm import DeclarativeBase, MappedColumn, mapped_column
from sqlalchemy import DateTime, func
import uuid


class Base(DeclarativeBase):
    """Shared declarative base for all ORM models."""
    pass


# ── Common mixin ─────────────────────────────────────────────────────────────

class TimestampMixin:
    """Adds created_at / updated_at timestamps to any model."""

    created_at: MappedColumn[DateTime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )
    updated_at: MappedColumn[DateTime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
        nullable=False,
    )
