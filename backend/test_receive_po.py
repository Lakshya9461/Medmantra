import httpx
import asyncio

async def test():
    try:
        async with httpx.AsyncClient() as client:
            # Login to get token
            auth_r = await client.post("http://localhost:8000/api/v1/auth/login", data={"username": "owner@demo.com", "password": "admin123"})
            if auth_r.status_code != 200:
                print(f"Login failed: {auth_r.status_code} {auth_r.text}")
                return
            token = auth_r.json()["access_token"]
            
            headers = {"Authorization": f"Bearer {token}"}
            
            # Fetch POs
            pos_r = await client.get("http://localhost:8000/api/v1/purchase-orders/", headers=headers)
            pos = pos_r.json()
            if not pos:
                print("No POs found")
                return
                
            sent_pos = [po for po in pos if po["status"] == "sent"]
            if not sent_pos:
                print("No sent POs found")
                return
                
            po = sent_pos[0]
            print(f"Receiving PO {po['id']}...")
            
            payload = {
                "invoice_number": "123456",
                "items": [
                    {
                        "product_id": item["product_id"],
                        "quantity_received": item["quantity_ordered"],
                        "batch_number": "BATCH1",
                        "expiry_date": "2027-01-01T00:00:00Z",
                        "purchase_price": 100.0
                    } for item in po["items"]
                ]
            }
            
            recv_r = await client.post(f"http://localhost:8000/api/v1/purchase-orders/{po['id']}/receive", json=payload, headers=headers)
            print(f"Status: {recv_r.status_code}")
            print(f"Response: {recv_r.text}")
            
    except Exception as e:
        print(f"Error: {e}")

asyncio.run(test())
