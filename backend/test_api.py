import httpx
import asyncio

async def test():
    async with httpx.AsyncClient() as client:
        # Login
        r = await client.post("http://localhost:8000/api/v1/auth/login", data={"username": "owner@demo.com", "password": "admin123"})
        token = r.json()["access_token"]
        
        # Add supplier
        headers = {"Authorization": f"Bearer {token}"}
        payload = {
            "name": "Test Supplier",
            "contact_details": "test",
            "gst_number": None,
            "address": None,
            "drug_license_number": None,
            "payment_terms": None
        }
        r = await client.post("http://localhost:8000/api/v1/suppliers/", json=payload, headers=headers)
        print("Status:", r.status_code)
        print("Response:", r.text)

asyncio.run(test())
