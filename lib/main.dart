import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

void main() {
  runApp(const JarvisMobilApp());
}

class JarvisMobilApp extends StatelessWidget {
  const JarvisMobilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jarvis Uzaktan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0F19),
        colorScheme: const ColorScheme.dark(primary: Color(0xFF38BDF8)),
      ),
      home: const JarvisAnaSayfa(),
    );
  }
}

class JarvisAnaSayfa extends StatefulWidget {
  const JarvisAnaSayfa({super.key});

  @override
  State<JarvisAnaSayfa> createState() => _JarvisAnaSayfaState();
}

class _JarvisAnaSayfaState extends State<JarvisAnaSayfa> {
  // BURAYA BİLGİSAYARININ TAILSCALE IP ADRESİNİ YAZ
  String _sunucuAdresi = '100.113.89.51:8765';

  WebSocketChannel? _channel;
  String _baglantiDurumu = 'Bağlanıyor...';
  bool _bagli = false;
  int _aktifSekme = 0;

  // Ekran verileri
  Uint8List? _ekranBytes;
  bool _canliAkis = false;
  Timer? _akisTimer;

  // Sohbet verileri
  final List> _mesajlar = [];
  final TextEditingController _mesajCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  bool _yanitBekleniyor = false;

  @override
  void initState() {
    super.initState();
    _baglantiKur();
  }

