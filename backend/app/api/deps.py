"""FastAPI dependency injection utilities."""

from typing import List, Callable
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from jose import JWTError
from uuid import UUID

from app.db.session import get_db
from app.core.config import settings
from app.core.security import decode_token
from app.models.domain import User, RevokedToken
from app.models.enums import UserRole
from app.schemas.auth import TokenPayload

__all__ = ["get_db", "get_current_user", "require_role"]

oauth2_scheme = OAuth2PasswordBearer(tokenUrl=f"{settings.CORS_ORIGINS[0]}/api/v1/auth/login")

async def get_current_user(
    db: AsyncSession = Depends(get_db),
    token: str = Depends(oauth2_scheme)
) -> User:
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Could not validate credentials",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = decode_token(token)
        token_data = TokenPayload(**payload)
        
        # Ensure it's an access token
        if payload.get("type") != "access":
            raise credentials_exception
            
    except JWTError:
        raise credentials_exception
        
    user = await db.scalar(select(User).where(User.id == UUID(token_data.sub)))
    if user is None:
        raise credentials_exception
    if not user.is_active:
        raise HTTPException(status_code=400, detail="Inactive user")
        
    return user


def require_role(allowed_roles: List[UserRole]) -> Callable:
    """Dependency factory for RBAC route guarding."""
    async def role_checker(current_user: User = Depends(get_current_user)) -> User:
        if current_user.role not in allowed_roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Operation not permitted"
            )
        return current_user
    return role_checker
