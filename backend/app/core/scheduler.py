import logging
from datetime import date, timedelta
from apscheduler.schedulers.asyncio import AsyncIOScheduler
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from app.db.session import AsyncSessionLocal
from app.models.domain import ProductBatch, Notification, Product

logger = logging.getLogger(__name__)

async def run_expiry_checks():
    logger.info("Running daily expiry checks...")
    
    today = date.today()
    threshold_30 = today + timedelta(days=30)
    threshold_15 = today + timedelta(days=15)
    
    async with AsyncSessionLocal() as db:
        # We will create notifications for batches that have crossed 30, 15, or 0 days.
        # To avoid duplicate notifications every day, we would typically track notification state,
        # but for this MVP, we will just query batches exactly at the threshold.
        
        stmt = select(ProductBatch, Product).join(Product).where(
            ProductBatch.current_stock > 0,
            ProductBatch.expiry_date.in_([today, threshold_15, threshold_30])
        )
        
        result = await db.execute(stmt)
        records = result.all()
        
        for batch, product in records:
            days_left = (batch.expiry_date - today).days
            if days_left == 0:
                title = "Batch Expired Today!"
                msg = f"Batch {batch.batch_number} of {product.name} has expired."
                level = "alert"
            elif days_left == 15:
                title = "Batch Expiring Soon"
                msg = f"Batch {batch.batch_number} of {product.name} expires in 15 days."
                level = "warning"
            else:
                title = "Batch Expiry Warning"
                msg = f"Batch {batch.batch_number} of {product.name} expires in 30 days."
                level = "info"
                
            notification = Notification(
                pharmacy_id=product.pharmacy_id,
                title=title,
                message=msg,
                type=level
            )
            db.add(notification)
            
        await db.commit()
    logger.info("Expiry checks completed.")

scheduler = AsyncIOScheduler()

def start_scheduler():
    # Run every day at midnight (or every minute for testing, let's do midnight)
    scheduler.add_job(run_expiry_checks, 'cron', hour=0, minute=0)
    scheduler.start()
    logger.info("APScheduler started.")
