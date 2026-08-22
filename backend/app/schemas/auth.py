"""Pydantic schemas for Authentication."""

import uuid
from typing import List, Optional
from pydantic import BaseModel, EmailStr

from app.models.enums import UserRole
from app.schemas.domain import PharmacyInDB, UserInDB


class Token(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"


class TokenPayload(BaseModel):
    sub: str  # User ID
    role: UserRole
    pharmacy_id: Optional[str] = None


class UserLogin(BaseModel):
    email: EmailStr
    password: str


class PharmacyRegistration(BaseModel):
    # Owner details
    owner_name: str
    owner_email: EmailStr
    owner_password: str
    owner_phone: Optional[str] = None
    
    # Pharmacy details
    pharmacy_name: str
    drug_license_number: Optional[str] = None
    address: Optional[str] = None
    gst_number: Optional[str] = None


class RegistrationResponse(BaseModel):
    pharmacy: PharmacyInDB
    owner: UserInDB
