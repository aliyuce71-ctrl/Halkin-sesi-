import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'legal_compliance.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaviGozApp());
}

class MaviGozApp extends StatelessWidget {
  const MaviGozApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'maviGÖZ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0284C7)),
        useMaterial3: true,
      ),
      home: const LegalGate(child: HomeShell()),
    );
  }
}

class PhotoService {
  static final ImagePicker _picker = ImagePicker();

  static Future<File?> captureCompressed({
    ImageSource source = ImageSource.camera,
  }) async {
    final XFile? shot = await _picker.pickImage(
      source: source,
      maxWidth: 960,
      maxHeight: 960,
      imageQuality: 45,
    );
    if (shot == null) return null;
    final file = File(shot.path);
    if (!await file.exists() || await file.length() == 0) return null;
    return file;
  }

  static void openZoom(BuildContext context, File file) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Fotoğraf İnceleme'),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.0,
              child: Image.file(file, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  File? _lastPhoto;

  Future<void> _takePhoto() async {
    final file = await PhotoService.captureCompressed(source: ImageSource.camera);
    if (file != null && mounted) {
      setState(() => _lastPhoto = file);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _FeedTab(
        photo: _lastPhoto,
        onCapture: _takePhoto,
        onOpenPhoto: (f) => PhotoService.openZoom(context, f),
      ),
      const _SimpleTab(title: 'İstek', itemId: 'istek-panel'),
      const _SimpleTab(title: 'Keşfet', itemId: 'kesfet-panel'),
      const _SimpleTab(title: 'Sorun Haritası', itemId: 'sorun-haritasi'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/icon/mavigoz_logo.png',
              width: 26,
              height: 26,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
                  const SizedBox.shrink(),
            ),
            const SizedBox(width: 8),
            const Text('maviGÖZ'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'KVKK ve Yasal Bilgiler',
            icon: const Icon(Icons.policy_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LegalNoticeScreen()),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dynamic_feed_outlined),
            selectedIcon: Icon(Icons.dynamic_feed),
            label: 'Akış',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'İstek',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Keşfet',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Sorun Haritası',
          ),
        ],
      ),
    );
  }
}

class _FeedTab extends StatelessWidget {
  final File? photo;
  final VoidCallback onCapture;
  final void Function(File) onOpenPhoto;

  const _FeedTab({
    required this.photo,
    required this.onCapture,
    required this.onOpenPhoto,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('Yerel Bildirim Akışı')),
                    IconButton(
                      tooltip: 'Şikâyet / Telif Bildir',
                      icon: const Icon(Icons.report_gmailerrorred_outlined),
                      onPressed: () => showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) =>
                            const ContentModerationSheet(targetId: 'akis-1'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: onCapture,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Fotoğraf Çek ve Sıkıştır'),
                ),
                if (photo != null) ...[
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => onOpenPhoto(photo!),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        photo!,
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SimpleTab extends StatelessWidget {
  final String title;
  final String itemId;
  const _SimpleTab({required this.title, required this.itemId});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => ContentModerationSheet(targetId: itemId),
            ),
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Bildirim / Kaldırma Talebi'),
          ),
        ],
      ),
    );
  }
}
