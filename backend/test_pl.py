import asyncio
from app.db.session import AsyncSessionLocal
import uuid
from app.services.finance_service import get_profit_loss
from app.core.config import settings

async def test_pl():
    async with AsyncSessionLocal() as db:
        try:
            # just pick any pharmacy_id
            await get_profit_loss(db, uuid.uuid4(), None, None)
        except Exception as e:
            import traceback
            traceback.print_exc()

if __name__ == "__main__":
    asyncio.run(test_pl())
