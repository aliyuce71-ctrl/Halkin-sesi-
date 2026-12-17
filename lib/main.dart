import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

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
  'Sokağı', 'Bulvarı', 'Meydanı', 'Parkı', 'Okulu', 'Hastanesi', 'Türk',
  'Telekom', 'Zabıta', 'Bölge', 'Çevre', 'Şehircilik', 'İl',
};

String sanitizeText(String input) {
  var out = input.replaceAll(RegExp(r'\b[1-9]\d{10}\b'), '[T.C. GİZLENDİ]');
  out = out.replaceAll(
    RegExp(r'\b(?:\+90|0)?\s*5\d{2}[\s\-]?\d{3}[\s\-]?\d{2}[\s\-]?\d{2}\b'),
    '[TELEFON GİZLENDİ]',
  );
  out = out.replaceAll(
    RegExp(r'\b(0[1-9]|[1-7][0-9]|8[01])\s*[A-Za-zÇĞİÖŞÜçğıöşü]{1,3}\s*\d{2,4}\b'),
    '[PLAKA GİZLENDİ]',
  );
  return out.replaceAllMapped(
    RegExp(r'\b([A-ZÇĞİÖŞÜ][a-zçğıöşü]{2,})\s+([A-ZÇĞİÖŞÜ][a-zçğıöşü]{2,})\b'),
    (m) => (kSafeWords.contains(m.group(1)) ||
            kSafeWords.contains(m.group(2)) ||
            kDistricts.contains(m.group(1)))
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
        colorScheme: ColorScheme.fromSeed(
          seedColor: kDeepForest,
          primary: kDeepForest,
          onPrimary: Colors.white,
          secondary: kEmeraldDark,
        ),
        scaffoldBackgroundColor: kMintBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: kDeepForest,
          foregroundColor: Colors.white,
          iconTheme: IconThemeData(color: Colors.white),
          elevation: 3,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: kDeepForest,
            foregroundColor: Colors.white,
          ),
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
  final String? email, webUrl;
  InstItem(this.name, this.area, this.rate, this.avg, {this.email, this.webUrl});
}

class IssueItem {
  final String id, code, seal, reporterId, district, category, institution, description, alias;
  final DateTime createdAt;
  final int daysWaiting;
  String status;
  bool adminApproved, pressNotified;
  int confirms;
  final String? imagePath, imageUrl;
  final List<Offset> blurZones;
  final double? lat, lng, gpsAccuracy;
  final bool liveCamera, gpsVerified, legalAccepted;

