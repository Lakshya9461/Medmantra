import httpx
import asyncio

async def test():
    try:
        async with httpx.AsyncClient() as client:
            r = await client.post("http://localhost:8000/api/v1/auth/login", data={"username": "owner@demo.com", "password": "admin123"})
            print(f"Status: {r.status_code}")
            print(f"Response: {r.text}")
    except Exception as e:
        print(f"Error: {e}")

asyncio.run(test())
