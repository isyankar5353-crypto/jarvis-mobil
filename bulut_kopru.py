import asyncio
import websockets
import json

connected_clients = set()
pc_connection = None

async def handler(websocket):
    global pc_connection
    connected_clients.add(websocket)
    print(f"Yeni bir cihaz bağlandı. Toplam: {len(connected_clients)}")
    try:
        async for message in websocket:
            data = json.loads(message)
            role = data.get("role")
            
            if role == "pc":
                pc_connection = websocket
                print("-> Bilgisayar asistanı buluta bağlandı.")
                continue
            
            command = data.get("command")
            if command == "get_screen" and pc_connection:
                print("-> Telefondan ekran isteği geldi, PC'ye iletiliyor...")
                await pc_connection.send(json.dumps({"command": "get_screen"}))
            elif data.get("type") == "screen_data":
                print(f"-> PC'den ekran görüntüsü alındı, {len(connected_clients)-1} telefona yayınlanıyor...")
                for client in connected_clients:
                    if client != pc_connection:
                        await client.send(message)
    except websockets.exceptions.ConnectionClosed:
        pass
    finally:
        connected_clients.remove(websocket)
        print(f"Bir cihaz ayrıldı. Kalan: {len(connected_clients)}")
        if websocket == pc_connection:
            pc_connection = None
            print("-> Bilgisayar asistanı bağlantısı koptu!")

async def main():
    async with websockets.serve(handler, "0.0.0.0", 8765, max_size=None):
        print("Bulut Köprü Sunucusu 0.0.0.0:8765 portunda dinlemede...")
        await asyncio.Future()

if __name__ == "__main__":
    asyncio.run(main())
