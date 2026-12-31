import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'core.dart';

class EntertainmentPage extends StatelessWidget {
  const EntertainmentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Eğlence'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildButtonCard(
            title: 'Oyun',
            subtitle: 'Kanat Avcısı (v4) • Tam Ekran Hemen Oyna',
            icon: Icons.sports_esports_outlined,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const _KanatAvcisiScreen()),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildButtonCard(
            title: 'Müzik',
            subtitle: 'Müzik ve ses içerikleri',
            icon: Icons.music_note_outlined,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Müzik bölümü yakında eklenecek.')),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildButtonCard(
            title: 'Bilmece - Bulmaca',
            subtitle: 'Zeka soruları, bilmeceler ve bulmacalar',
            icon: Icons.extension_outlined,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Bilmece - Bulmaca bölümü yakında eklenecek.')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildButtonCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      color: const Color(0xFFF0FDF4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: kDeepForest, width: 1.5),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        leading: CircleAvatar(
          backgroundColor: kDeepForest,
          child: Icon(icon, color: Colors.white),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: kDeepForest,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right, color: kDeepForest),
        onTap: onTap,
      ),
    );
  }
}

class _KanatAvcisiScreen extends StatefulWidget {
  const _KanatAvcisiScreen();

  @override
  State<_KanatAvcisiScreen> createState() => _KanatAvcisiScreenState();
}

class _KanatAvcisiScreenState extends State<_KanatAvcisiScreen> {
  static String? _cachedHtml;
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    _cachedHtml ??= utf8.decode(gzip.decode(base64Decode(_kKanatAvcisiGzBase64)));
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..enableZoom(false)
      ..setBackgroundColor(const Color(0xFF07090E))
      ..loadHtmlString(_cachedHtml!, baseUrl: 'https://kanatavcisi.local/');
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07090E),
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: WebViewWidget(controller: _controller),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Oyundan Çık',
                icon: const Icon(Icons.close, color: Colors.white, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const String _kKanatAvcisiGzBase64 =
    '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';
