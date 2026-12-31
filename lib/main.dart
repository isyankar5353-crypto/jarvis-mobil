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
  late WebSocketChannel _channel;
  String _baglantiDurumu = 'Bağlanıyor...';
  String? _base64Image;

  @override
  void initState() {
    super.initState();
    _baglantiKur();
  }

  void _baglantiKur() {
    try {
      _channel = WebSocketChannel.connect(
        Uri.parse('ws://192.168.1.101:8765'),
      );
      
      _channel.stream.listen((message) {
        final data = jsonDecode(message);
        if (data['type'] == 'screen_data') {
          setState(() {
            _base64Image = data['image'];
            _baglantiDurumu = 'Bağlandı & Ekran Alındı';
          });
        }
      }, onError: (error) {
        setState(() {
          _baglantiDurumu = 'Bağlantı Hatası: $error';
        });
      }, onDone: () {
        setState(() {
          _baglantiDurumu = 'Bağlantı Koptu';
        });
      });

      setState(() {
        _baglantiDurumu = 'Sunucuya Bağlanıldı';
      });
    } catch (e) {
      setState(() {
        _baglantiDurumu = 'Hata: $e';
      });
    }
  }

  void _ekranIste() {
    try {
      _channel.sink.add(jsonEncode({"command": "get_screen"}));
      setState(() {
        _baglantiDurumu = 'Ekran İsteği Gönderildi...';
      });
    } catch (e) {
      setState(() {
        _baglantiDurumu = 'İstek Gönderilemedi: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jarvis Uzaktan Kontrol')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              'Durum: $_baglantiDurumu',
              style: TextStyle(
                color: _baglantiDurumu.contains('Hata') || _baglantiDurumu.contains('Koptu')
                    ? Colors.red
                    : Colors.greenAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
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
