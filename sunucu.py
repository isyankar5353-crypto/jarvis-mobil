import os
from flask import Flask, render_template_string
from flask_sock import Sock
import pyautogui
import base64
import io

app = Flask(__name__)
sock = Sock(app)

HTML_ARAYUZ = """
<!DOCTYPE html>
<html>
<head>
    <title>Jarvis Mobil Kontrol</title>
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <style>
        body { background: #121212; color: #fff; font-family: sans-serif; text-align: center; margin: 0; padding: 20px; }
        h1 { color: #00ffcc; }
        button { background: #00ffcc; color: #000; border: none; padding: 15px 30px; font-size: 18px; font-weight: bold; border-radius: 8px; margin: 10px; cursor: pointer; }
        #ekran { max-width: 100%; border: 2px solid #00ffcc; border-radius: 8px; margin-top: 20px; }
        #sohbet { background: #1e1e1e; padding: 15px; border-radius: 8px; height: 150px; overflow-y: auto; text-align: left; margin-top: 20px; }
    </style>
</head>
<body>
    <h1>Jarvis Mobil Arayüzü</h1>
    <div>
        <button onclick="ekranIste()">Ekranı Yansit</button>
        <button onclick="komutGonder('ses_ac') sesi Ac</button>
    </div>
    <div>
        <img id="ekran" src="" alt="Bilgisayar Ekranı">
    </div>
    <div id="sohbet"></div>

    <script>
        const ws = new WebSocket('ws://' + window.location.host + '/ws');
        
        ws.onmessage = function(event) {
            const data = JSON.parse(event.data);
            if (data.type === 'ekran') {
                document.getElementById('ekran').src = 'data:image/jpeg;base64,' + data.image;
            } else if (data.type === 'mesaj') {
                const box = document.getElementById('sohbet');
                box.innerHTML += '<p>' + data.text + '</p>';
                box.scrollTop = box.scrollHeight;
            }
        };

        function ekranIste() {
            ws.send(JSON.stringify({command: 'get_screen'}));
        }

        function komutGonder(cmd) {
            ws.send(JSON.stringify({command: cmd}));
        }
    </script>
</body>
</html>
"""

@app.route('/')
def index():
    return render_template_string(HTML_ARAYUZ)

@sock.route('/ws')
def echo(ws):
    while True:
        data = ws.receive()
        if data is None:
            break
        import json
        msg = json.loads(data)
        cmd = msg.get('command')
        if cmd == 'get_screen':
            screenshot = pyautogui.screenshot()
            buffered = io.BytesIO()
            screenshot.save(buffered, format="JPEG", quality=60)
            img_str = base64.b64encode(buffered.getvalue()).decode('utf-8')
            ws.send(json.dumps({'type': 'ekran', 'image': img_str}))
        elif cmd == 'ses_ac':
            pyautogui.press('volumeup')
            ws.send(json.dumps({'type': 'mesaj', 'text': 'Bilgisayar sesi açıldı!'}))

if __name__ == '__main__':
    print("Jarvis Mobil Web/WebSocket Sunucusu Başlatılıyor...")
    app.run(host='0.0.0.0', port=5000)
