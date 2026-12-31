import asyncio
import websockets
import json
import pyautogui
import base64
import io

async def pc_agent():
    uri = "ws://localhost:8765"
    while True:
        try:
            async with websockets.connect(uri) as websocket:
                await websocket.send(json.dumps({"role": "pc"}))
                print("Bulut sunucusuna başarıyla bağlandı.")
                async for message in websocket:
                    data = json.loads(message)
                    if data.get("command") == "get_screen":
                        screenshot = pyautogui.screenshot()
                        buffered = io.BytesIO()
                        screenshot.save(buffered, format="JPEG")
                        img_str = base64.b64encode(buffered.getvalue()).decode("utf-8")
                        await websocket.send(json.dumps({
                            "type": "screen_data",
                            "image": img_str
                        }))
        except Exception as e:
            print(f"Bağlantı hatası: {e}, 5 saniye sonra tekrar deneniyor...")
            await asyncio.sleep(5)

if __name__ == "__main__":
    asyncio.run(pc_agent())
