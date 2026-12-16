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
const Color kMintBg = Color(0xFFECFDF5);
enum AccountMode { registered, unregistered, hidden }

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

String rankTitle(int pts) =>
    pts >= 100 ? 'Altın Kent Denetçisi' : (pts >= 50 ? 'Gümüş Gözlemci' : 'Bronz Vatandaş');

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
        ? m.group(0)! : '[İSİM GİZLENDİ]',
  );
}

class HalkinSesiApp extends StatelessWidget {
  const HalkinSesiApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Halkın Sesi', debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kDeepForest, primary: kDeepForest, onPrimary: Colors.white),
        scaffoldBackgroundColor: kMintBg,
        appBarTheme: const AppBarTheme(backgroundColor: kDeepForest, foregroundColor: Colors.white, elevation: 3),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: kDeepForest, foregroundColor: Colors.white)),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFFD1FAE5), indicatorColor: kDeepForest,
          iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? Colors.white : kDeepForest)),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: kDeepForest, foregroundColor: Colors.white),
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
  int _tab = 0, _myPoints = 30;
  String _district = 'Arnavutköy', _filter = 'Tümü', _regName = '', _regEmail = '';
  LatLng _gps = const LatLng(41.1856, 28.7412);
  AccountMode _accountMode = AccountMode.hidden;
  final Set<String> _hidden = {}, _blocked = {}, _confirmed = {};
  final List<InstItem> _customInsts = [];

  String get _currentAlias {
    if (_accountMode == AccountMode.registered) {
      return _regName.trim().isNotEmpty ? '${_regName.trim()} (Kayıtlı)' : 'Kayıtlı Vatandaş #1042';
    }
    if (_accountMode == AccountMode.unregistered) return 'Kayıtsız Misafir #3310';
    return 'Gizli Bildirimci #4821';
  }

  late final List<IssueItem> _issues = [
    IssueItem(
      id: '1', code: 'HS-34-10482', seal: makeSeal('HS-34-10482'), reporterId: 'ornek_1',
      district: 'Arnavutköy', category: 'Altyapı', institution: 'Arnavutköy Belediyesi',
      description: 'Ana caddedeki derin çukur su doluyor, 34 ABC 123 plakalı araç hasar gördü.',
      alias: 'Gizli Bildirimci #7712', createdAt: DateTime.now().subtract(const Duration(days: 8)),
      daysWaiting: 8, status: 'open', adminApproved: true, confirms: 5, pressNotified: true,
      lat: 41.1856, lng: 28.7412,
    ),
    IssueItem(
      id: '2', code: 'HS-34-10519', seal: makeSeal('HS-34-10519'), reporterId: 'ornek_2',
      district: 'Kadıköy', category: 'Aydınlatma', institution: 'AYEDAŞ',
      description: 'Okul yolundaki 4 sokak lambası 2 haftadır yanmıyor, Ahmet Yılmaz durumu bildirdi.',
      alias: 'Kayıtlı Üye #2094', createdAt: DateTime.now().subtract(const Duration(days: 3)),
      daysWaiting: 3, status: 'in_progress', adminApproved: true, confirms: 4,
      lat: 40.9909, lng: 29.0293,
    ),
    IssueItem(
      id: '3', code: 'HS-34-10603', seal: makeSeal('HS-34-10603'), reporterId: 'ornek_3',
      district: 'Arnavutköy', category: 'Su / Kanalizasyon', institution: 'İSKİ',
      description: 'Park girişindeki rögar kapağı kırık, çocuklar için tehlike oluşturuyor.',
      alias: 'Kayıtsız Misafir #9104', createdAt: DateTime.now().subtract(const Duration(days: 1)),
      daysWaiting: 1, status: 'pending_community', adminApproved: true, confirms: 2,
      lat: 41.1890, lng: 28.7380,
    ),
  ];

  @override
  void initState() { super.initState(); _detectGps(); }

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
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Yetkili Kurum Ekle'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Kurum Adı', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        TextField(controller: aCtrl, decoration: const InputDecoration(labelText: 'Sorumluluk Alanı', border: OutlineInputBorder())),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
        FilledButton(onPressed: () {
          if (nCtrl.text.trim().length < 2) return;
          setState(() => _customInsts.add(InstItem(nCtrl.text.trim(), aCtrl.text.trim().isEmpty ? 'Kamu Hizmeti' : aCtrl.text.trim(), 'Yeni', 'Takip Başladı')));
          Navigator.pop(ctx);
        }, child: const Text('Ekle')),
      ],
    ));
  }

  void _toggleAdmin() {
    if (_admin) { setState(() => _admin = false); return; }
    final pin = TextEditingController();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Yönetici Girişi (Şifre: 1234)'),
      content: TextField(controller: pin, keyboardType: TextInputType.number, obscureText: true, decoration: const InputDecoration(labelText: 'Şifre', border: OutlineInputBorder())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
        FilledButton(onPressed: () { if (pin.text.trim() == '1234') { Navigator.pop(ctx); setState(() => _admin = true); } }, child: const Text('Giriş')),
      ],
    ));
  }

  void _pickDistrict() {
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (ctx) => DraggableScrollableSheet(
      expand: false, initialChildSize: 0.7,
      builder: (_, sc) => Column(children: [
        const Padding(padding: EdgeInsets.all(14), child: Text('İstanbul İlçesi Seçin (39 İlçe)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
        const Divider(height: 1),
        Expanded(child: ListView.builder(controller: sc, itemCount: kDistricts.length, itemBuilder: (_, i) {
          final d = kDistricts[i];
          return ListTile(
            title: Text(d, style: TextStyle(fontWeight: d == _district ? FontWeight.bold : FontWeight.normal)),
            trailing: d == _district ? const Icon(Icons.check_circle, color: kDeepForest) : null,
            onTap: () { setState(() => _district = d); Navigator.pop(ctx); },
          );
        })),
      ]),
    ));
  }

  List<IssueItem> get _visibleIssues => _issues.where((e) {
    if (_hidden.contains(e.id) || _blocked.contains(e.alias)) return false;
    if (!_admin && !e.adminApproved) return false;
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
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Vatandaş Teyit Beyanı'),
      content: Text('${item.code} numaralı sorunun sahada devam ettiğini bizzat gözlemlediğinizi onaylıyor musunuz? (+5 Puan)'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
        FilledButton(onPressed: () {
          Navigator.pop(ctx);
          setState(() {
            _confirmed.add(item.id);
            item.confirms++;
            _myPoints += 5;
            if (item.status == 'pending_community' && item.confirms >= 3) item.status = 'open';
          });
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Doğrulama eklendi (+5 Puan).')));
        }, child: const Text('Doğruluyorum')),
      ],
    ));
  }

  void _approveByAdmin(IssueItem item) {
    setState(() {
      item.adminApproved = true;
      item.status = 'pending_community';
      if (item.reporterId == _userId) _myPoints += 25;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bildirim onaylandı ve yayına alındı (+25 Puan).')));
  }

  void _openAudit(IssueItem item) {
    showModalBottomSheet(context: context, builder: (ctx) => Padding(
      padding: const EdgeInsets.all(16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Denetim Dosyası • ${item.code}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kDeepForest)),
        const Divider(),
        Text('Dijital Mühür: ${item.seal}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        Text('Zaman Damgası: ${fmtDate(item.createdAt)}', style: const TextStyle(fontSize: 12)),
        Text('Kurum / İlçe: ${item.institution} (${item.district})', style: const TextStyle(fontSize: 12)),
        Text('KVKK Gizlilik: İsim, plaka, telefon, T.C. ve ${item.blurZones.length} görsel alan korumalı', style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 10),
        if (_admin && !item.adminApproved)
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () { setState(() => _issues.removeWhere((x) => x.id == item.id)); Navigator.pop(ctx); }, child: const Text('Reddet', style: TextStyle(color: Colors.red)))),
            const SizedBox(width: 8),
            Expanded(child: FilledButton(onPressed: () { Navigator.pop(ctx); _approveByAdmin(item); }, child: const Text('İzin Ver ve Yayınla'))),
          ])
        else if (_admin && item.adminApproved)
          Wrap(spacing: 8, children: [
            ActionChip(label: const Text('İşlemde'), onPressed: () { setState(() => item.status = 'in_progress'); Navigator.pop(ctx); }),
            ActionChip(label: const Text('Çözümlendi'), onPressed: () { setState(() => item.status = 'resolved'); Navigator.pop(ctx); }),
            ActionChip(label: const Text('İlgisiz'), onPressed: () { setState(() => item.status = 'open'); Navigator.pop(ctx); }),
          ])
        else ...[
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () { setState(() => _hidden.add(item.id)); Navigator.pop(ctx); }, child: const Text('Raporla / Gizle', style: TextStyle(color: Colors.orange)))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(onPressed: () { setState(() => _blocked.add(item.alias)); Navigator.pop(ctx); }, child: const Text('Engelle', style: TextStyle(color: Colors.red)))),
          ]),
          const SizedBox(height: 6),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat')),
        ],
      ]),
    ));
  }

  void _openCreate() async {
    final res = await showModalBottomSheet<IssueItem>(
      context: context, isScrollControlled: true,
      builder: (_) => CreateSheet(userId: _userId, alias: _currentAlias, district: _district == 'Tüm İstanbul' ? 'Arnavutköy' : _district, gps: _gps, institutions: _institutions, onAddInst: _addInstDialog),
    );
    if (res == null) return;
    final dup = _issues.any((e) => e.reporterId == _userId && e.district == res.district && e.category == res.category && e.status != 'resolved');
    if (dup) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aynı kişi aynı sorunu yalnızca 1 kez bildirebilir!')));
      return;
    }
    setState(() => _issues.insert(0, res));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Mühürlendi (${res.seal}). Yönetici onayından sonra ekrana yansıyacaktır.')));
  }