  IssueItem({
    required this.id,
    required this.code,
    required this.seal,
    required this.reporterId,
    required this.district,
    required this.category,
    required this.institution,
    required this.description,
    required this.alias,
    required this.createdAt,
    required this.daysWaiting,
    required this.status,
    required this.adminApproved,
    required this.confirms,
    this.pressNotified = false,
    this.imagePath,
    this.imageUrl,
    List<Offset>? blurZones,
    this.lat,
    this.lng,
    this.liveCamera = false,
    this.gpsVerified = false,
    this.legalAccepted = true,
    this.gpsAccuracy,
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
  bool _showAdminPin = false;
  final TextEditingController _adminPinCtrl = TextEditingController();
  final TextEditingController _regNameCtrl = TextEditingController();
  final TextEditingController _regEmailCtrl = TextEditingController();

  int _tab = 0;
  int _myPoints = 30;
  String _district = 'Arnavutköy';
  String _filter = 'Tümü';
  String _regName = '';
  String _regEmail = '';
  String? _focusInst;
  LatLng _gps = const LatLng(41.1856, 28.7412);
  AccountMode _accountMode = AccountMode.hidden;

  final Set<String> _hidden = {}, _blocked = {}, _confirmed = {};
  final List<InstItem> _customInsts = [];

  static const String _kContactsKey = 'hs_inst_contacts_v1';
  static const String _kCustomInstsKey = 'hs_custom_insts_v1';
  static const String _kDirUrlKey = 'hs_inst_dir_url_v1';
  static const String _kSiteUrlKey = 'hs_site_url_v1';

  Map<String, Map<String, String>> _instContacts = {};
  String _directoryUrl = '';
  String _siteUrl = '';
  String _lastSiteSync = '';
  bool _fetchingAllEmails = false;
  bool _syncingSite = false;
  String? _fetchingInstName;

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
    IssueItem(
      id: '4', code: 'HS-34-10640', seal: makeSeal('HS-34-10640'), reporterId: 'ornek_4',
      district: 'Arnavutköy', category: 'Aydınlatma', institution: 'BEDAŞ',
      description: 'Merkez sokaktaki arızalı sokak lambası için ekip yönlendirildi.',
      alias: 'Gizli Bildirimci #5120', createdAt: DateTime.now().subtract(const Duration(days: 2)),
      daysWaiting: 2, status: 'in_progress', adminApproved: true, confirms: 3,
      lat: 41.1815, lng: 28.7345,
    ),
    IssueItem(
      id: '5', code: 'HS-34-10688', seal: makeSeal('HS-34-10688'), reporterId: 'ornek_5',
      district: 'Arnavutköy', category: 'Toplu Ulaşım', institution: 'İETT',
      description: 'Kırık otobüs durağı camı yenilendi ve çevre temizlendi.',
      alias: 'Kayıtlı Üye #4401', createdAt: DateTime.now().subtract(const Duration(days: 5)),
      daysWaiting: 0, status: 'resolved', adminApproved: true, confirms: 4,
      lat: 41.1912, lng: 28.7495,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _detectGps();
    _loadInstContacts();
    _loadSiteSettings();
  }

  @override
  void dispose() {
    _adminPinCtrl.dispose();
    _regNameCtrl.dispose();
    _regEmailCtrl.dispose();
    super.dispose();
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

  void _submitAdminPin() {
    if (_adminPinCtrl.text.trim() == '1234') {
      setState(() {
        _admin = true;
        _showAdminPin = false;
        _adminPinCtrl.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Yönetici modu açıldı.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hatalı yönetici şifresi!')),
      );
    }
  }

  void _pickDistrict() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (_, sc) => Column(children: [
          const Padding(
            padding: EdgeInsets.all(14),
            child: Text('İstanbul İlçesi Seçin (39 İlçe)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              controller: sc,
              itemCount: kDistricts.length,
              itemBuilder: (_, i) {
                final d = kDistricts[i];
                return ListTile(
                  title: Text(d, style: TextStyle(fontWeight: d == _district ? FontWeight.bold : FontWeight.normal)),
                  trailing: d == _district ? const Icon(Icons.check_circle, color: kDeepForest) : null,
                  onTap: () {
                    setState(() => _district = d);
                    Navigator.pop(ctx);
                  },
                );
              },
            ),
          ),
        ]),
      ),
    );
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Her kullanıcı 1 kez onay verebilir.')),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Vatandaş Onay Beyanı'),
        content: Text('${item.code} numaralı sorunun sahada devam ettiğini bizzat gözlemlediğinizi onaylıyor musunuz? (+5 Puan)'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _confirmed.add(item.id);
                item.confirms++;
                _myPoints += 5;
                if (item.status == 'pending_community' && item.confirms >= 3) item.status = 'open';
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Onay eklendi (+5 Puan).')),
              );
            },
            child: const Text('Onaylıyorum'),
          ),
        ],
      ),
    );
  }

  void _approveByAdmin(IssueItem item) {
    final bonus = (item.liveCamera && item.gpsVerified) ? 10 : 0;
    setState(() {
      item.adminApproved = true;
      item.status = 'pending_community';
      if (item.reporterId == _userId) _myPoints += 25 + bonus;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Bildirim yönetici onayından geçti ve yayına alındı (+${25 + bonus} Puan${bonus > 0 ? ', Anlık Kamera + GPS bonusu dahil' : ''}).',
        ),
      ),
    );
  }

  void _openAudit(IssueItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Denetim Dosyası • ${item.code}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kDeepForest)),
            const Divider(),
            Text('Dijital Mühür: ${item.seal}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            Text('Zaman Damgası: ${fmtDate(item.createdAt)}', style: const TextStyle(fontSize: 12)),
            Text('Kurum / İlçe: ${item.institution} (${item.district})', style: const TextStyle(fontSize: 12)),
            Text('KVKK Gizlilik: İsim, plaka, telefon, T.C. ve ${item.blurZones.length} görsel alan korumalı', style: const TextStyle(fontSize: 12)),
            Text(
              'Kanıt Durumu: ${item.liveCamera ? 'Anlık Kamera' : 'Görsel Yok/Diğer'} • ${item.gpsVerified ? 'GPS Eşleşti${item.gpsAccuracy != null ? ' (±${item.gpsAccuracy!.round()} m)' : ''}' : 'GPS Eşleşmedi'}',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              'Sorumluluk Onayı: ${item.legalAccepted ? 'Doğruluk ve hukuki sorumluluk onaylandı' : 'Belirtilmedi'}',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            if (_siteBaseUrl().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openExternalUrl(_siteIssueUrl(item));
                  },
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Web Sayfasında Aç'),
                ),
              ),
            if (_admin && !item.adminApproved)
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() => _issues.removeWhere((x) => x.id == item.id));
                      Navigator.pop(ctx);
                    },
                    child: const Text('Reddet', style: TextStyle(color: Colors.red)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _approveByAdmin(item);
                    },
                    child: const Text('İzin Ver ve Yayınla'),
                  ),
                ),
              ])
            else if (_admin && item.adminApproved)
              Wrap(spacing: 8, children: [
                ActionChip(label: const Text('İşlemde'), onPressed: () { setState(() => item.status = 'in_progress'); Navigator.pop(ctx); }),
                ActionChip(label: const Text('Çözümlendi'), onPressed: () { setState(() => item.status = 'resolved'); Navigator.pop(ctx); }),
                ActionChip(label: const Text('İlgisiz'), onPressed: () { setState(() => item.status = 'open'); Navigator.pop(ctx); }),
              ])
            else ...[
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() => _hidden.add(item.id));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('İçerik raporlandı ve gizlendi.')));
                    },
                    child: const Text('Raporla / Gizle', style: TextStyle(color: Colors.orange)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() => _blocked.add(item.alias));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kullanıcı engellendi.')));
                    },
                    child: const Text('Engelle', style: TextStyle(color: Colors.red)),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat')),
            ],
          ],
        ),
      ),
    );
  }

  void _openCreate() async {
    final res = await showModalBottomSheet<IssueItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CreateSheet(
        userId: _userId,
        alias: _currentAlias,
        district: _district == 'Tüm İstanbul' ? 'Arnavutköy' : _district,
        gps: _gps,
        institutions: _institutions,
        onAddInst: _addInstDialog,
      ),
    );
    if (res == null) return;
    final dup = _issues.any((e) =>
        e.reporterId == _userId &&
        e.district == res.district &&
        e.category == res.category &&
        e.status != 'resolved');
    if (dup) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aynı kişi aynı sorunu yalnızca 1 kez bildirebilir!')),
        );
      }
      return;
    }
    setState(() => _issues.insert(0, res));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Mühürlendi (${res.seal}). Yönetici kontrolünden sonra yayınlanacaktır.')),
      );
    }
  }

  String _emailFor(String name) => _instContacts[name]?['email'] ?? '';
  String _webUrlFor(String name) => _instContacts[name]?['webUrl'] ?? '';
  String _sourceFor(String name) => _instContacts[name]?['source'] ?? '';
  String _updatedFor(String name) => _instContacts[name]?['updatedAt'] ?? '';

  Future<void> _loadInstContacts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawContacts = prefs.getString(_kContactsKey);
      final rawCustom = prefs.getString(_kCustomInstsKey);
      final dirUrl = prefs.getString(_kDirUrlKey) ?? '';

      final loadedContacts = <String, Map<String, String>>{};
      if (rawContacts != null && rawContacts.isNotEmpty) {
        final decoded = jsonDecode(rawContacts) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is Map) {
            loadedContacts[k] = v.map((mk, mv) => MapEntry(mk.toString(), mv?.toString() ?? ''));
          }
        });
      }

      final loadedCustom = <InstItem>[];
      if (rawCustom != null && rawCustom.isNotEmpty) {
        final decoded = jsonDecode(rawCustom) as List<dynamic>;
        for (final x in decoded) {
          if (x is Map && (x['name']?.toString().trim().isNotEmpty ?? false)) {
            loadedCustom.add(InstItem(
              x['name'].toString(),
              x['area']?.toString() ?? 'Kamu Hizmeti',
              x['rate']?.toString() ?? 'Yeni',
              x['avg']?.toString() ?? 'Takip Başladı',
            ));
          }
        }
      }

      if (mounted) {
        setState(() {
          _instContacts = loadedContacts;
          _directoryUrl = dirUrl;
          if (loadedCustom.isNotEmpty) {
            _customInsts
              ..clear()
              ..addAll(loadedCustom);
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _saveInstContacts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kContactsKey, jsonEncode(_instContacts));
      await prefs.setString(_kDirUrlKey, _directoryUrl);
      final customJson = _customInsts
          .map((x) => {'name': x.name, 'area': x.area, 'rate': x.rate, 'avg': x.avg})
          .toList();
      await prefs.setString(_kCustomInstsKey, jsonEncode(customJson));
    } catch (_) {}
  }

  void _setInstContact(String name, {String? email, String? webUrl, String? source}) {
    final prev = Map<String, String>.from(_instContacts[name] ?? {});
    if (email != null) prev['email'] = email.trim().toLowerCase();
    if (webUrl != null) prev['webUrl'] = webUrl.trim();
    if (source != null) prev['source'] = source;
    prev['updatedAt'] = fmtDate(DateTime.now());
    _instContacts[name] = prev;
  }

  Uri? _normalizeUrl(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return null;
    final withScheme = (t.startsWith('http://') || t.startsWith('https://')) ? t : 'https://$t';
    final uri = Uri.tryParse(withScheme);
    if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) return null;
    return uri;
  }

  bool _isValidPublicEmail(String email) {
    final e = email.trim().toLowerCase();
    if (e.length > 80 || e.startsWith('.') || e.contains('..')) return false;
    if (!RegExp(r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,12}$').hasMatch(e)) return false;
    const badExts = ['.png', '.jpg', '.jpeg', '.gif', '.webp', '.svg', '.css', '.js', '.ico', '.pdf', '.woff'];
    const badParts = ['example.', 'sentry.', 'wixpress.', 'yourdomain', 'domain.com', 'email.com', 'schema.org', 'w3.org', 'noreply@', 'no-reply@', 'donotreply@'];
    return !badExts.any(e.endsWith) && !badParts.any(e.contains);
  }

  Future?> _httpGetText(Uri uri) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 10));
      req.followRedirects = true;
      req.maxRedirects = 4;
      req.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0 (Linux; Android 13) HalkinSesi/1.0');
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final bytes = <int>[];
      await for (final chunk in res.timeout(const Duration(seconds: 10))) {
        bytes.addAll(chunk);
        if (bytes.length > 512000) break;
      }
      return {
        'body': utf8.decode(bytes, allowMalformed: true),
        'ct': res.headers.contentType?.mimeType.toLowerCase() ?? '',
      };
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  List<String> _extractEmailsFromHtml(String html, Uri uri) {
    final norm = html
        .replaceAll(RegExp(r'&#64;|&commat;|%40', caseSensitive: false), '@')
        .replaceAll(RegExp(r'&#46;|&period;', caseSensitive: false), '.')
        .replaceAll(RegExp(r'\s*(\[at\]|\(at\)|\{at\}|\[et\]|\(et\))\s*', caseSensitive: false), '@')
        .replaceAll(RegExp(r'\s*(\[dot\]|\(dot\)|\{dot\})\s*', caseSensitive: false), '.');

    final mailtoSet = <String>{};
    for (final m in RegExp(r'''mailto:([^"'\s<>?#]+)''', caseSensitive: false).allMatches(norm)) {
      var cand = m.group(1) ?? '';
      try { cand = Uri.decodeComponent(cand); } catch (_) {}
      cand = cand.trim().toLowerCase();
      if (_isValidPublicEmail(cand)) mailtoSet.add(cand);
    }

    final found = <String>{...mailtoSet};
    for (final m in RegExp(r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,12}').allMatches(norm)) {
      final cand = (m.group(0) ?? '').trim().toLowerCase();
      if (_isValidPublicEmail(cand)) found.add(cand);
    }

    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    final hostCore = host.split('.').first;
    final keyRe = RegExp(r'(iletisim|bilgi|cozum|beyazmasa|info|destek|kurumsal|halk)');
    int score(String e) {
      var s = 0;
      if (mailtoSet.contains(e)) s += 50;
      if (hostCore.length >= 3 && e.contains(hostCore)) s += 30;
      if (e.endsWith('.bel.tr') || e.endsWith('.gov.tr')) s += 20;
      if (keyRe.hasMatch(e)) s += 15;
      if (e.endsWith('.kep.tr')) s -= 5;
      return s;
    }

    final list = found.toList();
    list.sort((a, b) => score(b).compareTo(score(a)));
    return list;
  }

  Future<List<String>> _scanEmailsFromSite(Uri baseUri) async {
    final candidates = <Uri>[baseUri];
    if (baseUri.path.isEmpty || baseUri.path == '/') {
      candidates.add(baseUri.replace(path: '/iletisim'));
      candidates.add(baseUri.replace(path: '/bize-ulasin'));
      candidates.add(baseUri.replace(path: '/kurumsal/iletisim'));
    }
    final all = <String>{};
    for (final u in candidates) {
      final res = await _httpGetText(u);
      if (res == null) continue;
      all.addAll(_extractEmailsFromHtml(res['body']!, u));
      if (all.isNotEmpty) break;
    }
    return all.toList();
  }

  Future<int> _importDirectoryFromJsonUrl(String rawUrl) async {
    final uri = _normalizeUrl(rawUrl);
    if (uri == null) return -1;
    final res = await _httpGetText(uri);
    if (res == null) return -1;
    try {
      final decoded = jsonDecode(res['body']!);
      int count = 0;
      if (decoded is Map) {
        decoded.forEach((k, v) {
          final name = k.toString().trim();
          if (name.isEmpty) return;
          if (v is String && _isValidPublicEmail(v)) {
            _setInstContact(name, email: v, source: 'Merkezi Liste');
            count++;
          } else if (v is Map) {
            final em = v['email']?.toString().trim() ?? '';
            final wu = v['webUrl']?.toString().trim() ?? '';
            if (em.isNotEmpty && _isValidPublicEmail(em)) {
              _setInstContact(name, email: em, webUrl: wu.isNotEmpty ? wu : null, source: 'Merkezi Liste');
              count++;
            } else if (wu.isNotEmpty) {
              _setInstContact(name, webUrl: wu);
            }
          }
        });
      } else if (decoded is List) {
        for (final item in decoded) {
          if (item is! Map) continue;
          final name = item['name']?.toString().trim() ?? '';
          final em = item['email']?.toString().trim() ?? '';
          final wu = item['webUrl']?.toString().trim() ?? '';
          if (name.isEmpty) continue;
          if (em.isNotEmpty && _isValidPublicEmail(em)) {
            _setInstContact(name, email: em, webUrl: wu.isNotEmpty ? wu : null, source: 'Merkezi Liste');
            count++;
          } else if (wu.isNotEmpty) {
            _setInstContact(name, webUrl: wu);
          }
        }
      }
      if (count > 0) {
        _directoryUrl = uri.toString();
        await _saveInstContacts();
      }
      return count;
    } catch (_) {
      return -1;
    }
  }

  void _copyEmail(String instName, String email) {
    Clipboard.setData(ClipboardData(text: email));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$instName e-postası kopyalandı: $email')),
    );
  }

  Future<void> _fetchSingleInstEmail(String instName, {String? overrideUrl}) async {
    final target = (overrideUrl ?? _webUrlFor(instName)).trim();
    final uri = _normalizeUrl(target);
    if (uri == null) {
      _openEditInstContactDialog(instName);
      return;
    }
    setState(() => _fetchingInstName = instName);
    final emails = await _scanEmailsFromSite(uri);
    if (!mounted) return;
    setState(() => _fetchingInstName = null);

    if (emails.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$instName sitesinde açık e-posta bulunamadı. Manuel girebilir veya Liste URL kullanabilirsiniz.')),
      );
      _openEditInstContactDialog(instName, prefillUrl: uri.toString());
      return;
    }
    if (emails.length == 1) {
      setState(() => _setInstContact(instName, email: emails.first, webUrl: uri.toString(), source: uri.host));
      await _saveInstContacts();
      if (!mounted) return;
      final kepNote = emails.first.endsWith('.kep.tr') ? ' (KEP hesabı gerekir)' : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$instName e-postası kaydedildi: ${emails.first}$kepNote')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$instName • Bulunan E-postalar'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: emails.length > 8 ? 8 : emails.length,
            itemBuilder: (_, i) {
              final em = emails[i];
              return ListTile(
                dense: true,
                leading: Icon(em.endsWith('.kep.tr') ? Icons.mark_email_read : Icons.email_outlined, color: kDeepForest),
                title: Text(em, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: em.endsWith('.kep.tr') ? const Text('KEP adresi (sadece KEP üzerinden)', style: TextStyle(fontSize: 11)) : null,
                onTap: () async {
                  Navigator.pop(ctx);
                  setState(() => _setInstContact(instName, email: em, webUrl: uri.toString(), source: uri.host));
                  await _saveInstContacts();
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Kaydedildi: $em')));
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat'))],
      ),
    );
  }

  void _openEditInstContactDialog(String instName, {String? prefillUrl}) {
    final urlCtrl = TextEditingController(text: prefillUrl ?? _webUrlFor(instName));
    final mailCtrl = TextEditingController(text: _emailFor(instName));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(instName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: urlCtrl,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Resmi Web Adresi',
              hintText: 'https://kurum-adresi.bel.tr',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: mailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'E-posta Adresi (opsiyonel)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          OutlinedButton.icon(
            onPressed: () {
              final u = urlCtrl.text.trim();
              Navigator.pop(ctx);
              _fetchSingleInstEmail(instName, overrideUrl: u);
            },
            icon: const Icon(Icons.travel_explore, size: 16),
            label: const Text('Çek'),
          ),
          FilledButton(
            onPressed: () async {
              final em = mailCtrl.text.trim().toLowerCase();
              final wu = urlCtrl.text.trim();
              if (em.isNotEmpty && !_isValidPublicEmail(em)) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Geçerli bir e-posta adresi girin.')));
                return;
              }
              setState(() => _setInstContact(
                instName,
                email: em,
                webUrl: wu,
                source: em.isNotEmpty ? 'Manuel Kayıt' : _sourceFor(instName),
              ));
              await _saveInstContacts();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _openDirectoryUrlDialog() {
    final ctrl = TextEditingController(text: _directoryUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Merkezi E-posta Listesi (JSON)'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('GitHub deponuzdaki kurum_mailleri.json dosyasının ham (raw) URL adresini girin:', style: TextStyle(fontSize: 12)),
          const SizedBox(height: 8),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'JSON Liste URL',
              hintText: 'https://raw.githubusercontent.com/...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () async {
              final url = ctrl.text.trim();
              Navigator.pop(ctx);
              setState(() => _fetchingAllEmails = true);
              final count = await _importDirectoryFromJsonUrl(url);
              if (!mounted) return;
              setState(() => _fetchingAllEmails = false);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(count >= 0 ? '$count kurum e-postası çekilip kaydedildi.' : 'Liste okunamadı. URL ve JSON biçimini kontrol edin.'),
              ));
            },
            child: const Text('Çek ve Kaydet'),
          ),
        ],
      ),
    );
  }

  Future<void> _fetchAllInstEmails() async {
    if (_fetchingAllEmails) return;
    setState(() => _fetchingAllEmails = true);
    int updated = 0;
    if (_directoryUrl.trim().isNotEmpty) {
      final n = await _importDirectoryFromJsonUrl(_directoryUrl);
      if (n > 0) updated += n;
    }
    for (final inst in _institutions) {
      final wu = _webUrlFor(inst.name);
      if (wu.isEmpty || _emailFor(inst.name).isNotEmpty) continue;
      final uri = _normalizeUrl(wu);
      if (uri == null) continue;
      final emails = await _scanEmailsFromSite(uri);
      if (emails.isNotEmpty) {
        _setInstContact(inst.name, email: emails.first, webUrl: uri.toString(), source: uri.host);
        updated++;
      }
    }
    await _saveInstContacts();
    if (!mounted) return;
    setState(() => _fetchingAllEmails = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(updated > 0
          ? '$updated kurum e-postası güncellendi ve cihaza kaydedildi.'
          : 'Yeni e-posta bulunamadı. Önce kurumlara web adresi veya Liste URL ekleyin.'),
    ));
  }

  void _addInstDialog() {
    final nCtrl = TextEditingController(), aCtrl = TextEditingController();
    final wCtrl = TextEditingController(), eCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yetkili Kurum Ekle'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Kurum Adı', border: OutlineInputBorder(), isDense: true)),
          const SizedBox(height: 8),
          TextField(controller: aCtrl, decoration: const InputDecoration(labelText: 'Sorumluluk Alanı', border: OutlineInputBorder(), isDense: true)),
          const SizedBox(height: 8),
          TextField(controller: wCtrl, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Resmi Web Adresi (e-posta çekmek için)', border: OutlineInputBorder(), isDense: true)),
          const SizedBox(height: 8),
          TextField(controller: eCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-posta (boşsa internetten çekilir)', border: OutlineInputBorder(), isDense: true)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () async {
              final name = nCtrl.text.trim();
              if (name.length < 2) return;
              final wu = wCtrl.text.trim();
              final em = eCtrl.text.trim().toLowerCase();
              setState(() {
                _customInsts.add(InstItem(
                  name,
                  aCtrl.text.trim().isEmpty ? 'Kamu Hizmeti' : aCtrl.text.trim(),
                  'Yeni',
                  'Takip Başladı',
                ));
                if (em.isNotEmpty || wu.isNotEmpty) {
                  _setInstContact(
                    name,
                    email: em.isNotEmpty ? em : null,
                    webUrl: wu.isNotEmpty ? wu : null,
                    source: em.isNotEmpty ? 'Manuel Kayıt' : '',
                  );
                }
              });
              await _saveInstContacts();
              if (ctx.mounted) Navigator.pop(ctx);
              if (em.isEmpty && wu.isNotEmpty) _fetchSingleInstEmail(name, overrideUrl: wu);
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
  }

  Future<void> _loadSiteSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kSiteUrlKey) ?? '';
      if (mounted && saved.isNotEmpty) setState(() => _siteUrl = saved);
    } catch (_) {}
  }

  String _siteBaseUrl() {
    final uri = _normalizeUrl(_siteUrl);
    if (uri == null) return '';
    var s = uri.toString();
    if (s.endsWith('/index.html')) s = s.substring(0, s.length - 11);
    return s.endsWith('/') ? s.substring(0, s.length - 1) : s;
  }

  String _siteIssueUrl(IssueItem item) {
    final base = _siteBaseUrl();
    return base.isEmpty ? '' : '$base/?kod=${Uri.encodeComponent(item.code)}';
  }

  Future<void> _openExternalUrl(String rawUrl) async {
    final uri = rawUrl.startsWith('mailto:') ? Uri.tryParse(rawUrl) : _normalizeUrl(rawUrl);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Geçerli bir internet adresi bulunamadı.')));
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        Clipboard.setData(ClipboardData(text: uri.toString()));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Açılamadı, kopyalandı: $uri')));
      }
    } catch (_) {
      if (!mounted) return;
      Clipboard.setData(ClipboardData(text: uri.toString()));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Açılamadı, kopyalandı: $uri')));
    }
  }

  Future<void> _syncWithWebsite({String? overrideUrl}) async {
    if (_syncingSite) return;
    if (overrideUrl != null) _siteUrl = overrideUrl.trim();
    final base = _siteBaseUrl();
    if (base.isEmpty) {
      _openSiteSettingsDialog();
      return;
    }
    setState(() => _syncingSite = true);
    int mailCount = 0;
    int issueCount = 0;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSiteUrlKey, base);

      final nMail = await _importDirectoryFromJsonUrl('$base/kurum_mailleri.json');
      if (nMail > 0) mailCount = nMail;

      final uri = _normalizeUrl('$base/bildirimler.json?t=${DateTime.now().millisecondsSinceEpoch}');
      final res = uri != null ? await _httpGetText(uri) : null;
      if (res != null) {
        final decoded = jsonDecode(res['body']!);
        final rawList = decoded is List
            ? decoded
            : (decoded is Map && decoded['issues'] is List ? decoded['issues'] as List : []);
        for (final entry in rawList) {
          if (entry is! Map) continue;
          final code = entry['code']?.toString().trim() ?? '';
          final id = entry['id']?.toString().trim() ?? code;
          final desc = entry['description']?.toString().trim() ?? '';
          if (code.isEmpty || desc.isEmpty) continue;
          final dist = entry['district']?.toString().trim() ?? 'Arnavutköy';
          final created = DateTime.tryParse(entry['createdAt']?.toString() ?? '') ?? DateTime.now();
          final stRaw = entry['status']?.toString().trim() ?? 'pending_community';
          const allowed = {'pending_admin', 'pending_community', 'open', 'in_progress', 'resolved'};
          final st = allowed.contains(stRaw) ? stRaw : 'pending_community';
          final days = entry['daysWaiting'] is num
              ? (entry['daysWaiting'] as num).toInt()
              : DateTime.now().difference(created).inDays;
          final confirms = entry['confirms'] is num ? (entry['confirms'] as num).toInt() : 0;
          final approved = entry['adminApproved'] == true;
          final ev = entry['evidence'] is Map ? entry['evidence'] as Map : null;
          final idx = _issues.indexWhere((x) => x.code == code || x.id == id);
          final prev = idx >= 0 ? _issues[idx] : null;
          final item = IssueItem(
            id: prev?.id ?? id,
            code: code,
            seal: (entry['seal']?.toString().trim().isNotEmpty == true)
                ? entry['seal'].toString().trim()
                : makeSeal('$code|$dist|${created.toIso8601String()}'),
            reporterId: entry['reporterId']?.toString() ?? prev?.reporterId ?? 'web_kayit',
            district: dist,
            category: entry['category']?.toString().trim() ?? 'Altyapı',
            institution: entry['institution']?.toString().trim() ?? '$dist Belediyesi',
            description: desc,
            alias: entry['alias']?.toString().trim() ?? 'Gizli Bildirimci',
            createdAt: created,
            daysWaiting: days < 0 ? 0 : days,
            status: st,
            adminApproved: approved,
            confirms: confirms,
            pressNotified: entry['pressNotified'] == true || days >= 7,
            imagePath: prev?.imagePath,
            imageUrl: entry['imageUrl']?.toString().trim(),
            blurZones: prev?.blurZones,
            lat: (entry['lat'] as num?)?.toDouble() ?? prev?.lat,
            lng: (entry['lng'] as num?)?.toDouble() ?? prev?.lng,
            liveCamera: ev?['liveCamera'] == true,
            gpsVerified: ev?['gpsMatched'] == true,
            gpsAccuracy: (ev?['gpsAccuracyMeters'] as num?)?.toDouble(),
            legalAccepted: entry['legalAccepted'] != false,
          );
          if (idx >= 0) {
            if (!prev!.adminApproved || approved) _issues[idx] = item;
          } else {
            _issues.add(item);
          }
          issueCount++;
        }
      }
      _lastSiteSync = fmtDate(DateTime.now());
    } catch (_) {}

    if (!mounted) return;
    setState(() => _syncingSite = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Site eşitlemesi bitti: $issueCount bildirim, $mailCount yeni kurum e-postası.')),

);
  }

  void _openSiteSettingsDialog() {
    final ctrl = TextEditingController(text: _siteUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İnternet Sitesi Bağlantısı'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(
            'GitHub Pages veya özel web sitenizin ana adresini girin. Uygulama bu adresten bildirimler.json ve kurum_mailleri.json dosyalarını çeker:',
            style: TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Site Ana URL',
              hintText: 'https://aliyuce71-ctrl.github.io/depo-adi/',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          if (_siteBaseUrl().isNotEmpty)
            OutlinedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _openExternalUrl(_siteBaseUrl());
              },
              child: const Text('Siteyi Aç'),
            ),
          FilledButton(
            onPressed: () {
              final url = ctrl.text.trim();
              Navigator.pop(ctx);
              _syncWithWebsite(overrideUrl: url);
            },
            child: const Text('Kaydet ve Eşitle'),
          ),
        ],
      ),
    );
  }

  Color _accountModeColor(AccountMode mode) {
    if (mode == AccountMode.registered) return const Color(0xFF16A34A);
    if (mode == AccountMode.unregistered) return const Color(0xFFEA580C);
    return const Color(0xFFDC2626);
  }

  String _accountModeLabel(AccountMode mode) {
    if (mode == AccountMode.registered) return '1 • Kayıtlı Kullanıcı';
    if (mode == AccountMode.unregistered) return '2 • Kayıtsız Kullanıcı';
    return '3 • Gizli Kullanıcı';
  }

  Color _accountModeTint(AccountMode mode) {
    if (mode == AccountMode.registered) return const Color(0xFFDCFCE7);
    if (mode == AccountMode.unregistered) return const Color(0xFFFFEDD5);
    return const Color(0xFFFEE2E2);
  }

  Widget _accountDot(Color c, {double size = 12, Color borderColor = Colors.white}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: c,
      shape: BoxShape.circle,
      border: Border.all(color: borderColor, width: size >= 14 ? 2 : 1.5),
      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2, offset: Offset(0, 1))],
    ),
  );

  Color _statusColor(IssueItem item) {
    if (!item.adminApproved) return const Color(0xFF6B21A8);
    if (item.status == 'open') return const Color(0xFFDC2626);
    if (item.status == 'in_progress') return const Color(0xFFEA580C);
    if (item.status == 'resolved') return const Color(0xFF16A34A);
    return const Color(0xFF475569);
  }

  String _statusLabel(IssueItem item) {
    if (!item.adminApproved) return 'Yönetici Kontrolü Bekliyor';
    if (item.status == 'open') {
      return (item.pressNotified || item.daysWaiting >= 7)
          ? 'İlgisiz • ${item.daysWaiting} Gün • Basına İletildi'
          : 'İlgisiz • ${item.daysWaiting} Gün';
    }
    if (item.status == 'in_progress') return 'İşlemde';
    if (item.status == 'resolved') return 'Çözümlendi';
    return 'Onay Bekliyor (${item.confirms}/3)';
  }

  Widget _legendDot(Color c, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.black26)),
    ),
    const SizedBox(width: 4),
    Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kDeepForest)),
  ]);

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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(4)),
                  child: const Text('YÖNETİCİ', style: TextStyle(fontSize: 10, color: Colors.black, fontWeight: FontWeight.bold)),
                ),
              ],
            ]),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(
                _district == 'Tüm İstanbul' ? 'Tüm İstanbul' : 'İstanbul / $_district',
                style: const TextStyle(fontSize: 12, color: Color(0xFFD1FAE5)),
              ),
              const Icon(Icons.arrow_drop_down, size: 18, color: Color(0xFFD1FAE5)),
            ]),
          ]),
        ),
        actions: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFF042F2E), borderRadius: BorderRadius.circular(12)),
              child: Text('$_myPoints Puan', style: const TextStyle(fontSize: 11, color: Color(0xFFA7F3D0), fontWeight: FontWeight.bold)),
            ),
          ),
          if (_admin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings, color: Colors.amber),
              tooltip: 'Yönetici Çıkış',
              onPressed: () => setState(() => _admin = false),
            ),
          IconButton(icon: const Icon(Icons.my_location), tooltip: 'GPS Yenile', onPressed: _detectGps),
        ],
      ),
      body: [_buildFeed(pendingCount), _buildMap(), _buildInstitutions(), _buildAccount(pendingCount)][_tab],
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(onPressed: _openCreate, icon: const Icon(Icons.camera_alt), label: const Text('Belgele'))
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.feed_outlined), label: 'Akış'),
          const NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Harita'),
          const NavigationDestination(icon: Icon(Icons.account_balance_outlined), label: 'Kurumlar'),
          NavigationDestination(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.person_outline),
                Positioned(
                  right: -4,
                  top: -2,
                  child: _accountDot(_accountModeColor(_accountMode), size: 10),
                ),
              ],
            ),
            label: 'Hesap',
          ),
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
        width: double.infinity,
        color: const Color(0xFFD1FAE5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(children: [
          const Expanded(
            child: Text(
              'Bağımsızlık, şeffaflık ve doğruluk temel ilkemizdir.',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kDeepForest),
            ),
          ),
          InkWell(
            onTap: _syncingSite ? null : () => _siteBaseUrl().isEmpty ? _openSiteSettingsDialog() : _syncWithWebsite(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(_syncingSite ? Icons.sync : Icons.language, size: 18, color: kDeepForest),
            ),
          ),
        ]),
      ),
      if (_admin)
        Container(
          width: double.infinity,
          color: Colors.amber.shade100,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Text(
            'Yönetici Modu: Kontrol bekleyen $pendingCount bildirim bulunuyor.',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.brown.shade900),
          ),
        ),
      SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          itemCount: filters.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final f = filters[i], sel = _filter == f;
            return ChoiceChip(
              label: Text(f, style: TextStyle(color: sel ? Colors.white : kDeepForest, fontWeight: FontWeight.w600)),
              selected: sel,
              selectedColor: kDeepForest,
              backgroundColor: Colors.white,
              checkmarkColor: Colors.white,
              onSelected: (_) => setState(() => _filter = f),
            );
          },
        ),
      ),
      Expanded(
        child: items.isEmpty
            ? const Center(child: Text('Kayıt bulunmuyor.'))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 80),
                itemCount: items.length,
                itemBuilder: (_, i) => _buildCard(items[i]),
              ),
      ),
    ]);
  }

  Widget _emptyImageBox(IssueItem item, {double height = 130}) {
    IconData icon = Icons.photo_camera_outlined;
    if (item.category == 'Aydınlatma') icon = Icons.lightbulb_outline;
    else if (item.category == 'Su / Kanalizasyon') icon = Icons.water_drop_outlined;
    else if (item.category == 'Toplu Ulaşım') icon = Icons.directions_bus_outlined;
    else if (item.category == 'Doğalgaz') icon = Icons.local_fire_department_outlined;

    return Container(
      height: height,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFFF0FDF4),
        border: Border(bottom: BorderSide(color: Color(0xFFA7F3D0))),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFD1FAE5),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Icon(icon, size: 28, color: kDeepForest),
          ),
          const SizedBox(height: 6),
          const Text('Bildirim Resmi Alanı • Fotoğraf Eklenmedi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kDeepForest)),
          const SizedBox(height: 2),
          Text('${item.category} • Konum ve zaman mührüyle kayıtlı', style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
        ],
      ),
    );
  }

  Widget _buildIssueImage(IssueItem item, {double height = 190, bool allowTap = true}) {
    final hasFile = item.imagePath != null && File(item.imagePath!).existsSync();
    final hasUrl = item.imageUrl != null && item.imageUrl!.trim().startsWith('http');
    if (!hasFile && !hasUrl) {
      return _emptyImageBox(item, height: height < 150 ? height : 130);
    }
    return LayoutBuilder(builder: (_, c) {
      final w = c.maxWidth;
      final Widget img = hasFile
          ? Image.file(
              File(item.imagePath!),
              height: height,
              width: w,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _emptyImageBox(item, height: height < 150 ? height : 130),
            )
          : Image.network(
              item.imageUrl!.trim(),
              height: height,
              width: w,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _emptyImageBox(item, height: height < 150 ? height : 130),
            );
      final child = Stack(children: [
        img,
        if (!_admin)
          ...item.blurZones.map((pt) => Positioned(
            left: (pt.dx * w - 36.0).clamp(0.0, (w - 72.0).clamp(0.0, w)),
            top: (pt.dy * height - 22.0).clamp(0.0, (height - 44.0).clamp(0.0, height)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(width: 72, height: 44, color: Colors.black12),
              ),
            ),
          )),
        Positioned(
          bottom: 8,
          left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
            child: Text(
              _admin ? 'Yönetici Görünümü (Orijinal)' : (allowTap ? 'KVKK Korumalı Görsel • Büyütmek için dokun' : 'KVKK Korumalı Görsel'),
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ]);
      return allowTap ? GestureDetector(onTap: () => _openImagePreview(item), child: child) : child;
    });
  }

  void _openImagePreview(IssueItem item) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Text('Bildirim Resmi • ${item.code}', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
            ),
            IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(ctx)),
          ]),
          InteractiveViewer(maxScale: 4, child: _buildIssueImage(item, height: 320, allowTap: false)),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Widget _buildCard(IssueItem item) {
    Color badge = const Color(0xFF334155);
    String label = 'Onay Bekliyor (${item.confirms}/3)';
    if (!item.adminApproved) {
      badge = Colors.deepPurple.shade800;
      label = 'YÖNETİCİ KONTROLÜ BEKLİYOR';
    } else if (item.status == 'open') {
      badge = const Color(0xFF991B1B);
      label = (item.pressNotified || item.daysWaiting >= 7)
          ? 'İLGİSİZ • ${item.daysWaiting} Gün • Basına İletildi'
          : 'Kuruma İletildi • ${item.daysWaiting} Gün';
    } else if (item.status == 'in_progress') {
      badge = const Color(0xFFB45309);
      label = 'İşlemde • Kurum İncelemesinde';
    } else if (item.status == 'resolved') {
      badge = kDeepForest;
      label = 'Çözümlendi';
    }

    final text = _admin ? item.description : sanitizeText(item.description);
    final done = _confirmed.contains(item.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0x40064E3B)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: double.infinity,
          color: badge,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
            Text(item.code, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ]),
        ),
        _buildIssueImage(item),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                child: Chip(
                  backgroundColor: const Color(0xFFD1FAE5),
                  label: Text(item.institution, style: const TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.bold)),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 6),
              Text(item.category, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
              IconButton(icon: const Icon(Icons.more_vert, size: 20), onPressed: () => _openAudit(item)),
            ]),
            Text(text, style: const TextStyle(fontSize: 14)),
            if (item.liveCamera && item.gpsVerified)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Chip(
                  backgroundColor: Color(0xFFDCFCE7),
                  visualDensity: VisualDensity.compact,
                  avatar: Icon(Icons.gps_fixed, size: 14, color: kDeepForest),
                  label: Text('Anlık Kamera + GPS Eşleşti', style: TextStyle(fontSize: 10, color: kDeepForest, fontWeight: FontWeight.bold)),
                ),
              ),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _openAudit(item),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(children: [
                  const Icon(Icons.verified_user, size: 14, color: kDeepForest),
                  const SizedBox(width: 4),
                  Expanded(child: Text('${item.seal} • ${fmtDate(item.createdAt)}', style: const TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.w600))),
                  const Text('Denetim', style: TextStyle(fontSize: 11, color: kDeepForest, decoration: TextDecoration.underline)),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            if (_admin && !item.adminApproved)
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _issues.removeWhere((x) => x.id == item.id)),
                    child: const Text('Reddet', style: TextStyle(color: Colors.red)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _approveByAdmin(item),
                    child: const Text('İzin Ver ve Yayınla'),
                  ),
                ),
              ])
            else
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(child: Text('${item.alias} • ${item.district}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700), overflow: TextOverflow.ellipsis)),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD1FAE5), foregroundColor: kDeepForest),
                  onPressed: () => _confirmIssue(item),
                  icon: Icon(done ? Icons.verified : Icons.verified_outlined, size: 16),
                  label: Text(done ? 'Onaylandı (${item.confirms})' : 'Onayla (${item.confirms})'),
                ),
              ]),
          ]),
        ),
      ]),
    );
  }
 Widget _buildMap() {
    final filters = ['Tümü', if (_admin) 'Yönetici Onayı', 'İlgisiz (7+ Gün)', 'İşlemde', 'Onay Bekleyen', 'Çözümlenen'];
    if (!filters.contains(_filter)) _filter = 'Tümü';
    final mapItems = _visibleIssues.where((e) => e.lat != null && e.lng != null).toList();
    final center = mapItems.isNotEmpty ? LatLng(mapItems.first.lat!, mapItems.first.lng!) : _gps;
    final zoom = _district == 'Tüm İstanbul' ? 10.0 : 13.5;

    return Column(children: [
      Container(
        width: double.infinity,
        color: const Color(0xFFD1FAE5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Wrap(spacing: 12, runSpacing: 4, alignment: WrapAlignment.center, children: [
          _legendDot(const Color(0xFFDC2626), 'İlgisiz'),
          _legendDot(const Color(0xFFEA580C), 'İşlemde'),
          _legendDot(const Color(0xFF16A34A), 'Çözümlendi'),
          _legendDot(const Color(0xFF475569), 'Onay Bekleyen'),
          if (_admin) _legendDot(const Color(0xFF6B21A8), 'Yönetici Kontrolü'),
        ]),
      ),
      SizedBox(
        height: 46,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          itemCount: filters.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final f = filters[i], sel = _filter == f;
            return ChoiceChip(
              label: Text(f, style: TextStyle(color: sel ? Colors.white : kDeepForest, fontWeight: FontWeight.w600, fontSize: 12)),
              selected: sel,
              selectedColor: kDeepForest,
              backgroundColor: Colors.white,
              checkmarkColor: Colors.white,
              onSelected: (_) => setState(() => _filter = f),
            );
          },
        ),
      ),
      Expanded(
        child: Stack(children: [
          FlutterMap(
            key: ValueKey('map_${_district}_$_filter'),
            options: MapOptions(initialCenter: center, initialZoom: zoom),
            children: [
              TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'org.halkinsesi.halkin_sesi'),
              MarkerLayer(
                markers: mapItems.map((item) => Marker(
                  point: LatLng(item.lat!, item.lng!),
                  width: 40,
                  height: 40,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _openUnitSheet(item),
                    child: Center(
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: _statusColor(item),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 5, offset: Offset(0, 2))],
                        ),
                      ),
                    ),
                  ),
                )).toList(),
              ),
            ],
          ),
          if (mapItems.isEmpty)
            const Center(child: Card(child: Padding(padding: EdgeInsets.all(12), child: Text('Bu ilçe veya filtrede konumlu bildirim yok.')))),
          Positioned(
            bottom: 12,
            left: 12,
            right: 12,
            child: Card(
              color: const Color(0xE6FFFFFF),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  '${mapItems.length} bildirim gösteriliyor • İlgili birimi görmek için noktaya dokunun.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kDeepForest),
                ),
              ),
            ),
          ),
        ]),
      ),
    ]);
  }

  void _openUnitSheet(IssueItem item) {
    final c = _statusColor(item);
    InstItem? inst;
    for (final x in _institutions) {
      if (x.name == item.institution) { inst = x; break; }
    }
    final instEmail = _emailFor(item.institution);
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Container(width: 14, height: 14, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Expanded(child: Text(_statusLabel(item), style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 13))),
            Text(item.code, style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
          ]),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFD1FAE5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kDeepForest, width: 1),
            ),
            child: Row(children: [
              const CircleAvatar(backgroundColor: kDeepForest, child: Icon(Icons.account_balance, color: Colors.white, size: 20)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('İLGİLİ YETKİLİ BİRİM', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: kDeepForest)),
                Text(item.institution, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kDeepForest)),
                Text(
                  inst != null ? '${inst.area} • Çözüm: ${inst.rate} • Ort: ${inst.avg}' : '${item.category} • ${item.district}',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade800),
                ),
                if (instEmail.isNotEmpty)
                  InkWell(
                    onTap: () => _openExternalUrl('mailto:$instEmail'),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.email_outlined, size: 12, color: kDeepForest),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(instEmail, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kDeepForest), overflow: TextOverflow.ellipsis),
                        ),
                      ]),
                    ),
                  ),
              ])),
            ]),
          ),
          const SizedBox(height: 10),
          Text(_admin ? item.description : sanitizeText(item.description), style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 6),
          Text('${item.district} • ${fmtDate(item.createdAt)} • ${item.seal}', style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () { Navigator.pop(ctx); _openAudit(item); }, icon: const Icon(Icons.verified_user, size: 16), label: const Text('Denetim'))),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _focusInst = item.institution;
                    _tab = 2;
                  });
                },
                icon: const Icon(Icons.account_balance, size: 16),
                label: const Text('Birimi Aç'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _buildInstitutions() {
    final list = List<InstItem>.from(_institutions);
    if (_focusInst != null && !list.any((x) => x.name == _focusInst)) {
      list.insert(0, InstItem(_focusInst!, 'Haritadan Seçilen Birim', '-', 'Takip Ediliyor'));
    }
    if (_focusInst != null) {
      list.sort((a, b) => (a.name == _focusInst ? 0 : 1).compareTo(b.name == _focusInst ? 0 : 1));
    }
    final savedCount = list.where((x) => _emailFor(x.name).isNotEmpty).length;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Kurumlar (${list.length}) • $savedCount E-posta', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kDeepForest)),
            FilledButton.icon(onPressed: _addInstDialog, icon: const Icon(Icons.add_business, size: 17), label: const Text('Yetkili Kurum Ekle')),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        child: Wrap(spacing: 8, runSpacing: 6, children: [
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD1FAE5), foregroundColor: kDeepForest),
            onPressed: _fetchingAllEmails ? null : _fetchAllInstEmails,
            icon: _fetchingAllEmails
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: kDeepForest))
                : const Icon(Icons.cloud_download_outlined, size: 16),
            label: Text(_fetchingAllEmails ? 'Çekiliyor...' : 'Toplu E-posta Çek'),
          ),
          OutlinedButton.icon(onPressed: _openDirectoryUrlDialog, icon: const Icon(Icons.link, size: 16), label: const Text('Liste URL (JSON)')),
        ]),
      ),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final inst = list[i];
            final focused = _focusInst != null && inst.name == _focusInst;
            final email = _emailFor(inst.name);
            final source = _sourceFor(inst.name);
            final updated = _updatedFor(inst.name);
            final webUrl = _webUrlFor(inst.name);
            final isBusy = _fetchingInstName == inst.name;

            return Card(
              color: focused ? const Color(0xFFD1FAE5) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: focused ? const BorderSide(color: kDeepForest, width: 2) : BorderSide.none,
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const CircleAvatar(backgroundColor: Color(0xFFD1FAE5), child: Icon(Icons.account_balance, color: kDeepForest)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(inst.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('${inst.area} • Ort: ${inst.avg}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                    ])),
                    Chip(backgroundColor: const Color(0xFFE6F9F0), label: Text(inst.rate, style: const TextStyle(fontWeight: FontWeight.bold, color: kDeepForest))),
                  ]),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: email.isNotEmpty ? () => _openExternalUrl('mailto:$email') : null,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: email.isNotEmpty
                          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                const Icon(Icons.verified_outlined, size: 14, color: kDeepForest),
                                const SizedBox(width: 5),
                                Expanded(child: Text(email, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kDeepForest))),
                              ]),
                              if (source.isNotEmpty || updated.isNotEmpty)
                                Text(
                                  'Kayıtlı • ${source.isNotEmpty ? source : 'İnternet'}${updated.isNotEmpty ? ' • $updated' : ''}${email.endsWith('.kep.tr') ? ' • KEP' : ''}',
                                  style: TextStyle(fontSize: 10, color: Colors.grey.shade700),
                                ),
                            ])
                          : Text('E-posta kayıtlı değil • İnternetten çekin veya düzenleyin.', style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    TextButton.icon(
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: kDeepForest),
                      onPressed: isBusy ? null : () => _fetchSingleInstEmail(inst.name),
                      icon: isBusy
                          ? const SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 2, color: kDeepForest))
                          : const Icon(Icons.travel_explore, size: 15),
                      label: Text(isBusy ? 'Taranıyor...' : 'İnternetten Çek', style: const TextStyle(fontSize: 12)),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: kDeepForest),
                      onPressed: () => _openEditInstContactDialog(inst.name),
                      icon: const Icon(Icons.edit_outlined, size: 15),
                      label: const Text('Düzenle', style: TextStyle(fontSize: 12)),
                    ),
                    if (email.isNotEmpty)
                      TextButton.icon(
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: kDeepForest),
                        onPressed: () => _copyEmail(inst.name, email),
                        icon: const Icon(Icons.copy, size: 15),
                        label: const Text('Kopyala', style: TextStyle(fontSize: 12)),
                      ),
                    if (webUrl.isNotEmpty)
                      TextButton.icon(
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: kDeepForest),
                        onPressed: () => _openExternalUrl(webUrl),
                        icon: const Icon(Icons.open_in_new, size: 15),
                        label: const Text('Web Sitesi', style: TextStyle(fontSize: 12)),
                      ),
                  ]),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  } 
