"""Authentication and Authorization router."""

from datetime import datetime, timezone
from typing import Any
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from jose import JWTError

from app.api.deps import get_db, get_current_user
from app.core.security import (
    verify_password,
    get_password_hash,
    create_access_token,
    create_refresh_token,
    decode_token,
)
from app.models.domain import User, Pharmacy, RevokedToken, AuditLog
from app.models.enums import UserRole
from app.schemas.auth import Token, PharmacyRegistration, RegistrationResponse
from app.schemas.domain import PharmacyInDB, UserInDB

router = APIRouter()

@router.post("/register", response_model=RegistrationResponse, status_code=status.HTTP_201_CREATED)
async def register(req: PharmacyRegistration, db: AsyncSession = Depends(get_db)):
    """Register a new pharmacy and its owner."""
    # Check if email exists
    existing_user = await db.scalar(select(User).where(User.email == req.owner_email))
    if existing_user:
        raise HTTPException(status_code=400, detail="Email already registered")

    # Create Pharmacy
    pharmacy = Pharmacy(
        name=req.pharmacy_name,
        drug_license_number=req.drug_license_number,
        address=req.address,
        gst_number=req.gst_number,
        subscription_tier="starter" # default
    )
    db.add(pharmacy)
    await db.flush() # To get pharmacy.id

    # Create Owner User
    user = User(
        name=req.owner_name,
        email=req.owner_email,
        phone=req.owner_phone,
        password_hash=get_password_hash(req.owner_password),
        role=UserRole.owner,
        pharmacy_id=pharmacy.id
    )
    db.add(user)
    
    # Audit log
    audit = AuditLog(
        action="REGISTER",
        entity_type="Pharmacy",
        entity_id=str(pharmacy.id),
        after_value={"name": pharmacy.name, "owner_email": user.email}
    )
    db.add(audit)
    
    await db.commit()
    await db.refresh(pharmacy)
    await db.refresh(user)

    return RegistrationResponse(
        pharmacy=PharmacyInDB.model_validate(pharmacy, from_attributes=True),
        owner=UserInDB.model_validate(user, from_attributes=True)
    )

@router.post("/login", response_model=Token)
async def login(
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: AsyncSession = Depends(get_db)
):
    """Authenticate a user and return tokens."""
    user = await db.scalar(select(User).where(User.email == form_data.username))
    if not user or not verify_password(form_data.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect email or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    if not user.is_active:
        raise HTTPException(status_code=400, detail="Inactive user")

    access_token = create_access_token(subject=user.id, role=user.role, pharmacy_id=user.pharmacy_id)
    refresh_token = create_refresh_token(subject=user.id)
    
    audit = AuditLog(
        user_id=user.id,
        action="LOGIN",
        entity_type="User",
        entity_id=str(user.id)
    )
    db.add(audit)
    await db.commit()

    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "token_type": "bearer"
    }

@router.post("/refresh", response_model=Token)
async def refresh_token(refresh_token: str, db: AsyncSession = Depends(get_db)):
    """Issue a new access token via a valid refresh token."""
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Could not validate credentials",
    )
    
    # Check if revoked
    is_revoked = await db.scalar(select(RevokedToken).where(RevokedToken.token == refresh_token))
    if is_revoked:
        raise HTTPException(status_code=401, detail="Token has been revoked")

    try:
        payload = decode_token(refresh_token)
        if payload.get("type") != "refresh":
            raise credentials_exception
        user_id = payload.get("sub")
    except JWTError:
        raise credentials_exception

    user = await db.scalar(select(User).where(User.id == UUID(user_id)))
    if not user or not user.is_active:
        raise credentials_exception

    access_token = create_access_token(subject=user.id, role=user.role, pharmacy_id=user.pharmacy_id)
    new_refresh_token = create_refresh_token(subject=user.id)
    
    # Revoke old refresh token for rotation
    exp_timestamp = payload.get("exp")
    revoked = RevokedToken(
        token=refresh_token,
        expires_at=datetime.fromtimestamp(exp_timestamp, tz=timezone.utc)
    )
    db.add(revoked)
    await db.commit()

    return {
        "access_token": access_token,
        "refresh_token": new_refresh_token,
        "token_type": "bearer"
    }

@router.post("/logout")
async def logout(
    refresh_token: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """Logout by revoking the refresh token."""
    try:
        payload = decode_token(refresh_token)
        exp_timestamp = payload.get("exp")
        
        # Check if already revoked
        is_revoked = await db.scalar(select(RevokedToken).where(RevokedToken.token == refresh_token))
        if not is_revoked:
            revoked = RevokedToken(
                token=refresh_token,
                expires_at=datetime.fromtimestamp(exp_timestamp, tz=timezone.utc)
            )
            db.add(revoked)
            
            audit = AuditLog(
                user_id=current_user.id,
                action="LOGOUT",
                entity_type="User",
                entity_id=str(current_user.id)
            )
            db.add(audit)
            await db.commit()
    except JWTError:
        # If token is invalid, just ignore it for logout
        pass

    return {"message": "Successfully logged out"}