// --- PARCA 1 SONU ---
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
          Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: const Color(0xFF042F2E), borderRadius: BorderRadius.circular(12)), child: Text('$_myPoints Puan', style: const TextStyle(fontSize: 11, color: Color(0xFFA7F3D0), fontWeight: FontWeight.bold)))),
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
      Container(width: double.infinity, color: const Color(0xFFD1FAE5), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7), child: const Text('Bağımsızlık, şeffaflık ve doğruluk temel ilkemizdir.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kDeepForest))),
      if (_admin) Container(width: double.infinity, color: Colors.amber.shade100, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), child: Text('Yönetici Modu: Onay bekleyen $pendingCount bildirim bulunuyor.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.brown.shade900))),
      SizedBox(height: 48, child: ListView.separated(
        scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        itemCount: filters.length, separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final f = filters[i], sel = _filter == f;
          return ChoiceChip(label: Text(f, style: TextStyle(color: sel ? Colors.white : kDeepForest, fontWeight: FontWeight.w600)), selected: sel, selectedColor: kDeepForest, backgroundColor: Colors.white, checkmarkColor: Colors.white, onSelected: (_) => setState(() => _filter = f));
        },
      )),
      Expanded(child: items.isEmpty ? const Center(child: Text('Kayıt bulunmuyor.')) : ListView.builder(padding: const EdgeInsets.fromLTRB(12, 4, 12, 80), itemCount: items.length, itemBuilder: (_, i) => _buildCard(items[i]))),
    ]);
  }

  Widget _buildCard(IssueItem item) {
    Color badge = const Color(0xFF334155);
    String label = 'Doğrulama Bekliyor (${item.confirms}/3)';
    if (!item.adminApproved) { badge = Colors.deepPurple.shade800; label = 'YÖNETİCİ ONAYI BEKLİYOR'; }
    else if (item.status == 'open') { badge = const Color(0xFF991B1B); label = (item.pressNotified || item.daysWaiting >= 7) ? 'İLGİSİZ • ${item.daysWaiting} Gün • Basına İletildi' : 'Kuruma İletildi • ${item.daysWaiting} Gün'; }
    else if (item.status == 'in_progress') { badge = const Color(0xFFB45309); label = 'İşlemde • Kurum İncelemesinde'; }
    else if (item.status == 'resolved') { badge = kDeepForest; label = 'Çözümlendi'; }

    final text = _admin ? item.description : sanitizeText(item.description);
    final done = _confirmed.contains(item.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 12), clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0x40064E3B))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: double.infinity, color: badge, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
          Text(item.code, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ])),
        if (item.imagePath != null)
          LayoutBuilder(builder: (_, c) {
            final w = c.maxWidth;
            return Stack(children: [
              Image.file(File(item.imagePath!), height: 190, width: w, fit: BoxFit.cover),
              if (!_admin) ...item.blurZones.map((pt) => Positioned(
                left: (pt.dx * w - 36).clamp(0.0, w - 72), top: (pt.dy * 190 - 22).clamp(0.0, 146.0),
                child: ClipRRect(borderRadius: BorderRadius.circular(8), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16), child: Container(width: 72, height: 44, color: Colors.black12))),
              )),
            ]);
          }),
        Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Chip(backgroundColor: const Color(0xFFD1FAE5), label: Text(item.institution, style: const TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.bold)), visualDensity: VisualDensity.compact)),
            const SizedBox(width: 6),
            Text(item.category, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
            IconButton(icon: const Icon(Icons.more_vert, size: 20), onPressed: () => _openAudit(item)),
          ]),
          Text(text, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 8),
          InkWell(onTap: () => _openAudit(item), child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(0xFFA7F3D0))),
            child: Row(children: [
              const Icon(Icons.verified_user, size: 14, color: kDeepForest),
              const SizedBox(width: 4),
              Expanded(child: Text('${item.seal} • ${fmtDate(item.createdAt)}', style: const TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.w600))),
              const Text('Denetim', style: TextStyle(fontSize: 11, color: kDeepForest, decoration: TextDecoration.underline)),
            ]),
          )),
          const SizedBox(height: 10),
          if (_admin && !item.adminApproved)
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => setState(() => _issues.removeWhere((x) => x.id == item.id)), child: const Text('Reddet', style: TextStyle(color: Colors.red)))),
              const SizedBox(width: 8),
              Expanded(child: FilledButton(onPressed: () => _approveByAdmin(item), child: const Text('İzin Ver ve Yayınla'))),
            ])
          else
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(child: Text('${item.alias} • ${item.district}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700), overflow: TextOverflow.ellipsis)),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD1FAE5), foregroundColor: kDeepForest),
                onPressed: () => _confirmIssue(item),
                icon: Icon(done ? Icons.verified : Icons.verified_outlined, size: 16),
                label: Text(done ? 'Teyit Edildi (${item.confirms})' : 'Doğrula (${item.confirms})'),
              ),
            ]),
        ])),
      ]),
    );
  }

  Widget _buildInstitutions() {
    final list = _institutions;
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 4), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('Kurumlar (${list.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kDeepForest)),
        FilledButton.icon(onPressed: _addInstDialog, icon: const Icon(Icons.add_business, size: 18), label: const Text('Yetkili Kurum Ekle')),
      ])),
      Expanded(child: ListView.builder(padding: const EdgeInsets.all(12), itemCount: list.length, itemBuilder: (_, i) {
        final inst = list[i];
        return Card(child: ListTile(
          leading: const CircleAvatar(backgroundColor: Color(0xFFD1FAE5), child: Icon(Icons.account_balance, color: kDeepForest)),
          title: Text(inst.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('${inst.area} • Ort: ${inst.avg}'),
          trailing: Chip(backgroundColor: const Color(0xFFD1FAE5), label: Text(inst.rate, style: const TextStyle(fontWeight: FontWeight.bold, color: kDeepForest))),
        ));
      })),
    ]);
  }

  Widget _accountOptionTile(AccountMode mode, String title, String sub, IconData icon) {
    final sel = _accountMode == mode;
    return Card(color: sel ? const Color(0xFFD1FAE5) : Colors.white, child: ListTile(
      leading: Icon(icon, color: kDeepForest),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: kDeepForest)),
      subtitle: Text(sub, style: const TextStyle(fontSize: 12)),
      trailing: Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off, color: kDeepForest),
      onTap: () => setState(() => _accountMode = mode),
    ));
  }

  Widget _buildAccount(int pendingCount) {
    final leaders = [
      {'name': 'Gizli Bildirimci #7712', 'pts': 145},
      {'name': 'Kayıtlı Üye #2094', 'pts': 110},
      {'name': _currentAlias, 'pts': _myPoints},
      {'name': 'Kayıtsız Misafir #9104', 'pts': 65},
    ]..sort((a, b) => (b['pts'] as int).compareTo(a['pts'] as int));

    return ListView(padding: const EdgeInsets.all(12), children: [
      Card(color: kDeepForest, child: Padding(padding: const EdgeInsets.all(14), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_currentAlias, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          Text(rankTitle(_myPoints), style: const TextStyle(color: Color(0xFFA7F3D0), fontSize: 12)),
          if (_accountMode == AccountMode.registered && _regEmail.trim().isNotEmpty)
            Text(_regEmail.trim(), style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ])),
        Chip(backgroundColor: const Color(0xFFD1FAE5), label: Text('$_myPoints Puan', style: const TextStyle(fontWeight: FontWeight.bold, color: kDeepForest))),
      ]))),
      const SizedBox(height: 8),
      const Text('Hesap Türü Seçimi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kDeepForest)),
      _accountOptionTile(AccountMode.registered, 'Kayıtlı Hesap', 'Ad ve e-posta ile doğrulanmış profil; puanlarınız kalıcı birikir.', Icons.how_to_reg),
      if (_accountMode == AccountMode.registered) Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), child: Column(children: [
        TextField(onChanged: (v) => setState(() => _regName = v), decoration: const InputDecoration(labelText: 'Ad Soyad (Kamu ekranında KVKK korumalı)', border: OutlineInputBorder(), isDense: true)),
        const SizedBox(height: 6),
        TextField(onChanged: (v) => setState(() => _regEmail = v), decoration: const InputDecoration(labelText: 'E-posta Adresi', border: OutlineInputBorder(), isDense: true)),
      ])),
      _accountOptionTile(AccountMode.unregistered, 'Kayıtsız Hesap', 'Üyelik oluşturmadan misafir koduyla hızlı bildirim yapın.', Icons.person_outline),
      _accountOptionTile(AccountMode.hidden, 'Gizli Hesap', 'Tam gizlilik; kimlik bilgileriniz hiçbir aşamada tutulmaz.', Icons.visibility_off),
      const SizedBox(height: 10),
      const Text('En Aktif Vatandaş Denetçileri', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kDeepForest)),
      ...leaders.map((u) => ListTile(dense: true, leading: const Icon(Icons.emoji_events, color: kDeepForest), title: Text(u['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)), subtitle: Text(rankTitle(u['pts'] as int), style: const TextStyle(fontSize: 11)), trailing: Text('${u['pts']} Puan', style: const TextStyle(fontWeight: FontWeight.bold, color: kDeepForest)))),
      const Divider(),
      SwitchListTile(title: Text(_admin ? 'Yönetici Modu Açık' : 'Yönetici Moduna Geç'), subtitle: Text('Onay bekleyen $pendingCount bildirim (Şifre: 1234)'), value: _admin, onChanged: (_) => _toggleAdmin()),
      Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(10)), child: const Text('Resmi Kurum Bilgilendirmesi: Halkın Sesi resmi bir devlet kurumu uygulaması değildir ve herhangi bir kamu kurumunu temsil etmez.', style: TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.w600))),
    ]);
  }
}