Widget _buildAccount(int pendingCount) {
    final activeColor = _accountModeColor(_accountMode);
    final leaders = [
      {'name': 'Gizli Bildirimci #7712', 'pts': 145, 'mode': AccountMode.hidden},
      {'name': 'Kayıtlı Üye #2094', 'pts': 110, 'mode': AccountMode.registered},
      {'name': _currentAlias, 'pts': _myPoints, 'mode': _accountMode},
      {'name': 'Kayıtsız Misafir #9104', 'pts': 65, 'mode': AccountMode.unregistered},
    ]..sort((a, b) => (b['pts'] as int).compareTo(a['pts'] as int));

    return ListView(padding: const EdgeInsets.all(12), children: [
      Card(
        color: kDeepForest,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _accountDot(activeColor, size: 14),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _currentAlias,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_admin)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(4)),
                    child: const Text('YÖNETİCİ', style: TextStyle(fontSize: 9, color: Colors.black, fontWeight: FontWeight.bold)),
                  ),
              ]),
              const SizedBox(height: 4),
              Text('${_accountModeLabel(_accountMode)} • ${rankTitle(_myPoints)}', style: const TextStyle(color: Color(0xFFA7F3D0), fontSize: 12)),
              if (_accountMode == AccountMode.registered && _regEmail.trim().isNotEmpty)
                Text(_regEmail.trim(), style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ])),
            const SizedBox(width: 8),
            Chip(
              backgroundColor: const Color(0xFFD1FAE5),
              label: Text('$_myPoints Puan', style: const TextStyle(fontWeight: FontWeight.bold, color: kDeepForest)),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Kullanıcı / Rol Seçimi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kDeepForest)),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: _admin ? Colors.amber.shade900 : kDeepForest,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: () {
            if (_admin) {
              setState(() { _admin = false; _showAdminPin = false; _adminPinCtrl.clear(); });
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Yönetici modundan çıkıldı.')));
            } else {
              setState(() => _showAdminPin = !_showAdminPin);
            }
          },
          icon: Icon(_admin ? Icons.lock_open : Icons.lock_outline, size: 15),
          label: Text(_admin ? 'Yönetici Çıkış' : 'Yönetici', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ]),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: _accountModeTint(_accountMode),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: activeColor, width: 1.8),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            value: _accountMode.name,
            items: [
              DropdownMenuItem(
                value: 'registered',
                child: Row(children: [
                  _accountDot(_accountModeColor(AccountMode.registered), size: 12),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('1. Kayıtlı Kullanıcı', style: TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
                ]),
              ),
              DropdownMenuItem(
                value: 'unregistered',
                child: Row(children: [
                  _accountDot(_accountModeColor(AccountMode.unregistered), size: 12),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('2. Kayıtsız Kullanıcı', style: TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
                ]),
              ),
              DropdownMenuItem(
                value: 'hidden',
                child: Row(children: [
                  _accountDot(_accountModeColor(AccountMode.hidden), size: 12),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('3. Gizli Kullanıcı', style: TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
                ]),
              ),
              DropdownMenuItem(
                value: 'admin',
                child: Row(children: [
                  Icon(_admin ? Icons.admin_panel_settings : Icons.lock_outline, size: 16, color: kDeepForest),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _admin ? 'Yönetici Modu (Açık • $pendingCount Bekleyen)' : 'Yönetici Girişi (Şifreli)',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: kDeepForest),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
              ),
            ],
            onChanged: (v) {
              if (v == null) return;
              if (v == 'admin') {
                setState(() => _showAdminPin = !_admin);
                return;
              }
              setState(() {
                _showAdminPin = false;
                if (v == 'registered') _accountMode = AccountMode.registered;
                if (v == 'unregistered') _accountMode = AccountMode.unregistered;
                if (v == 'hidden') _accountMode = AccountMode.hidden;
              });
            },
          ),
        ),
      ),
      if (_showAdminPin && !_admin)
        Card(
          color: const Color(0xFFFFFBEB),
          margin: const EdgeInsets.only(top: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: Colors.amber.shade700),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _adminPinCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  onSubmitted: (_) => _submitAdminPin(),
                  decoration: const InputDecoration(labelText: 'Yönetici Şifresi', border: OutlineInputBorder(), isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _submitAdminPin, child: const Text('Giriş')),
            ]),
          ),
        ),
      if (_admin)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Yönetici modu aktif • Kontrol bekleyen $pendingCount bildirim var.',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.amber.shade900),
          ),
        ),
      if (_accountMode == AccountMode.registered)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(children: [
            TextField(
              controller: _regNameCtrl,
              onChanged: (v) => setState(() => _regName = v),
              decoration: const InputDecoration(labelText: 'Ad Soyad (Kamu ekranında KVKK korumalı)', border: OutlineInputBorder(), isDense: true),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _regEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              onChanged: (v) => setState(() => _regEmail = v),
              decoration: const InputDecoration(labelText: 'E-posta Adresi', border: OutlineInputBorder(), isDense: true),
            ),
          ]),
        ),
      const SizedBox(height: 12),
      const Text('En Aktif Vatandaş Denetçileri', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kDeepForest)),
      ...leaders.map((u) => ListTile(
        dense: true,
        leading: Row(mainAxisSize: MainAxisSize.min, children: [
          _accountDot(_accountModeColor(u['mode'] as AccountMode), size: 12),
          const SizedBox(width: 6),
          const Icon(Icons.emoji_events, color: kDeepForest, size: 20),
        ]),
        title: Text(u['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(rankTitle(u['pts'] as int), style: const TextStyle(fontSize: 11)),
        trailing: Text('${u['pts']} Puan', style: const TextStyle(fontWeight: FontWeight.bold, color: kDeepForest)),
      )),
      const Divider(),
      Card(
        color: const Color(0xFFF0FDF4),
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFF86EFAC))),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.language, color: kDeepForest, size: 18),
              SizedBox(width: 6),
              Text('İnternet Sitesi Entegrasyonu', style: TextStyle(fontWeight: FontWeight.bold, color: kDeepForest)),
            ]),
            const SizedBox(height: 4),
            Text(
              _siteBaseUrl().isNotEmpty
                  ? '${_siteBaseUrl()}${_lastSiteSync.isNotEmpty ? '\nSon eşitleme: $_lastSiteSync' : ''}'
                  : 'Henüz web sitesi bağlanmadı.',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade800),
            ),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD1FAE5), foregroundColor: kDeepForest, visualDensity: VisualDensity.compact),
                onPressed: _syncingSite ? null : _syncWithWebsite,
                icon: Icon(_syncingSite ? Icons.sync : Icons.cloud_sync_outlined, size: 15),
                label: Text(_syncingSite ? 'Eşitleniyor...' : 'Siteden Güncelle', style: const TextStyle(fontSize: 12)),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: _openSiteSettingsDialog,
                icon: const Icon(Icons.settings, size: 15),
                label: const Text('Site Ayarı', style: TextStyle(fontSize: 12)),
              ),
              if (_siteBaseUrl().isNotEmpty) ...[
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: () => _openExternalUrl(_siteBaseUrl()),
                  icon: const Icon(Icons.open_in_new, size: 15),
                  label: const Text('Siteyi Aç', style: TextStyle(fontSize: 12)),
                ),
                TextButton(
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: kDeepForest),
                  onPressed: () => _openExternalUrl('${_siteBaseUrl()}/#hesap-sil'),
                  child: const Text('Gizlilik / Hesap Sil', style: TextStyle(fontSize: 11)),
                ),
              ],
            ]),
          ]),
        ),
      ),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(10)),
        child: const Text(
          'Resmi Kurum Bilgilendirmesi: Halkın Sesi resmi bir devlet kurumu uygulaması değildir ve herhangi bir kamu kurumunu temsil etmez. Bağımsız vatandaş denetim platformudur.',
          style: TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.w600),
        ),
      ),
      const SizedBox(height: 6),
      ListTile(
        leading: const Icon(Icons.delete_forever, color: Colors.red),
        title: const Text('Hesabımı Kalıcı Olarak Sil', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
        subtitle: const Text('KVKK kapsamında kayıtlı profil verilerinizi silin', style: TextStyle(fontSize: 11)),
        onTap: () {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Hesabı Sil'),
              content: const Text('Kayıtlı profil bilgileriniz kalıcı olarak silinecektir. Onaylıyor musunuz?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _regName = '';
                      _regEmail = '';
                      _regNameCtrl.clear();
                      _regEmailCtrl.clear();
                      _accountMode = AccountMode.hidden;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Hesap verileriniz temizlendi.')),
                    );
                  },
                  child: const Text('Sil'),
                ),
              ],
            ),
          );
        },
      ),
    ]);
  }
}



      
