import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF042F2E),
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const HalkinSesiApp());
}

const Color kDeepForest = Color(0xFF064E3B);
const Color kEmeraldDark = Color(0xFF065F46);
const Color kMintBg = Color(0xFFECFDF5);

const List<String> kDistricts = [
  'Tüm İstanbul', 'Adalar', 'Arnavutköy', 'Ataşehir', 'Avcılar', 'Bağcılar',
  'Bahçelievler', 'Bakırköy', 'Başakşehir', 'Bayrampaşa', 'Beşiktaş', 'Beykoz',
  'Beylikdüzü', 'Beyoğlu', 'Büyükçekmece', 'Çatalca', 'Çekmeköy', 'Esenler',
  'Esenyurt', 'Eyüpsultan', 'Fatih', 'Gaziosmanpaşa', 'Güngören', 'Kadıköy',
  'Kağıthane', 'Kartal', 'Küçükçekmece', 'Maltepe', 'Pendik', 'Sancaktepe',
  'Sarıyer', 'Silivri', 'Sultanbeyli', 'Sultangazi', 'Şile', 'Şişli', 'Tuzla',
  'Ümraniye', 'Üsküdar', 'Zeytinburnu',
];

const Set<String> kAnatolian = {
  'Adalar', 'Ataşehir', 'Beykoz', 'Çekmeköy', 'Kadıköy', 'Kartal', 'Maltepe',
  'Pendik', 'Sancaktepe', 'Sultanbeyli', 'Şile', 'Tuzla', 'Ümraniye', 'Üsküdar',
};

String electricFor(String d) =>
    d == 'Tüm İstanbul' ? 'BEDAŞ / AYEDAŞ' : (kAnatolian.contains(d) ? 'AYEDAŞ' : 'BEDAŞ');

String makeSeal(String raw) {
  int h = 0x811c9dc5;
  for (final b in utf8.encode('HS_TRUST::$raw')) {
    h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF;
  }
  return 'HS-SEAL-${h.toRadixString(16).toUpperCase().padLeft(8, '0')}';
}

String fmtDate(DateTime dt) =>
    '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} '
    '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

const Set<String> kSafeWords = {
  'İstanbul', 'Belediyesi', 'Büyükşehir', 'Müdürlüğü', 'Mahallesi', 'Caddesi',
  'Sokağı', 'Bulvarı', 'Meydanı', 'Parkı', 'Okulu', 'Hastanesi', 'Türk', 'Telekom',
};

String sanitizeText(String input) {
  var out = input.replaceAll(RegExp(r'\b[1-9]\d{10}\b'), '[T.C. GİZLENDİ]');
  out = out.replaceAll(RegExp(r'\b(?:\+90|0)?\s*5\d{2}[\s\-]?\d{3}[\s\-]?\d{2}[\s\-]?\d{2}\b'), '[TELEFON GİZLENDİ]');
  out = out.replaceAll(RegExp(r'\b(0[1-9]|[1-7][0-9]|8[01])\s*[A-Za-zÇĞİÖŞÜçğıöşü]{1,3}\s*\d{2,4}\b'), '[PLAKA GİZLENDİ]');
  return out.replaceAllMapped(
    RegExp(r'\b([A-ZÇĞİÖŞÜ][a-zçğıöşü]{2,})\s+([A-ZÇĞİÖŞÜ][a-zçğıöşü]{2,})\b'),
    (m) => (kSafeWords.contains(m.group(1)) || kSafeWords.contains(m.group(2)) || kDistricts.contains(m.group(1)))
        ? m.group(0)!
        : '[İSİM GİZLENDİ]',
  );
}

class HalkinSesiApp extends StatelessWidget {
  const HalkinSesiApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Halkın Sesi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kDeepForest, primary: kDeepForest, onPrimary: Colors.white),
        scaffoldBackgroundColor: kMintBg,
        appBarTheme: const AppBarTheme(backgroundColor: kDeepForest, foregroundColor: Colors.white, elevation: 3),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(backgroundColor: kDeepForest, foregroundColor: Colors.white),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFFD1FAE5),
          indicatorColor: kDeepForest,
          iconTheme: WidgetStateProperty.resolveWith(
            (s) => IconThemeData(color: s.contains(WidgetState.selected) ? Colors.white : kDeepForest),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: kDeepForest,
          foregroundColor: Colors.white,
        ),
      ),
      home: const MainScreen(),
    );
  }
}

class InstItem {
  final String name, area, rate, avg;
  InstItem(this.name, this.area, this.rate, this.avg);
}

