import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'core.dart';

class EntertainmentPage extends StatefulWidget {
  const EntertainmentPage({super.key});

  @override
  State<EntertainmentPage> createState() => _EntertainmentPageState();
}

class _EntertainmentPageState extends State<EntertainmentPage> {
  static HttpServer? _gameServer;
  static int? _gamePort;
  static List<int>? _gameHtmlBytes;
  bool _launchingGame = false;

  Future<void> _launchKanatAvcisi() async {
    if (_launchingGame) return;
    setState(() => _launchingGame = true);
    try {
      _gameHtmlBytes ??= gzip.decode(base64Decode(_kKanatAvcisiGzBase64));
      if (_gameServer == null) {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        _gameServer = server;
        _gamePort = server.port;
        server.listen((HttpRequest req) {
          req.response.headers.contentType = ContentType.html;
          req.response.headers.set('Cache-Control', 'no-store');
          req.response.add(_gameHtmlBytes!);
          req.response.close();
        });
      }
      final uri = Uri.parse('http://127.0.0.1:$_gamePort/');
      var ok = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      if (!ok) {
        ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kanat Avcısı oyunu açılamadı.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Oyun başlatılamadı: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _launchingGame = false);
    }
  }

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
            subtitle: _launchingGame
                ? 'Kanat Avcısı açılıyor...'
                : 'Kanat Avcısı (v4) • Hemen Oyna',
            icon: Icons.sports_esports_outlined,
            onTap: _launchKanatAvcisi,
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

const String _kKanatAvcisiGzBase64 =
    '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';
