import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';

void main() {
  runApp(const JarvisMobilApp());
}

class JarvisMobilApp extends StatelessWidget {
  const JarvisMobilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jarvis Uzaktan',
      theme: ThemeData.dark(),
      home: const KontrolSayifikasi(),
    );
  }
}

class KontrolSayifikasi extends StatefulWidget {
  const KontrolSayifikasi({super.key});

  @override
  State<KontrolSayifikasi> createState() => _KontrolSayifikasiState();
}

class _KontrolSayifikasiState extends State<KontrolSayifikasi> {
  // Bilgisayarın yerel IP adresi üzerinden WebSocket bağlantısı
  final _channel = WebSocketChannel.connect(
    Uri.parse('ws://192.168.1.101:8765'),
  );
  
  String? _base64Image;

  @override
  void initState() {
    super.initState();
    _channel.stream.listen((message) {
      final data = jsonDecode(message);
      if (data['type'] == 'screen_data') {
        setState(() {
          _base64Image = data['image'];
        });
      }
    });
  }

  void _ekranIste() {
    _channel.sink.add(jsonEncode({"command": "get_screen"}));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jarvis Uzaktan Kontrol')),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _base64Image == null
                  ? const Text('Henüz ekran görüntüsü alınmadı.\nCanlı Gör butonuna basın.')
                  : Image.memory(base64Decode(_base64Image!)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              onPressed: _ekranIste,
              icon: const Icon(Icons.screen_share),
              label: const Text('Ekranı Canlı Gör'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _channel.sink.close();
    super.dispose();
  }
}