  void _baglantiKur() {
    _akisTimer?.cancel();
    _channel?.sink.close();
    setState(() {
      _bagli = false;
      _baglantiDurumu = 'Bağlanıyor ($_sunucuAdresi)...';
    });

    try {
      _channel = WebSocketChannel.connect(Uri.parse('ws://$_sunucuAdresi'));

      _channel!.stream.listen(
        (message) {
          final data = jsonDecode(message);
          final tip = data['type'];

          if (tip == 'history') {
            final liste = (data['messages'] as List?) ?? [];
            setState(() {
              _bagli = true;
              _baglantiDurumu = 'Bağlı';
              _mesajlar.clear();
              for (var m in liste) {
                final metin = (m['metin'] ?? '').toString();
                if (metin.isNotEmpty) {
                  _mesajlar.add({
                    'rol': (m['rol'] ?? 'asistan').toString(),
                    'metin': metin,
                    'zaman': (m['zaman'] ?? '').toString(),
                  });
                }
              }
            });
            _altaKaydir();
          } else if (tip == 'screen_data') {
            setState(() {
              _bagli = true;
              _baglantiDurumu = 'Bağlı';
              _ekranBytes = base64Decode(data['image']);
            });
          } else if (tip == 'chat_reply') {
            setState(() {
              _yanitBekleniyor = false;
              _mesajlar.add({
                'rol': 'asistan',
                'metin': (data['text'] ?? '').toString(),
                'zaman': (data['zaman'] ?? '').toString(),
              });
            });
            _altaKaydir();
          } else if (tip == 'status') {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(data['text'] ?? ''), duration: const Duration(seconds: 1)),
            );
          }
        },
        onError: (error) {
          setState(() {
            _bagli = false;
            _canliAkis = false;
            _akisTimer?.cancel();
            _baglantiDurumu = 'Bağlantı Hatası';
          });
        },
        onDone: () {
          setState(() {
            _bagli = false;
            _canliAkis = false;
            _akisTimer?.cancel();
            _baglantiDurumu = 'Bağlantı Koptu';
          });
        },
      );
    } catch (e) {
      setState(() {
        _bagli = false;
        _baglantiDurumu = 'Hata: $e';
      });
    }
  }

  void _altaKaydir() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    });
  }

  void _ekranIste() {
    if (_channel == null) return;
    try {
      _channel!.sink.add(jsonEncode({'command': 'get_screen'}));
    } catch (_) {}
  }

  void _canliAkisDegistir() {
    setState(() => _canliAkis = !_canliAkis);
    _akisTimer?.cancel();
    if (_canliAkis) {
      _ekranIste();
      _akisTimer = Timer.periodic(const Duration(seconds: 1), (_) => _ekranIste());
    }
  }

  void _mesajGonder() {
    final metin = _mesajCtrl.text.trim();
    if (metin.isEmpty || _channel == null || _yanitBekleniyor) return;
    _mesajCtrl.clear();
    setState(() {
      _yanitBekleniyor = true;
      _mesajlar.add({'rol': 'sen', 'metin': metin, 'zaman': 'Şimdi'});
    });
    _altaKaydir();
    _channel!.sink.add(jsonEncode({'command': 'chat', 'text': metin}));
  }

  void _pcKomut(String action) {
    _channel?.sink.add(jsonEncode({'command': 'pc_action', 'action': action}));
  }

  void _ipAyarDialog() {
    final ctrl = TextEditingController(text: _sunucuAdresi);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sunucu IP (Tailscale)'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: '100.x.x.x:8765'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () {
              setState(() => _sunucuAdresi = ctrl.text.trim());
              Navigator.pop(context);
              _baglantiKur();
            },
            child: const Text('Bağlan'),
          ),
        ],
      ),
    );
  }

  Widget _sohbetSekmesi() {
    return Column(
      children: [
        Expanded(
          child: _mesajlar.isEmpty
              ? const Center(child: Text('Henüz mesaj yok. Jarvis\'e bir şey yaz!'))
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(10),
                  itemCount: _mesajlar.length,
                  itemBuilder: (_, i) {
                    final m = _mesajlar[i];
                    final senMi = m['rol'] == 'sen';
                    return Align(
                      alignment: senMi ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                        decoration: BoxDecoration(
                          color: senMi ? const Color(0xFF172554) : const Color(0xFF111827),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: senMi ? const Color(0xFF1D4ED8) : const Color(0xFF1F2937)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${senMi ? "👤 Sen" : "⚡ Jarvis"} • ${m['zaman']}',
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                            const SizedBox(height: 4),
                            SelectableText(m['metin'] ?? '', style: const TextStyle(fontSize: 14)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_yanitBekleniyor)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text('⏳ Jarvis düşünüyor...', style: TextStyle(color: Colors.amber)),
          ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _mesajCtrl,
                  onSubmitted: (_) => _mesajGonder(),
                  decoration: InputDecoration(
                    hintText: 'Jarvis\'e mesaj yaz...',
                    filled: true,
                    fillColor: const Color(0xFF111827),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _mesajGonder, icon: const Icon(Icons.send)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ekranSekmesi() {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: _ekranBytes == null
                ? const Text('Ekranı görmek için aşağıdaki butona bas.')
                : InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Image.memory(_ekranBytes!, gaplessPlayback: true),
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: _ekranIste,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Anlık Çek'),
              ),
              ElevatedButton.icon(
                onPressed: _canliAkisDegistir,
                style: ElevatedButton.styleFrom(backgroundColor: _canliAkis ? Colors.red : const Color(0xFF1D4ED8)),
                icon: Icon(_canliAkis ? Icons.stop : Icons.play_arrow),
                label: Text(_canliAkis ? 'Akışı Durdur' : 'Canlı Akış'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(onPressed: () => _pcKomut('vol_down'), icon: const Icon(Icons.volume_down)),
              IconButton(onPressed: () => _pcKomut('vol_mute'), icon: const Icon(Icons.volume_off)),
              IconButton(onPressed: () => _pcKomut('vol_up'), icon: const Icon(Icons.volume_up)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('⚡ JARVIS Mobil', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            Text(
              _baglantiDurumu,
              style: TextStyle(fontSize: 11, color: _bagli ? Colors.greenAccent : Colors.redAccent),
            ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _baglantiKur, tooltip: 'Yeniden Bağlan'),
          IconButton(icon: const Icon(Icons.settings), onPressed: _ipAyarDialog, tooltip: 'IP Ayarla'),
        ],
      ),
      body: _aktifSekme == 0 ? _sohbetSekmesi() : _ekranSekmesi(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _aktifSekme,
        backgroundColor: const Color(0xFF111827),
        onTap: (i) => setState(() => _aktifSekme = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Jarvis Sohbet'),
          BottomNavigationBarItem(icon: Icon(Icons.desktop_windows), label: 'Canlı Ekran'),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _akisTimer?.cancel();
    _channel?.sink.close();
    _mesajCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }
}