class IssueItem {
  final String id, code, seal, reporterId, district, category, institution, description, alias;
  final DateTime createdAt;
  final int daysWaiting;
  String status;
  bool adminApproved, pressNotified;
  int confirms;
  final String? imagePath;
  final List<Offset> blurZones;
  final double? lat, lng;

  IssueItem({
    required this.id, required this.code, required this.seal, required this.reporterId,
    required this.district, required this.category, required this.institution,
    required this.description, required this.alias, required this.createdAt,
    required this.daysWaiting, required this.status, required this.adminApproved,
    required this.confirms, this.pressNotified = false, this.imagePath,
    List<Offset>? blurZones, this.lat, this.lng,
  }) : blurZones = blurZones ?? [];
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final String _userId = 'vatandas_01';
  bool _admin = false;
  int _tab = 0;
  String _district = 'Arnavutköy';
  LatLng _gps = const LatLng(41.1856, 28.7412);
  String _filter = 'Tümü';
  final Set<String> _hidden = {}, _confirmed = {};
  final List<InstItem> _customInsts = [];

  late final List<IssueItem> _issues = [
    IssueItem(
      id: '1', code: 'HS-34-10482', seal: makeSeal('HS-34-10482'), reporterId: 'ornek_1',
      district: 'Arnavutköy', category: 'Altyapı', institution: 'Arnavutköy Belediyesi',
      description: 'Ana caddedeki derin çukur su doluyor, 34 ABC 123 plakalı araç hasar gördü.',
      alias: 'Gizli Bildirimci #4821', createdAt: DateTime.now().subtract(const Duration(days: 8)),
      daysWaiting: 8, status: 'open', adminApproved: true, confirms: 5, pressNotified: true,
      lat: 41.1856, lng: 28.7412,
    ),
    IssueItem(
      id: '2', code: 'HS-34-10519', seal: makeSeal('HS-34-10519'), reporterId: 'ornek_2',
      district: 'Kadıköy', category: 'Aydınlatma', institution: 'AYEDAŞ',
      description: 'Okul yolundaki 4 sokak lambası 2 haftadır yanmıyor, Ahmet Yılmaz durumu bildirdi.',
      alias: 'Gizli Bildirimci #9104', createdAt: DateTime.now().subtract(const Duration(days: 3)),
      daysWaiting: 3, status: 'in_progress', adminApproved: true, confirms: 4,
      lat: 40.9909, lng: 29.0293,
    ),
    IssueItem(
      id: '3', code: 'HS-34-10603', seal: makeSeal('HS-34-10603'), reporterId: 'ornek_3',
      district: 'Arnavutköy', category: 'Su / Kanalizasyon', institution: 'İSKİ',
      description: 'Park girişindeki rögar kapağı kırık, çocuklar için tehlike oluşturuyor.',
      alias: 'Misafir #3310', createdAt: DateTime.now().subtract(const Duration(days: 1)),
      daysWaiting: 1, status: 'pending_community', adminApproved: true, confirms: 2,
      lat: 41.1890, lng: 28.7380,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _detectGps();
  }

  Future<void> _detectGps() async {
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return;
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) setState(() => _gps = LatLng(pos.latitude, pos.longitude));
    } catch (_) {}
  }

  List<InstItem> get _institutions {
    final pre = _district == 'Tüm İstanbul' ? 'İstanbul İlçe' : _district;
    return [
      InstItem('$pre Belediyesi', 'Altyapı, Yol ve Temizlik', '%68', '2.4 İş Günü'),
      InstItem('İBB (Büyükşehir Belediyesi)', 'Ana Arter ve Ulaşım', '%64', '3.1 İş Günü'),
      InstItem(electricFor(_district), 'Elektrik ve Aydınlatma', '%74', '1.8 İş Günü'),
      InstItem('İSKİ', 'Su, Kanalizasyon ve Rögar', '%81', '1.2 İş Günü'),
      InstItem('İGDAŞ', 'Doğalgaz Hat Güvenliği', '%89', '0.8 İş Günü'),
      InstItem('İETT', 'Duraklar ve Toplu Ulaşım', '%71', '2.1 İş Günü'),
      InstItem('Türk Telekom / Altyapı', 'Açık Kablo ve Menhol', '%58', '4.2 İş Günü'),
      InstItem('Karayolları 1. Bölge Müd.', 'Otoyol ve Bağlantı Yolları', '%61', '3.8 İş Günü'),
      InstItem('$pre Zabıta Müdürlüğü', 'Kaldırım İşgali ve Çevre', '%76', '1.5 İş Günü'),
      InstItem('Çevre ve Şehircilik İl Müd.', 'Hafriyat ve Çevre', '%63', '3.5 İş Günü'),
      ..._customInsts,
    ];
  }

  void _addInstDialog() {
    final nCtrl = TextEditingController(), aCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yetkili Kurum Ekle'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Kurum Adı', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          TextField(controller: aCtrl, decoration: const InputDecoration(labelText: 'Sorumluluk Alanı', border: OutlineInputBorder())),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () {
              if (nCtrl.text.trim().length < 2) return;
              setState(() => _customInsts.add(InstItem(nCtrl.text.trim(), aCtrl.text.trim().isEmpty ? 'Kamu Hizmeti' : aCtrl.text.trim(), 'Yeni', 'Takip Başladı')));
              Navigator.pop(ctx);
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
  }

  void _toggleAdmin() {
    if (_admin) { setState(() => _admin = false); return; }
    final pin = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yönetici Girişi (Şifre: 1234)'),
        content: TextField(controller: pin, keyboardType: TextInputType.number, obscureText: true, decoration: const InputDecoration(labelText: 'Şifre', border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(onPressed: () { if (pin.text.trim() == '1234') { Navigator.pop(ctx); setState(() => _admin = true); } }, child: const Text('Giriş')),
        ],
      ),
    );
  }

  void _pickDistrict() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false, initialChildSize: 0.7,
        builder: (_, sc) => Column(children: [
          const Padding(padding: EdgeInsets.all(14), child: Text('İstanbul İlçesi Seçin (39 İlçe)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
          const Divider(height: 1),
          Expanded(child: ListView.builder(
            controller: sc, itemCount: kDistricts.length,
            itemBuilder: (_, i) {
              final d = kDistricts[i];
              return ListTile(
                title: Text(d, style: TextStyle(fontWeight: d == _district ? FontWeight.bold : FontWeight.normal)),
                trailing: d == _district ? const Icon(Icons.check_circle, color: kDeepForest) : null,
                onTap: () { setState(() => _district = d); Navigator.pop(ctx); },
              );
            },
          )),
        ]),
      ),
    );
  }

  List<IssueItem> get _visibleIssues => _issues.where((e) {
    if (_hidden.contains(e.id) || (!_admin && !e.adminApproved)) return false;
    if (_district != 'Tüm İstanbul' && e.district != _district) return false;
    if (_filter == 'Yönetici Onayı') return !e.adminApproved;
    if (_filter == 'İlgisiz (7+ Gün)') return e.status == 'open';
    if (_filter == 'İşlemde') return e.status == 'in_progress';
    if (_filter == 'Onay Bekleyen') return e.status == 'pending_community';
    if (_filter == 'Çözümlenen') return e.status == 'resolved';
    return true;
  }).toList();

  void _confirmIssue(IssueItem item) {
    if (_confirmed.contains(item.id)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Her kullanıcı 1 kez doğrulama yapabilir.')));
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Vatandaş Teyit Beyanı'),
        content: Text('${item.code} numaralı sorunun sahada devam ettiğini bizzat gözlemlediğinizi onaylıyor musunuz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(onPressed: () {
            Navigator.pop(ctx);
            setState(() {
              _confirmed.add(item.id);
              item.confirms++;
              if (item.status == 'pending_community' && item.confirms >= 3) item.status = 'open';
            });
          }, child: const Text('Doğruluyorum')),
        ],
      ),
    );
  }

  void _openAudit(IssueItem item) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Denetim Dosyası • ${item.code}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kDeepForest)),
          const Divider(),
          Text('Dijital Mühür: ${item.seal}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          Text('Zaman Damgası: ${fmtDate(item.createdAt)}', style: const TextStyle(fontSize: 12)),
          Text('Kurum / İlçe: ${item.institution} (${item.district})', style: const TextStyle(fontSize: 12)),
          Text('KVKK Gizlilik: İsim, plaka, telefon, T.C. ve ${item.blurZones.length} görsel alan korumalı', style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 12),
          if (_admin && !item.adminApproved)
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () { setState(() => _issues.removeWhere((x) => x.id == item.id)); Navigator.pop(ctx); }, child: const Text('Reddet', style: TextStyle(color: Colors.red)))),
              const SizedBox(width: 8),
              Expanded(child: FilledButton(onPressed: () { setState(() { item.adminApproved = true; item.status = 'pending_community'; }); Navigator.pop(ctx); }, child: const Text('İzin Ver ve Yayınla'))),
            ])
          else if (_admin && item.adminApproved)
            Wrap(spacing: 8, children: [
              ActionChip(label: const Text('İşlemde'), onPressed: () { setState(() => item.status = 'in_progress'); Navigator.pop(ctx); }),
              ActionChip(label: const Text('Çözümlendi'), onPressed: () { setState(() => item.status = 'resolved'); Navigator.pop(ctx); }),
              ActionChip(label: const Text('İlgisiz'), onPressed: () { setState(() => item.status = 'open'); Navigator.pop(ctx); }),
            ])
          else
            FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat')),
        ]),
      ),
    );
  }

  void _openCreate() async {
    final res = await showModalBottomSheet<IssueItem>(
      context: context, isScrollControlled: true,
      builder: (_) => CreateSheet(userId: _userId, district: _district == 'Tüm İstanbul' ? 'Arnavutköy' : _district, gps: _gps, institutions: _institutions, onAddInst: _addInstDialog),
    );
    if (res == null) return;
    final dup = _issues.any((e) => e.reporterId == _userId && e.district == res.district && e.category == res.category && e.status != 'resolved');
    if (dup) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aynı kişi aynı sorunu yalnızca 1 kez bildirebilir!')));
      return;
    }
    setState(() => _issues.insert(0, res));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Mühürlendi (${res.seal}). Yönetici onayına gönderildi.')));
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _issues.where((e) => !e.adminApproved).length;
    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          onTap: _pickDistrict,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.verified_user, size: 18, color: Color(0xFFA7F3D0)),
              const SizedBox(width: 6),
              const Text('Halkın Sesi', style: TextStyle(fontWeight: FontWeight.bold)),
              if (_admin) ...[
                const SizedBox(width: 6),
                Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(4)), child: const Text('YÖNETİCİ', style: TextStyle(fontSize: 10, color: Colors.black, fontWeight: FontWeight.bold))),
              ],
            ]),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(_district == 'Tüm İstanbul' ? 'Tüm İstanbul' : 'İstanbul / $_district', style: const TextStyle(fontSize: 12, color: Color(0xFFD1FAE5))),
              const Icon(Icons.arrow_drop_down, size: 18, color: Color(0xFFD1FAE5)),
            ]),
          ]),
        ),
        actions: [
          IconButton(icon: Icon(_admin ? Icons.admin_panel_settings : Icons.shield_outlined), onPressed: _toggleAdmin),
          IconButton(icon: const Icon(Icons.my_location), onPressed: _detectGps),
        ],
      ),
      body: [_buildFeed(pendingCount), _buildInstitutions(), _buildAccount(pendingCount)][_tab],
      floatingActionButton: _tab == 0 ? FloatingActionButton.extended(onPressed: _openCreate, icon: const Icon(Icons.camera_alt), label: const Text('Belgele')) : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab, onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.feed_outlined), label: 'Akış'),
          NavigationDestination(icon: Icon(Icons.account_balance_outlined), label: 'Kurumlar'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Hesap'),
        ],
      ),
    );
  }

  Widget _buildFeed(int pendingCount) {
    final filters = ['Tümü', if (_admin) 'Yönetici Onayı', 'İlgisiz (7+ Gün)', 'İşlemde', 'Onay Bekleyen', 'Çözümlenen'];
    if (!filters.contains(_filter)) _filter = 'Tümü';
    final items = _visibleIssues;
    return Column(children: [
      Container(
        width: double.infinity, color: _admin ? Colors.amber.shade100 : const Color(0xFFD1FAE5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Text(
          _admin ? 'Yönetici Modu: Onay bekleyen $pendingCount bildirim var.' : 'Dijital Mühürlü ve KVKK Korumalı • Yüz, plaka ve isimler gizlenir.',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _admin ? Colors.brown.shade900 : kDeepForest),
        ),
      ),
      SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          itemCount: filters.length, separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final f = filters[i], sel = _filter == f;
            return ChoiceChip(
              label: Text(f, style: TextStyle(color: sel ? Colors.white : kDeepForest, fontWeight: FontWeight.w600)),
              selected: sel, selectedColor: kDeepForest, backgroundColor: Colors.white, checkmarkColor: Colors.white,
              onSelected: (_) => setState(() => _filter = f),
            );
          },
        ),
      ),
      Expanded(
        child: items.isEmpty
            ? const Center(child: Text('Kayıt bulunmuyor.'))
            : ListView.bu
