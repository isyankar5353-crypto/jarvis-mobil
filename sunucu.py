from http.server import HTTPServer, BaseHTTPRequestHandler
import pyautogui
import io
import urllib.parse

class EkranSunucusu(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/':
            self.send_response(200)
            self.send_header('Content-type', 'text/html; charset=utf-8')
            self.end_headers()
            html = """
            <html>
                <head>
                    <title>Jarvis Canlı Ekran</title>
                    <meta name="viewport" content="width=device-width, initial-scale=1">
                    <meta http-equiv="refresh" content="1">
                    <style>
                        body { background: #121212; color: #fff; text-align: center; font-family: sans-serif; margin: 0; padding: 10px; }
                        img { max-width: 100%; height: auto; border: 2px solid #00ffcc; border-radius: 8px; margin-top: 10px; }
                        h2 { color: #00ffcc; margin: 5px; }
                    </style>
                </head>
                <body>
                    <h2>Jarvis Canlı Ekran</h2>
                    <p>Her 1 saniyede bir güncelleniyor...</p>
                    <img src="/screenshot" />
                </body>
            </html>
            """
            self.wfile.write(html.encode('utf-8'))
        elif self.path == '/screenshot':
            try:
                screenshot = pyautogui.screenshot()
                buffered = io.BytesIO()
                screenshot.save(buffered, format="JPEG", quality=70)
                img_bytes = buffered.getvalue()

                self.send_response(200)
                self.send_header('Content-type', 'image/jpeg')
                self.send_header('Content-Length', str(len(img_bytes)))
                self.end_headers()
                self.wfile.write(img_bytes)
            except Exception as e:
                self.send_response(500)
                self.end_headers()
                self.wfile.write(str(e).encode('utf-8'))

def run(server_class=HTTPServer, handler_class=EkranSunucusu, port=8765):
    server_address = ('0.0.0.0', port)
    httpd = server_class(server_address, handler_class)
    print(f"Canlı Ekran Sunucusu http://192.168.1.101:{port} adresinde çalışıyor...")
    httpd.serve_forever()

if __name__ == '__main__':
    run()
