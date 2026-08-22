import httpx
import asyncio

async def test():
    try:
        async with httpx.AsyncClient() as client:
            # We need a token or we can just look at the code. Let's just look at the code first, it's faster.
            pass
    except Exception as e:
        print(f"Error: {e}")

asyncio.run(test())
