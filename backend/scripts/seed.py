"""Database seed script for development."""

import asyncio
from datetime import datetime, timedelta
import random

from sqlalchemy.ext.asyncio import create_async_engine, async_sessionmaker
from passlib.context import CryptContext

from app.core.config import settings
from app.models.domain import (
    Pharmacy, User, Product, ProductBatch,
    UserRole, SubscriptionTier, ScheduleClassification
)

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


async def seed():
    engine = create_async_engine(str(settings.DATABASE_URL))
    SessionLocal = async_sessionmaker(autocommit=False, autoflush=False, bind=engine, expire_on_commit=False)

    async with SessionLocal() as session:
        # Create Demo Pharmacy
        pharmacy = Pharmacy(
            name="MediFlow Demo Pharmacy",
            drug_license_number="DL-123456789",
            address="123 Health Ave, Medical City",
            gst_number="22AAAAA0000A1Z5",
            subscription_tier=SubscriptionTier.pro
        )
        session.add(pharmacy)
        await session.commit()
        await session.refresh(pharmacy)
        print(f"Created Pharmacy: {pharmacy.name}")

        # Create Owner User
        import bcrypt
        hashed_password = bcrypt.hashpw("admin123".encode('utf-8'), bcrypt.gensalt()).decode('utf-8')
        owner = User(
            name="Demo Owner",
            phone="+919876543210",
            email="owner@demo.com",
            password_hash=hashed_password,
            role=UserRole.owner,
            pharmacy_id=pharmacy.id
        )
        session.add(owner)
        await session.commit()
        print(f"Created User: {owner.email}")

        # Sample Products data
        sample_products = [
            ("Paracetamol 500mg", "Paracetamol", "Dolo 500", "Tablet", ScheduleClassification.otc, 10.0, 15.0),
            ("Amoxicillin 250mg", "Amoxicillin", "Mox 250", "Capsule", ScheduleClassification.h1, 40.0, 55.0),
            ("Azithromycin 500mg", "Azithromycin", "Azee 500", "Tablet", ScheduleClassification.h1, 60.0, 75.0),
            ("Cetirizine 10mg", "Cetirizine", "Zyrtec", "Tablet", ScheduleClassification.otc, 15.0, 20.0),
            ("Ibuprofen 400mg", "Ibuprofen", "Brufen 400", "Tablet", ScheduleClassification.otc, 12.0, 18.0),
            ("Omeprazole 20mg", "Omeprazole", "Omez 20", "Capsule", ScheduleClassification.h, 25.0, 35.0),
            ("Pantoprazole 40mg", "Pantoprazole", "Pan 40", "Tablet", ScheduleClassification.h, 30.0, 45.0),
            ("Metformin 500mg", "Metformin", "Glycomet 500", "Tablet", ScheduleClassification.h, 18.0, 25.0),
            ("Amlodipine 5mg", "Amlodipine", "Amlokind 5", "Tablet", ScheduleClassification.h, 14.0, 22.0),
            ("Atorvastatin 10mg", "Atorvastatin", "Atorva 10", "Tablet", ScheduleClassification.h, 35.0, 50.0),
            ("Levocetirizine 5mg", "Levocetirizine", "Levocet", "Tablet", ScheduleClassification.otc, 20.0, 28.0),
            ("Diclofenac Gel", "Diclofenac", "Volini", "Gel", ScheduleClassification.otc, 45.0, 60.0),
            ("Cough Syrup (Dex)", "Dextromethorphan", "Benadryl DR", "Syrup", ScheduleClassification.otc, 65.0, 85.0),
            ("Vitamin C 500mg", "Ascorbic Acid", "Limcee", "Chewable", ScheduleClassification.otc, 22.0, 30.0),
            ("B-Complex Plus", "Multivitamin", "Becosules", "Capsule", ScheduleClassification.otc, 32.0, 45.0),
        ]

        products_added = 0
        for name, generic, brand, form, sched, pur, mrp in sample_products:
            p = Product(
                pharmacy_id=pharmacy.id,
                name=name,
                generic_name=generic,
                brand_name=brand,
                dosage_form=form,
                schedule_classification=sched,
                purchase_price=pur,
                mrp=mrp,
                selling_price=mrp * 0.9,
                prescription_required=(sched in [ScheduleClassification.h, ScheduleClassification.h1]),
                barcode=f"8901234{products_added:06d}"
            )
            session.add(p)
            await session.flush()

            # Add a batch for each product
            batch = ProductBatch(
                product_id=p.id,
                batch_number=f"BCH-{products_added+1000}",
                manufacturing_date=datetime.now().date() - timedelta(days=180),
                expiry_date=datetime.now().date() + timedelta(days=365 * 2),
                current_stock=random.randint(50, 200),
                purchase_price_at_batch=pur
            )
            session.add(batch)
            products_added += 1

        await session.commit()
        print(f"Seeded {products_added} products with batches.")

if __name__ == "__main__":
    asyncio.run(seed())
