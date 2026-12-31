import asyncio
import websockets
import json
import pyautogui
import base64
import io

async def pc_agent():
    uri = "ws://192.168.1.101:8765"
    while True:
        try:
            async with websockets.connect(uri, max_size=None) as websocket:
                await websocket.send(json.dumps({"role": "pc"}))
                print("Bulut sunucusuna başarıyla bağlandı.")
                async for message in websocket:
                    data = json.loads(message)
                    if data.get("command") == "get_screen":
                        screenshot = pyautogui.screenshot()
                        screenshot.thumbnail((1280, 720))  # Hızlı ve hafif aktarım
                        buffered = io.BytesIO()
                        screenshot.save(buffered, format="JPEG", quality=60)
                        img_str = base64.b64encode(buffered.getvalue()).decode("utf-8")
                        await websocket.send(json.dumps({
                            "type": "screen_data",
                            "image": img_str
                        }))
                        print(f"-> Ekran gönderildi ({len(img_str) // 1024} KB)")
        except Exception as e:
            print(f"Bağlantı hatası: {e}, 5 saniye sonra tekrar deneniyor...")
            await asyncio.sleep(5)

if __name__ == "__main__":
    asyncio.run(pc_agent())
