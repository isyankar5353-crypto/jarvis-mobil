import asyncio
import websockets
import json
import pyautogui
import base64
import io

connected_clients = set()
pc_connection = None

async def handler(websocket):
    global pc_connection
    connected_clients.add(websocket)
    try:
        async for message in websocket:
            data = json.loads(message)
            if data.get("role") == "pc":
                pc_connection = websocket
                print("Bilgisayar asistanı buluta bağlandı.")
                continue
            
            if data.get("command") == "get_screen" and pc_connection:
                await pc_connection.send(json.dumps({"command": "get_screen"}))
            elif data.get("type") == "screen_data" and websocket != pc_connection:
                for client in connected_clients:
                    if client != websocket:
                        await client.send(message)
    except websockets.exceptions.ConnectionClosed:
        pass
    finally:
        connected_clients.remove(websocket)
        if websocket == pc_connection:
            pc_connection = None

async def main():
    async with websockets.serve(handler, "0.0.0.0", 8765):
        print("Bulut Köprü Sunucusu 8765 portunda çalışıyor...")
        await asyncio.Future()

if __name__ == "__main__":
    asyncio.run(main())