class CreateSheet extends StatefulWidget {
  final String userId, alias, district;
  final LatLng gps;
  final List<InstItem> institutions;
  final VoidCallback onAddInst;
  const CreateSheet({super.key, required this.userId, required this.alias, required this.district, required this.gps, required this.institutions, required this.onAddInst});
  @override
  State<CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends State<CreateSheet> {
  final _desc = TextEditingController(), _picker = ImagePicker();
  String? _photo, _inst;
  final List<Offset> _blurs = [];
  late String _district;
  LatLng? _latLng;
  String _cat = 'Altyapı';

  @override
  void initState() { super.initState(); _district = widget.district; _latLng = widget.gps; }

  String _defaultInst(String c) => c == 'Aydınlatma' ? electricFor(_district) : (c == 'Su / Kanalizasyon' ? 'İSKİ' : (c == 'Doğalgaz' ? 'İGDAŞ' : (c == 'Toplu Ulaşım' ? 'İETT' : '$_district Belediyesi')));

  @override
  Widget build(BuildContext context) {
    final dists = kDistricts.where((d) => d != 'Tüm İstanbul').toList();
    final cats = ['Altyapı', 'Aydınlatma', 'Su / Kanalizasyon', 'Doğalgaz', 'Toplu Ulaşım', 'Çevre / Çöp'];
    final names = widget.institutions.map((e) => e.name).toSet().toList();
    final activeInst = (_inst != null && names.contains(_inst)) ? _inst! : _defaultInst(_cat);
    if (!names.contains(activeInst)) names.insert(0, activeInst);

    return Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16), child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Yeni Sorun Belgele (${widget.alias})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kDeepForest)),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: () async {
          final f = await _picker.pickImage(source: ImageSource.camera, imageQuality: 75);
          if (f != null && mounted) setState(() { _photo = f.path; _blurs.clear(); });
        }, icon: const Icon(Icons.camera_alt), label: Text(_photo == null ? 'Fotoğraf Çek' : 'Yeniden Çek'))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(onPressed: () async {
          final p = await Navigator.push<LatLng>(context, MaterialPageRoute(builder: (_) => MapPicker(initial: _latLng ?? widget.gps)));
          if (p != null && mounted) setState(() => _latLng = p);
        }, icon: const Icon(Icons.map_outlined), label: const Text('Haritadan Seç'))),
      ]),
      if (_photo != null) ...[
        const SizedBox(height: 6),
        const Text('Yüz/plaka gizlemek için fotoğrafa dokunun:', style: TextStyle(fontSize: 11, color: kDeepForest)),
        LayoutBuilder(builder: (_, c) {
          final w = c.maxWidth;
          return GestureDetector(
            onTapDown: (d) => setState(() => _blurs.add(Offset((d.localPosition.dx / w).clamp(0.0, 1.0), (d.localPosition.dy / 160).clamp(0.0, 1.0)))),
            child: Stack(children: [
              Image.file(File(_photo!), width: w, height: 160, fit: BoxFit.cover),
              ..._blurs.map((pt) => Positioned(
                left: (pt.dx * w - 35).clamp(0.0, w - 70), top: (pt.dy * 160 - 20).clamp(0.0, 120.0),
                child: ClipRRect(borderRadius: BorderRadius.circular(6), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16), child: Container(width: 70, height: 40, color: Colors.black12))),
              )),
            ]),
          );
        }),
      ],
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(value: _district, decoration: const InputDecoration(labelText: 'İlçe', border: OutlineInputBorder()), items: dists.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(), onChanged: (v) => setState(() { _district = v!; _inst = null; })),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(value: _cat, decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()), items: cats.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(), onChanged: (v) => setState(() { _cat = v!; _inst = null; })),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: DropdownButtonFormField<String>(value: activeInst, isExpanded: true, decoration: const InputDecoration(labelText: 'Yetkili Kurum', border: OutlineInputBorder()), items: names.map((n) => DropdownMenuItem(value: n, child: Text(n, overflow: TextOverflow.ellipsis))).toList(), onChanged: (v) => setState(() => _inst = v))),
        const SizedBox(width: 6),
        IconButton.filledTonal(onPressed: () { Navigator.pop(context); widget.onAddInst(); }, icon: const Icon(Icons.add_business)),
      ]),
      const SizedBox(height: 8),
      TextField(controller: _desc, maxLines: 3, decoration: const InputDecoration(labelText: 'Sorunu açıklayın', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      FilledButton(onPressed: () {
        if (_desc.text.trim().length < 5) return;
        final now = DateTime.now(), code = 'HS-34-${now.millisecond + 10000}'
       Navigator.pop(context, IssueItem(id: now.millisecondsSinceEpoch.toString(), code: code, seal: makeSeal('$code|$_district|${now.toIso8601String()}'), reporterId: widget.userId, district: _district, category: _cat, institution: activeInst, description: _desc.text.trim(), alias: widget.alias, createdAt: now, daysWaiting: 0, status: 'pending_admin', adminApproved: false, confirms: 0, imagePath: _photo, blurZones: List.of(_blurs), lat: _latLng?.latitude, lng: _latLng?.longitude));
      }, child: const Text('Mühürle ve Yönetici Onayına Gönder')),
                      ])));
  }
}

class MapPicker extends StatefulWidget {
  final LatLng initial;
  const MapPicker({super.key, required this.initial});
  @override
  State<MapPicker> createState() => _MapPickerState();
}

class _MapPickerState extends State<MapPicker> {
  late LatLng _p;
  @override
  void initState() { super.initState(); _p = widget.initial; }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Haritadan Konum Seç'), actions: [TextButton(onPressed: () => Navigator.pop(context, _p), child: const Text('ONAYLA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))]),
      body: FlutterMap(
        options: MapOptions(initialCenter: _p, initialZoom: 14, onTap: (_, pt) => setState(() => _p = pt)),
        children: [
          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'org.halkinsesi.halkin_sesi'),
          MarkerLayer(markers: [Marker(point: _p, width: 44, height: 44, child: const Icon(Icons.location_pin, color: Colors.red, size: 44))]),
        ],
      ),
    );
  }
}
// --- DOSYA SONU ---
