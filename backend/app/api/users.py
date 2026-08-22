"""Users router."""

from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db, get_current_user, require_role
from app.core.security import get_password_hash
from app.models.domain import User, AuditLog
from app.models.enums import UserRole
from app.schemas.domain import UserCreate, UserInDB

router = APIRouter()

@router.post("/", response_model=UserInDB, status_code=status.HTTP_201_CREATED)
async def create_user(
    user_in: UserCreate,
    current_user: User = Depends(require_role([UserRole.owner])),
    db: AsyncSession = Depends(get_db)
):
    """Create a new staff or accountant user. Only Owners can do this."""
    if user_in.role == UserRole.owner:
        raise HTTPException(status_code=400, detail="Cannot create owner accounts via this endpoint")
        
    existing_user = await db.scalar(select(User).where(User.email == user_in.email))
    if existing_user:
        raise HTTPException(status_code=400, detail="Email already registered")
        
    user = User(
        name=user_in.name,
        email=user_in.email,
        phone=user_in.phone,
        password_hash=get_password_hash(user_in.password),
        role=user_in.role,
        pharmacy_id=current_user.pharmacy_id # Automatically scoped to owner's pharmacy
    )
    db.add(user)
    
    audit = AuditLog(
        user_id=current_user.id,
        action="CREATE_USER",
        entity_type="User",
        after_value={"email": user.email, "role": user.role.value}
    )
    db.add(audit)
    
    await db.commit()
    await db.refresh(user)
    
    # Update audit log with the new entity id
    audit.entity_id = str(user.id)
    await db.commit()
    
    return user

@router.get("/", response_model=List[UserInDB])
async def get_users(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """List all users in the current user's pharmacy."""
    stmt = select(User).where(User.pharmacy_id == current_user.pharmacy_id)
    result = await db.execute(stmt)
    return result.scalars().all()
