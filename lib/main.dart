// === PARÇA 1/4 BAŞLANGIÇ ===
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
import 'package:local_auth/local_auth.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF042F2E),
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const MaviGozApp());
}

const Color kDeepForest = Color(0xFF064E3B);
const Color kEmeraldDark = Color(0xFF065F46);
const Color kMintBg = Color(0xFFECFDF5);
const Color kRequestTeal = Color(0xFF0369A1);
const Color kCampaignBlue = Color(0xFF0284C7);

enum AccountMode { registered, guest }

const List<String> kDistricts = [
  'Tüm İstanbul', 'Adalar', 'Arnavutköy', 'Ataşehir', 'Avcılar', 'Bağcılar',
  'Bahçelievler', 'Bakırköy', 'Başakşehir', 'Bayrampaşa', 'Beşiktaş', 'Beykoz',
  'Beylikdüzü', 'Beyoğlu', 'Büyükçekmece', 'Çatalca', 'Çekmeköy', 'Esenler',
  'Esenyurt', 'Eyüpsultan', 'Fatih', 'Gaziosmanpaşa', 'Güngören', 'Kadıköy',
  'Kağıthane', 'Kartal', 'Küçükçekmece', 'Maltepe', 'Pendik', 'Sancaktepe',
  'Sarıyer', 'Silivri', 'Sultanbeyli', 'Sultangazi', 'Şile', 'Şişli', 'Tuzla',
  'Ümraniye', 'Üsküdar', 'Zeytinburnu',
];

const Map<String, List<double>> kDistrictCenters = {
  'Adalar': [40.8758, 29.1246], 'Arnavutköy': [41.1856, 28.7412],
  'Ataşehir': [40.9923, 29.1244], 'Avcılar': [40.9799, 28.7213],
  'Bağcılar': [41.0390, 28.8567], 'Bahçelievler': [41.0018, 28.8601],
  'Bakırköy': [40.9819, 28.8772], 'Başakşehir': [41.0932, 28.8020],
  'Bayrampaşa': [41.0468, 28.9029], 'Beşiktaş': [41.0430, 29.0094],
  'Beykoz': [41.1328, 29.0921], 'Beylikdüzü': [41.0010, 28.6419],
  'Beyoğlu': [41.0369, 28.9775], 'Büyükçekmece': [41.0201, 28.5854],
  'Çatalca': [41.1436, 28.4611], 'Çekmeköy': [41.0342, 29.1763],
  'Esenler': [41.0435, 28.8757], 'Esenyurt': [41.0343, 28.6801],
  'Eyüpsultan': [41.0478, 28.9336], 'Fatih': [41.0186, 28.9497],
  'Gaziosmanpaşa': [41.0579, 28.9154], 'Güngören': [41.0187, 28.8732],
  'Kadıköy': [40.9909, 29.0293], 'Kağıthane': [41.0812, 28.9722],
  'Kartal': [40.8886, 29.1856], 'Küçükçekmece': [41.0005, 28.7798],
  'Maltepe': [40.9357, 29.1551], 'Pendik': [40.8794, 29.2333],
  'Sancaktepe': [41.0029, 29.2314], 'Sarıyer': [41.1669, 29.0571],
  'Silivri': [41.0736, 28.2464], 'Sultanbeyli': [40.9607, 29.2611],
  'Sultangazi': [41.1066, 28.8673], 'Şile': [41.1753, 29.6133],
  'Şişli': [41.0602, 28.9877], 'Tuzla': [40.8169, 29.3007],
  'Ümraniye': [41.0165, 29.1248], 'Üsküdar': [41.0255, 29.0153],
  'Zeytinburnu': [40.9944, 28.9044],
};

const Set<String> kAnatolian = {
  'Adalar', 'Ataşehir', 'Beykoz', 'Çekmeköy', 'Kadıköy', 'Kartal', 'Maltepe',
  'Pendik', 'Sancaktepe', 'Sultanbeyli', 'Şile', 'Tuzla', 'Ümraniye', 'Üsküdar',
};

String electricFor(String d) =>
    d == 'Tüm İstanbul' ? 'BEDAŞ / AYEDAŞ' : (kAnatolian.contains(d) ? 'AYEDAŞ' : 'BEDAŞ');

String nearestDistrict(double lat, double lng) {
  var best = 'Arnavutköy';
  var minD = double.infinity;
  kDistrictCenters.forEach((name, coords) {
    final d = Geolocator.distanceBetween(lat, lng, coords[0], coords[1]);
    if (d < minD) { minD = d; best = name; }
  });
  return best;
}

String makeSeal(String raw) {
  var h = 0x811c9dc5;
  for (final b in utf8.encode('MG_TRUST::$raw')) {
    h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF;
  }
  return 'MG-SEAL-${h.toRadixString(16).toUpperCase().padLeft(8, '0')}';
}

String makeCode(DateTime now) => 'MG-34-${10000 + (now.millisecondsSinceEpoch % 90000)}';

String fmtDate(DateTime dt) =>
    '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} '
    '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

String fmtDay(DateTime dt) =>
    '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';

DateTime? parseExpiry(String? raw) {
  if (raw == null) return null;
  final t = raw.trim();
  if (t.isEmpty) return null;
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(t)) {
    final p = t.split('-');
    final y = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d, 23, 59, 59);
  }
  return DateTime.tryParse(t);
}

String rankTitle(int pts) =>
    pts >= 100 ? 'Altın Kent Denetçisi' : (pts >= 50 ? 'Gümüş Gözlemci' : 'Bronz Vatandaş');

const Set<String> kSafeWords = {
  'İstanbul', 'Belediyesi', 'Büyükşehir', 'Müdürlüğü', 'Mahallesi', 'Caddesi',
  'Sokağı', 'Bulvarı', 'Meydanı', 'Parkı', 'Okulu', 'Hastanesi', 'Türk',
  'Telekom', 'Zabıta', 'Bölge', 'Çevre', 'Şehircilik', 'İl',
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

bool isValidEmail(String email) {
  final e = email.trim().toLowerCase();
  if (e.length > 80 || e.startsWith('.') || e.contains('..')) return false;
  if (!RegExp(r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,12}$').hasMatch(e)) return false;
  const badExts = ['.png', '.jpg', '.jpeg', '.gif', '.webp', '.svg', '.css', '.js', '.ico', '.pdf', '.woff'];
  const badParts = ['example.', 'sentry.', 'wixpress.', 'yourdomain', 'domain.com', 'email.com', 'schema.org', 'w3.org', 'noreply@', 'no-reply@', 'donotreply@'];
  return !badExts.any(e.endsWith) && !badParts.any(e.contains);
}

class AiImageCheckResult {
  final bool blocked, suspicious, hasCameraExif;
  final String statusLabel;
  final List<String> findings;
  const AiImageCheckResult({
    required this.blocked, required this.suspicious, required this.hasCameraExif,
    required this.statusLabel, required this.findings,
  });
}

Future<AiImageCheckResult> inspectImageAuthenticity(String path) async {
  final file = File(path);
  if (!await file.exists()) {
    return const AiImageCheckResult(
      blocked: true, suspicious: true, hasCameraExif: false,
      statusLabel: 'Dosya okunamadı', findings: ['Görsel dosyasına ulaşılamadı.'],
    );
  }
  final bytes = await file.readAsBytes();
  final findings = <String>[];
  final isJpeg = bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
  final isPng = bytes.length >= 8 && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;
  final headEnd = bytes.length > 524288 ? 524288 : bytes.length;
  final headText = latin1.decode(bytes.sublist(0, headEnd), allowInvalid: true).toLowerCase();
  final tailFrom = bytes.length - 131072;
  final tailText = bytes.length > headEnd
      ? latin1.decode(bytes.sublist(tailFrom > headEnd ? tailFrom : headEnd), allowInvalid: true).toLowerCase()
      : '';
  final metaScan = '$headText\n$tailText';
  final hasExif = isJpeg && headText.contains('exif\x00\x00');
  final hasDigitalCapture = metaScan.contains('digitalsourcetype/digitalcapture');

  const strongAi = [
    'trainedalgorithmicmedia', 'compositewithtrainedalgorithmicmedia',
    'made with google ai', 'adobe firefly', 'stable diffusion',
    'stablediffusion', 'automatic1111', 'comfyui', 'midjourney',
    'dall-e', 'dall·e', 'novelai', 'ideogram', 'leonardo.ai',
    'generative fill', 'generative expand', 'ai-generated',
    'ai generated', 'synthetically generated', 'bing image creator',
  ];
  const reviewAi = [
    'c2pa.manifest', 'c2pa.assertions', 'c2pa.actions', 'c2pa.claim',
    'digitalsourcetype', 'flux.1', 'chatgpt', 'openai', 'imagen',
  ];
  for (final m in strongAi) {
    if (metaScan.contains(m)) findings.add('Yapay zeka izi: $m');
  }
  if (findings.isEmpty && !hasDigitalCapture) {
    for (final m in reviewAi) {
      if (metaScan.contains(m)) findings.add('İçerik kimlik / düzenleme izi: $m');
    }
  }
  final blocked = findings.any((f) => f.startsWith('Yapay zeka izi:'));
  final flagged = findings.isNotEmpty;
  if (isPng) findings.add('PNG biçimi (ekran görüntüsü veya üretilmiş görsel olabilir).');
  if (isJpeg && !hasExif) findings.add('Kamera EXIF üst verisi eksik.');
  final suspicious = blocked || flagged || isPng || !hasExif;
  final label = blocked
      ? 'Reddedildi • Yapay Zeka İzi'
      : (suspicious ? 'Şüpheli • Yönetici Kontrolü Gerekli' : 'Ön Kontrol Geçti • Kamera EXIF Mevcut');
  return AiImageCheckResult(blocked: blocked, suspicious: suspicious, hasCameraExif: hasExif, statusLabel: label, findings: findings);
}

class MaviGozApp extends StatelessWidget {
  const MaviGozApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'maviGÖZ halkın sesi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kDeepForest, primary: kDeepForest, onPrimary: Colors.white, secondary: kEmeraldDark),
        scaffoldBackgroundColor: kMintBg,
        appBarTheme: const AppBarTheme(backgroundColor: kDeepForest, foregroundColor: Colors.white, iconTheme: IconThemeData(color: Colors.white), elevation: 3),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: kDeepForest, foregroundColor: Colors.white)),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFFD1FAE5),
          indicatorColor: kDeepForest,
          iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? Colors.white : kDeepForest)),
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
  final String id, code, seal, reporterId, district, category, institution, description, alias, kind;
  final DateTime createdAt;
  final int daysWaiting;
  String status;
  bool adminApproved, pressNotified;
  int confirms;
  final String? imagePath, imageUrl, avatarPath, privateContact;
  final List<Offset> blurZones;
  final double? lat, lng, gpsAccuracy;
  final bool liveCamera, gpsVerified, legalAccepted, imageSuspicious;
  final String imageCheckStatus;
  final List<String> imageFindings;

  IssueItem({
    required this.id, required this.code, required this.seal, required this.reporterId,
    required this.district, required this.category, required this.institution, required this.description,
    required this.alias, required this.createdAt, required this.daysWaiting, required this.status,
    required this.adminApproved, required this.confirms, this.kind = 'issue',
    this.pressNotified = false, this.imagePath, this.imageUrl, this.avatarPath, this.privateContact,
    List<Offset>? blurZones, this.lat, this.lng, this.liveCamera = false, this.gpsVerified = false,
    this.legalAccepted = true, this.gpsAccuracy, this.imageCheckStatus = 'Görsel Eklenmedi',
    this.imageSuspicious = false, List<String>? imageFindings,
  })  : blurZones = blurZones ?? [],
        imageFindings = imageFindings ?? [];
}

class CampaignItem {
  final String id, businessName, title, description, district, expiresAt;
  final double lat, lng;
  final String? address, url;
  bool adminApproved;

  CampaignItem({
    required this.id, required this.businessName, required this.title, required this.description,
    required this.district, required this.expiresAt, required this.lat, required this.lng,
    this.address, this.url, this.adminApproved = true,
  });

  DateTime? get expiryDate => parseExpiry(expiresAt);
  bool get isExpired {
    final exp = expiryDate;
    return exp == null || exp.isBefore(DateTime.now());
  }
  bool get isLive => adminApproved && !isExpired;

  Map<String, dynamic> toJson() => {
    'id': id, 'businessName': businessName, 'title': title, 'description': description,
    'district': district, 'expiresAt': expiresAt, 'lat': lat, 'lng': lng,
    'address': address, 'url': url, 'adminApproved': adminApproved,
  };

  factory CampaignItem.fromMap(Map m) => CampaignItem(
    id: m['id']?.toString() ?? 'cmp_${DateTime.now().millisecondsSinceEpoch}',
    businessName: m['businessName']?.toString().trim() ?? '',
    title: m['title']?.toString().trim() ?? '',
    description: m['description']?.toString().trim() ?? '',
    district: m['district']?.toString().trim() ?? 'Arnavutköy',
    expiresAt: m['expiresAt']?.toString().trim() ?? '',
    lat: (m['lat'] as num?)?.toDouble() ?? 41.1856,
    lng: (m['lng'] as num?)?.toDouble() ?? 28.7412,
    address: m['address']?.toString().trim(),
    url: m['url']?.toString().trim(),
    adminApproved: m['adminApproved'] != false,
  );
}
// === PARÇA 1/4 SONU ===
// === PARÇA 2/4 BAŞLANGIÇ ===
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final String _userId = 'vatandas_01';
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _admin = false, _gpsResolved = false, _authBusy = false;
  final _regNameCtrl = TextEditingController();
  final _regPhoneCtrl = TextEditingController();
  final _regNickCtrl = TextEditingController();
  final _regEmailCtrl = TextEditingController();

  int _tab = 0, _myPoints = 30;
  String _district = 'Arnavutköy', _gpsDistrict = 'Arnavutköy', _filter = 'Tümü';
  String _regName = '', _regPhone = '', _regNick = '', _regEmail = '';
  String? _regAvatarPath, _focusInst, _fetchingInstName;
  LatLng _gps = const LatLng(41.1856, 28.7412);
  AccountMode _accountMode = AccountMode.guest;

  final Set<String> _hidden = {}, _blocked = {}, _confirmed = {};
  final List<InstItem> _customInsts = [];
  final List<CampaignItem> _campaigns = [
    CampaignItem(
      id: 'cmp_1', businessName: 'Hadımköy Fırın & Kafe',
      title: 'Sabah Kahvesi %20 İndirim',
      description: 'Hafta içi 07:30–11:00 arası filtre kahve ve poğaça menülerinde %20 indirim.',
      district: 'Arnavutköy', expiresAt: '2027-01-31',
      lat: 41.1872, lng: 28.7448, address: 'Merkez Mah. Atatürk Cad. No:18',
    ),
    CampaignItem(
      id: 'cmp_2', businessName: 'Yeşilpark Kırtasiye',
      title: 'Okul Defterlerinde 3 Al 2 Öde',
      description: 'Seçili defter ve boya kalemlerinde yerel esnaf fırsatı.',
      district: 'Arnavutköy', expiresAt: '2027-02-28',
      lat: 41.1838, lng: 28.7365, address: 'İstiklal Cad. No:42',
    ),
    CampaignItem(
      id: 'cmp_3', businessName: 'Moda Kahvecisi',
      title: '2. İçecek %50 İndirim',
      description: 'Hafta sonu yerel esnaf kampanyası.',
      district: 'Kadıköy', expiresAt: '2027-01-25',
      lat: 40.9875, lng: 29.0268, address: 'Caferağa Mah. Moda Cad.',
    ),
    CampaignItem(
      id: 'cmp_exp', businessName: 'Süresi Dolmuş Test Kampanyası',
      title: 'Eski Fırsat (Gizli Kalmalı)',
      description: 'Süresi dolduğu için Keşfet haritasında görünmez.',
      district: 'Arnavutköy', expiresAt: '2026-11-30',
      lat: 41.1890, lng: 28.7460,
    ),
  ];

  static const _kContactsKey = 'mg_inst_contacts_v2';
  static const _kCustomInstsKey = 'mg_custom_insts_v2';
  static const _kDirUrlKey = 'mg_inst_dir_url_v2';
  static const _kSiteUrlKey = 'mg_site_url_v2';
  static const _kAccountKey = 'mg_account_v2';
  static const _kCampaignsKey = 'mg_campaigns_v2';

  Map<String, Map<String, String>> _instContacts = {};
  String _directoryUrl = '', _siteUrl = '', _lastSiteSync = '';
  bool _fetchingAllEmails = false, _syncingSite = false;

  String get _currentAlias => (_accountMode == AccountMode.registered && _regNick.trim().isNotEmpty)
      ? _regNick.trim()
      : 'Misafir #3310';

  String? get _currentPrivateContact => _accountMode == AccountMode.registered
      ? 'Ad: ${_regName.trim()} | Tel: ${_regPhone.trim()}${_regEmail.trim().isNotEmpty ? ' | E-posta: ${_regEmail.trim()}' : ''}'
      : null;

  late final List<IssueItem> _issues = [
    IssueItem(
      id: '1', code: 'MG-34-10482', seal: makeSeal('MG-34-10482'), reporterId: 'ornek_1',
      district: 'Arnavutköy', category: 'Altyapı', institution: 'Arnavutköy Belediyesi',
      description: 'Ana caddedeki derin çukur su doluyor, 34 ABC 123 plakalı araç hasar gördü.',
      alias: 'KentGozcusu', createdAt: DateTime.now().subtract(const Duration(days: 8)),
      daysWaiting: 8, status: 'open', adminApproved: true, confirms: 5, pressNotified: true,
      lat: 41.1856, lng: 28.7412,
    ),
    IssueItem(
      id: '2', code: 'MG-34-10519', seal: makeSeal('MG-34-10519'), reporterId: 'ornek_2',
      district: 'Kadıköy', category: 'Aydınlatma', institution: 'AYEDAŞ',
      description: 'Okul yolundaki 4 sokak lambası 2 haftadır yanmıyor, Ahmet Yılmaz durumu bildirdi.',
      alias: 'ModaSakin', createdAt: DateTime.now().subtract(const Duration(days: 3)),
      daysWaiting: 3, status: 'in_progress', adminApproved: true, confirms: 4,
      lat: 40.9909, lng: 29.0293,
    ),
    IssueItem(
      id: '3', code: 'MG-34-10603', seal: makeSeal('MG-34-10603'), reporterId: 'ornek_3',
      district: 'Arnavutköy', category: 'Su / Kanalizasyon', institution: 'İSKİ',
      description: 'Park girişindeki rögar kapağı kırık, çocuklar için tehlike oluşturuyor.',
      alias: 'Misafir #9104', createdAt: DateTime.now().subtract(const Duration(days: 1)),
      daysWaiting: 1, status: 'pending_community', adminApproved: true, confirms: 2,
      lat: 41.1890, lng: 28.7380,
    ),
    IssueItem(
      id: '4', code: 'MG-34-10640', seal: makeSeal('MG-34-10640'), reporterId: 'ornek_4',
      district: 'Arnavutköy', category: 'Aydınlatma', institution: 'BEDAŞ',
      description: 'Merkez sokaktaki arızalı sokak lambası için ekip yönlendirildi.',
      alias: 'MahalleTakip', createdAt: DateTime.now().subtract(const Duration(days: 2)),
      daysWaiting: 2, status: 'in_progress', adminApproved: true, confirms: 3,
      lat: 41.1815, lng: 28.7345,
    ),
    IssueItem(
      id: '5', code: 'MG-34-10688', seal: makeSeal('MG-34-10688'), reporterId: 'ornek_5',
      district: 'Arnavutköy', category: 'Toplu Ulaşım', institution: 'İETT',
      description: 'Kırık otobüs durağı camı yenilendi ve çevre temizlendi.',
      alias: 'Yolcu34', createdAt: DateTime.now().subtract(const Duration(days: 5)),
      daysWaiting: 0, status: 'resolved', adminApproved: true, confirms: 4,
      lat: 41.1912, lng: 28.7495,
    ),
    IssueItem(
      id: '6', code: 'MG-34-10712', seal: makeSeal('MG-34-10712'), reporterId: 'ornek_6',
      district: 'Arnavutköy', category: 'Park & Yeşil Alan', institution: 'Arnavutköy Belediyesi',
      description: 'Okul önündeki yaya geçidine hız kesici ve ek aydınlatma talep ediyoruz.',
      alias: 'Veli34', createdAt: DateTime.now().subtract(const Duration(days: 1)),
      daysWaiting: 1, status: 'pending_community', adminApproved: true, confirms: 4,
      kind: 'request', lat: 41.1842, lng: 28.7429,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadAllPrefs();
    _detectGpsAndDistrict();
  }

  @override
  void dispose() {
    _regNameCtrl.dispose();
    _regPhoneCtrl.dispose();
    _regNickCtrl.dispose();
    _regEmailCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _loadAllPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawContacts = prefs.getString(_kContactsKey);
      final rawCustom = prefs.getString(_kCustomInstsKey);
      final rawAcc = prefs.getString(_kAccountKey);
      final rawCmp = prefs.getString(_kCampaignsKey);
      final dirUrl = prefs.getString(_kDirUrlKey) ?? '';
      final siteUrl = prefs.getString(_kSiteUrlKey) ?? '';

      final loadedContacts = <String, Map<String, String>>{};
      if (rawContacts != null && rawContacts.isNotEmpty) {
        final decoded = jsonDecode(rawContacts) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is Map) loadedContacts[k] = v.map((mk, mv) => MapEntry(mk.toString(), mv?.toString() ?? ''));
        });
      }
      final loadedCustom = <InstItem>[];
      if (rawCustom != null && rawCustom.isNotEmpty) {
        for (final x in jsonDecode(rawCustom) as List) {
          if (x is Map && (x['name']?.toString().trim().isNotEmpty ?? false)) {
            loadedCustom.add(InstItem(x['name'].toString(), x['area']?.toString() ?? 'Kamu Hizmeti', x['rate']?.toString() ?? 'Yeni', x['avg']?.toString() ?? 'Takip Başladı'));
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _instContacts = loadedContacts;
        _directoryUrl = dirUrl;
        _siteUrl = siteUrl;
        if (loadedCustom.isNotEmpty) { _customInsts..clear()..addAll(loadedCustom); }
        if (rawAcc != null && rawAcc.isNotEmpty) {
          final a = jsonDecode(rawAcc) as Map<String, dynamic>;
          _accountMode = a['mode'] == 'registered' ? AccountMode.registered : AccountMode.guest;
          _regName = a['name']?.toString() ?? '';
          _regPhone = a['phone']?.toString() ?? '';
          _regNick = a['nick']?.toString() ?? '';
          _regEmail = a['email']?.toString() ?? '';
          _regAvatarPath = a['avatar']?.toString();
          _regNameCtrl.text = _regName;
          _regPhoneCtrl.text = _regPhone;
          _regNickCtrl.text = _regNick;
          _regEmailCtrl.text = _regEmail;
        }
        if (rawCmp != null && rawCmp.isNotEmpty) {
         final list = (jsonDecode(rawCmp) as List).where((e) => e is Map).map((e) => CampaignItem.fromMap(e as Map)).where((c) => c.businessName.isNotEmpty && c.title.isNotEmpty).toList();
          if (list.isNotEmpty) { _campaigns..clear()..addAll(list); }
        }
      });
    } catch (_) {}
  }

  Future<void> _saveAccount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAccountKey, jsonEncode({
        'mode': _accountMode.name, 'name': _regName, 'phone': _regPhone,
        'nick': _regNick, 'email': _regEmail, 'avatar': _regAvatarPath,
      }));
    } catch (_) {}
  }

  Future<void> _saveCampaigns() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCampaignsKey, jsonEncode(_campaigns.map((c) => c.toJson()).toList()));
    } catch (_) {}
  }

  Future<void> _saveInstContacts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kContactsKey, jsonEncode(_instContacts));
      await prefs.setString(_kDirUrlKey, _directoryUrl);
      await prefs.setString(_kCustomInstsKey, jsonEncode(_customInsts.map((x) => {'name': x.name, 'area': x.area, 'rate': x.rate, 'avg': x.avg}).toList()));
    } catch (_) {}
  }

  Future<void> _detectGpsAndDistrict() async {
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
        if (mounted) _snack('Konum izni kapalı. Bölge tespiti için GPS iznini açın.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      var found = nearestDistrict(pos.latitude, pos.longitude);
      final geoUri = Uri.parse('https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=${pos.latitude}&lon=${pos.longitude}&accept-language=tr');
      final body = await _httpGetBody(geoUri);
      if (body != null) {
        final j = jsonDecode(body);
        final addr = j is Map && j['address'] is Map ? j['address'] as Map : null;
        if (addr != null) {
          final candidates = [addr['town'], addr['city_district'], addr['county'], addr['suburb'], addr['district']].map((e) => e?.toString().toLowerCase() ?? '').toList();
          for (final d in kDistricts.where((x) => x != 'Tüm İstanbul')) {
            if (candidates.any((c) => c.contains(d.toLowerCase()))) { found = d; break; }
          }
        }
      }
      if (mounted) {
        setState(() {
          _gps = LatLng(pos.latitude, pos.longitude);
          _gpsDistrict = found;
          _gpsResolved = true;
          if (!_admin) _district = found;
        });
      }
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

  Future<void> _authenticateAdminWithFingerprint() async {
    if (_authBusy) return;
    setState(() => _authBusy = true);
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!supported || !canCheck) {
        _snack('Bu cihaz parmak izi/biyometrik doğrulamayı desteklemiyor.');
        return;
      }
      final ok = await _localAuth.authenticate(
        localizedReason: 'Yönetici modunu açmak için parmak izinizi okutun',
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true, useErrorDialogs: true),
      );
      if (!mounted) return;
      if (ok) {
        setState(() => _admin = true);
        _snack('Parmak izi doğrulandı. Yönetici modu açıldı.');
      } else {
        _snack('Parmak izi doğrulaması iptal edildi.');
      }
    } on PlatformException catch (e) {
      if (e.code == 'NotEnrolled') {
        _snack('Cihazda kayıtlı parmak izi yok. Telefon Ayarları bölümünden parmak izi ekleyin.');
      } else if (e.code == 'LockedOut' || e.code == 'PermanentlyLockedOut') {
        _snack('Çok fazla hatalı deneme yapıldı. Önce telefon ekran kilidini açıp tekrar deneyin.');
      } else if (e.code == 'NotAvailable' || e.code == 'PasscodeNotSet') {
        _snack('Önce telefon ayarlarından ekran kilidi ve parmak izi tanımlayın.');
      } else {
        _snack('Parmak izi hatası: ${e.message ?? e.code}');
      }
    } catch (_) {
      _snack('Parmak izi okuyucu şu anda kullanılamıyor.');
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  void _onHeaderDistrictTap() {
    if (!_admin) {
      _snack('Bölge canlı GPS ile belirlenir ($_gpsDistrict). Değiştirme yalnızca yöneticiye açıktır.');
      return;
    }
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false, initialChildSize: 0.7,
        builder: (_, sc) => Column(children: [
          const Padding(padding: EdgeInsets.all(14), child: Text('Yönetici Bölge Seçimi (39 İlçe)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              controller: sc, itemCount: kDistricts.length,
              itemBuilder: (_, i) {
                final d = kDistricts[i];
                return ListTile(
                  title: Text(d, style: TextStyle(fontWeight: d == _district ? FontWeight.bold : FontWeight.normal)),
                  trailing: d == _district ? const Icon(Icons.check_circle, color: kDeepForest) : null,
                  onTap: () { setState(() => _district = d); Navigator.pop(ctx); },
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  void _showShieldInfo() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('maviGÖZ • Gizlilik & Güvenlik'),
        content: const SingleChildScrollView(child: Text(
          '• Bağımsızlık: maviGÖZ halkın sesi resmi bir devlet kurumu uygulaması değildir ve herhangi bir kamu kurumunu temsil etmez.\n\n'
          '• KVKK & Gizlilik: Kayıtlı kullanıcıların ad soyad, telefon ve e-posta bilgileri gizli tutulur; kamuda yalnızca nick görünür. Açık metinlerde T.C., telefon, plaka ve özel isimler maskelenir.\n\n'
          '• Yönetici Girişi & Kanıt: Yönetici modu şifre yerine cihazın parmak izi okuyucusuyla açılır. Her sorun ve istek yönetici kontrolünden sonra yayınlanır. Görseller uygulama içi kameradan ham çekim olarak alınır ve yapay zeka / EXIF ön taramasından geçer.\n\n'
          '• Keşfet Kampanyaları: Süresi dolan hiçbir kampanya yayınlanmaz; sorun haritası ayrı Harita sekmesindedir.',
          style: TextStyle(fontSize: 12.5, height: 1.4),
        )),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam'))],
      ),
    );
  }

  List<IssueItem> get _visibleIssues => _issues.where((e) {
    if (_hidden.contains(e.id) || _blocked.contains(e.alias)) return false;
    if (!_admin && !e.adminApproved) return false;
    if (_district != 'Tüm İstanbul' && e.district != _district) return false;
    if (_filter == 'Yönetici Onayı') return !e.adminApproved;
    if (_filter == 'Cevapsız (7+ Gün)') return e.kind == 'issue' && e.status == 'open';
    if (_filter == 'İşlemde') return e.status == 'in_progress';
    if (_filter == 'Onay Bekleyen') return e.status == 'pending_community';
    if (_filter == 'İstekler') return e.kind == 'request';
    if (_filter == 'Çözümlenen') return e.status == 'resolved';
    return true;
  }).toList();

  void _confirmIssue(IssueItem item) {
    if (_confirmed.contains(item.id)) { _snack('Her kullanıcı 1 kez onay verebilir.'); return; }
    final isReq = item.kind == 'request';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isReq ? 'İstek Destek Onayı' : 'Vatandaş Onay Beyanı'),
        content: Text(isReq
            ? '${item.code} numaralı kamusal isteği destekleyip onaylıyor musunuz? (+5 puan)'
            : '${item.code} numaralı sorunun sahada devam ettiğini bizzat gözlemlediğinizi onaylıyor musunuz? (+5 puan)'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(onPressed: () {
            Navigator.pop(ctx);
            setState(() {
              _confirmed.add(item.id);
              item.confirms++;
              _myPoints += 5;
              if (!isReq && item.status == 'pending_community' && item.confirms >= 3) item.status = 'open';
            });
            _snack('Onay eklendi (+5 puan).');
          }, child: const Text('Onaylıyorum')),
        ],
      ),
    );
  }

  void _approveByAdmin(IssueItem item) {
    final bonus = (item.liveCamera && item.gpsVerified && !item.imageSuspicious) ? 10 : 0;
    setState(() {
      item.adminApproved = true;
      item.status = 'pending_community';
      if (item.reporterId == _userId) _myPoints += 25 + bonus;
    });
    _snack('Yönetici onayından geçti ve yayına alındı (+${25 + bonus} puan${bonus > 0 ? ', Anlık Kamera + GPS bonusu dahil' : ''}).');
  }

  void _openAudit(IssueItem item) {
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Denetim Dosyası • ${item.code}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kDeepForest)),
          const Divider(),
          Text('Tür: ${item.kind == 'request' ? 'Kamusal İstek / Öneri' : 'Sorun Bildirimi'}', style: const TextStyle(fontSize: 12)),
          Text('Dijital Mühür: ${item.seal}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          Text('Zaman Damgası: ${fmtDate(item.createdAt)}', style: const TextStyle(fontSize: 12)),
          Text('Bildiren (Açık Nick): ${item.alias}', style: const TextStyle(fontSize: 12)),
          if (_admin && item.privateContact != null)
            Text('Özel İletişim (Yalnızca Yönetici): ${item.privateContact}', style: TextStyle(fontSize: 11.5, color: Colors.brown.shade900, fontWeight: FontWeight.w600)),
          Text('Kurum / İlçe: ${item.institution} (${item.district})', style: const TextStyle(fontSize: 12)),
          Text('KVKK Gizlilik: Kişisel veriler ve ${item.blurZones.length} görsel alan korumalı', style: const TextStyle(fontSize: 12)),
          Text('Kanıt Durumu: ${item.liveCamera ? 'Anlık Kamera' : 'Görsel Yok/Diğer'} • ${item.gpsVerified ? 'GPS Eşleşti${item.gpsAccuracy != null ? ' (±${item.gpsAccuracy!.round()} m)' : ''}' : 'GPS Eşleşmedi'}', style: const TextStyle(fontSize: 12)),
          Text('Sorumluluk Onayı: ${item.legalAccepted ? 'Doğruluk ve hukuki sorumluluk onaylandı' : 'Belirtilmedi'}', style: const TextStyle(fontSize: 12)),
          Text('Görsel Gerçeklik Kontrolü: ${item.imageCheckStatus}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: item.imageSuspicious ? Colors.orange.shade900 : kDeepForest)),
          if (_admin && item.imageFindings.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 2), child: Text('Bulgu: ${item.imageFindings.join(' • ')}', style: const TextStyle(fontSize: 11, color: Colors.red))),
          const SizedBox(height: 10),
          if (_siteBaseUrl().isNotEmpty)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: OutlinedButton.icon(onPressed: () { Navigator.pop(ctx); _openExternalUrl(_siteIssueUrl(item)); }, icon: const Icon(Icons.open_in_new, size: 16), label: const Text('Web Sayfasında Aç'))),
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
              if (item.kind == 'issue') ActionChip(label: const Text('Cevapsız'), onPressed: () { setState(() => item.status = 'open'); Navigator.pop(ctx); }),
            ])
          else ...[
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () { setState(() => _hidden.add(item.id)); Navigator.pop(ctx); _snack('İçerik raporlandı ve gizlendi.'); }, child: const Text('Raporla / Gizle', style: TextStyle(color: Colors.orange)))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(onPressed: () { setState(() => _blocked.add(item.alias)); Navigator.pop(ctx); _snack('Kullanıcı engellendi.'); }, child: const Text('Engelle', style: TextStyle(color: Colors.red)))),
            ]),
            const SizedBox(height: 6),
            FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat')),
          ],
        ]),
      ),
    );
  }

  Future<void> _openCreate({String kind = 'issue'}) async {
    final res = await showModalBottomSheet<IssueItem>(
      context: context, isScrollControlled: true,
      builder: (_) => CreateSheet(
        kind: kind, userId: _userId, alias: _currentAlias,
        avatarPath: _accountMode == AccountMode.registered ? _regAvatarPath : null,
        privateContact: _currentPrivateContact,
        district: _district == 'Tüm İstanbul' ? _gpsDistrict : _district,
        isAdmin: _admin, gps: _gps, institutions: _institutions, onAddInst: _addInstDialog,
      ),
    );
    if (res == null) return;
    final dup = _issues.any((e) => e.reporterId == _userId && e.kind == res.kind && e.district == res.district && e.category == res.category && e.description.toLowerCase() == res.description.toLowerCase() && e.status != 'resolved');
    if (dup) { _snack('Aynı içerik için mükerrer kayıt oluşturulamaz.'); return; }
    setState(() => _issues.insert(0, res));
    _snack('${res.code} mühürlendi (${res.seal}). Yönetici kontrolünden sonra yayınlanacaktır.');
  }

  void _openDiscover() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => CampaignMapPage(
      district: _district, gps: _gps, isAdmin: _admin, campaigns: _campaigns,
      onSave: () async { setState(() {}); await _saveCampaigns(); },
    )));
  }
// === PARÇA 2/4 SONU ===
  // === PARÇA 3/4 BAŞLANGIÇ ===
  String _emailFor(String name) => _instContacts[name]?['email'] ?? '';
  String _webUrlFor(String name) => _instContacts[name]?['webUrl'] ?? '';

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
    final uri = Uri.tryParse((t.startsWith('http://') || t.startsWith('https://')) ? t : 'https://$t');
    return (uri == null || uri.host.isEmpty || !uri.host.contains('.')) ? null : uri;
  }

  Future<String?> _httpGetBody(Uri uri) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 10));
      req.followRedirects = true;
      req.maxRedirects = 4;
      req.headers.set(HttpHeaders.userAgentHeader, 'maviGOZ/1.0');
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      final bytes = <int>[];
      await for (final chunk in res.timeout(const Duration(seconds: 10))) {
        bytes.addAll(chunk);
        if (bytes.length > 512000) break;
      }
      return utf8.decode(bytes, allowMalformed: true);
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
      if (isValidEmail(cand)) mailtoSet.add(cand);
    }
    final found = <String>{...mailtoSet};
    for (final m in RegExp(r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,12}').allMatches(norm)) {
      final cand = (m.group(0) ?? '').trim().toLowerCase();
      if (isValidEmail(cand)) found.add(cand);
    }
    final hostCore = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '').split('.').first;
    final keyRe = RegExp(r'(iletisim|bilgi|cozum|beyazmasa|info|destek|kurumsal|halk)');
    int score(String e) =>
        (mailtoSet.contains(e) ? 50 : 0) +
        (hostCore.length >= 3 && e.contains(hostCore) ? 30 : 0) +
        (e.endsWith('.bel.tr') || e.endsWith('.gov.tr') ? 20 : 0) +
        (keyRe.hasMatch(e) ? 15 : 0) -
        (e.endsWith('.kep.tr') ? 5 : 0);
    return found.toList()..sort((a, b) => score(b).compareTo(score(a)));
  }

  Future<List<String>> _scanEmailsFromSite(Uri baseUri) async {
    final urls = <Uri>[baseUri];
    if (baseUri.path.isEmpty || baseUri.path == '/') {
      urls.addAll([baseUri.replace(path: '/iletisim'), baseUri.replace(path: '/bize-ulasin'), baseUri.replace(path: '/kurumsal/iletisim')]);
    }
    final all = <String>{};
    for (final u in urls) {
      final body = await _httpGetBody(u);
      if (body == null) continue;
      all.addAll(_extractEmailsFromHtml(body, u));
      if (all.isNotEmpty) break;
    }
    return all.toList();
  }

  Future<int> _importDirectoryFromJsonUrl(String rawUrl) async {
    final uri = _normalizeUrl(rawUrl);
    if (uri == null) return -1;
    final body = await _httpGetBody(uri);
    if (body == null) return -1;
    try {
      final decoded = jsonDecode(body);
      var count = 0;
      void apply(String name, String em, String wu) {
        if (name.isEmpty) return;
        if (em.isNotEmpty && isValidEmail(em)) { _setInstContact(name, email: em, webUrl: wu.isNotEmpty ? wu : null, source: 'Merkezi Liste'); count++; }
        else if (wu.isNotEmpty) { _setInstContact(name, webUrl: wu); }
      }
      if (decoded is Map) {
        decoded.forEach((k, v) {
          if (v is String) { apply(k.toString().trim(), v.trim(), ''); }
          else if (v is Map) { apply(k.toString().trim(), v['email']?.toString().trim() ?? '', v['webUrl']?.toString().trim() ?? ''); }
        });
      } else if (decoded is List) {
        for (final x in decoded) {
          if (x is Map) apply(x['name']?.toString().trim() ?? '', x['email']?.toString().trim() ?? '', x['webUrl']?.toString().trim() ?? '');
        }
      }
      if (count > 0) { _directoryUrl = uri.toString(); await _saveInstContacts(); }
      return count;
    } catch (_) { return -1; }
  }

  Future<void> _fetchSingleInstEmail(String instName, {String? overrideUrl}) async {
    final uri = _normalizeUrl((overrideUrl ?? _webUrlFor(instName)).trim());
    if (uri == null) { _openEditInstContactDialog(instName); return; }
    setState(() => _fetchingInstName = instName);
    final emails = await _scanEmailsFromSite(uri);
    if (!mounted) return;
    setState(() => _fetchingInstName = null);
    if (emails.isEmpty) { _snack('$instName sitesinde açık e-posta bulunamadı.'); _openEditInstContactDialog(instName, prefillUrl: uri.toString()); return; }
    if (emails.length == 1) {
      setState(() => _setInstContact(instName, email: emails.first, webUrl: uri.toString(), source: uri.host));
      await _saveInstContacts();
      _snack('$instName e-postası kaydedildi: ${emails.first}');
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$instName • Bulunan E-postalar'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true, itemCount: emails.length > 8 ? 8 : emails.length,
            itemBuilder: (_, i) {
              final em = emails[i];
              return ListTile(
                dense: true, leading: const Icon(Icons.email_outlined, color: kDeepForest),
                title: Text(em, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                onTap: () async { Navigator.pop(ctx); setState(() => _setInstContact(instName, email: em, webUrl: uri.toString(), source: uri.host)); await _saveInstContacts(); _snack('Kaydedildi: $em'); },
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
          TextField(controller: urlCtrl, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Resmi Web Adresi', border: OutlineInputBorder(), isDense: true)),
          const SizedBox(height: 8),
          TextField(controller: mailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-posta Adresi (opsiyonel)', border: OutlineInputBorder(), isDense: true)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          OutlinedButton(onPressed: () { final u = urlCtrl.text.trim(); Navigator.pop(ctx); _fetchSingleInstEmail(instName, overrideUrl: u); }, child: const Text('Çek')),
          FilledButton(onPressed: () async {
            final em = mailCtrl.text.trim().toLowerCase(), wu = urlCtrl.text.trim();
            if (em.isNotEmpty && !isValidEmail(em)) { _snack('Geçerli e-posta girin.'); return; }
            setState(() => _setInstContact(instName, email: em, webUrl: wu, source: em.isNotEmpty ? 'Manuel Kayıt' : (_instContacts[instName]?['source'] ?? '')));
            await _saveInstContacts();
            if (ctx.mounted) Navigator.pop(ctx);
          }, child: const Text('Kaydet')),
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
        content: TextField(controller: ctrl, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'JSON Liste URL', border: OutlineInputBorder(), isDense: true)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(onPressed: () async {
            final url = ctrl.text.trim(); Navigator.pop(ctx);
            setState(() => _fetchingAllEmails = true);
            final count = await _importDirectoryFromJsonUrl(url);
            if (!mounted) return;
            setState(() => _fetchingAllEmails = false);
            _snack(count >= 0 ? '$count kurum e-postası kaydedildi.' : 'Liste okunamadı.');
          }, child: const Text('Çek ve Kaydet')),
        ],
      ),
    );
  }

  Future<void> _fetchAllInstEmails() async {
    if (_fetchingAllEmails) return;
    setState(() => _fetchingAllEmails = true);
    var updated = 0;
    if (_directoryUrl.trim().isNotEmpty) { final n = await _importDirectoryFromJsonUrl(_directoryUrl); if (n > 0) updated += n; }
    for (final inst in _institutions) {
      final wu = _webUrlFor(inst.name);
      if (wu.isEmpty || _emailFor(inst.name).isNotEmpty) continue;
      final uri = _normalizeUrl(wu);
      if (uri == null) continue;
      final emails = await _scanEmailsFromSite(uri);
      if (emails.isNotEmpty) { _setInstContact(inst.name, email: emails.first, webUrl: uri.toString(), source: uri.host); updated++; }
    }
    await _saveInstContacts();
    if (!mounted) return;
    setState(() => _fetchingAllEmails = false);
    _snack(updated > 0 ? '$updated kurum e-postası güncellendi.' : 'Yeni e-posta bulunamadı.');
  }

  void _addInstDialog() {
    final nCtrl = TextEditingController(), aCtrl = TextEditingController(), wCtrl = TextEditingController(), eCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yetkili Kurum Ekle'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Kurum Adı', border: OutlineInputBorder(), isDense: true)),
          const SizedBox(height: 8),
          TextField(controller: aCtrl, decoration: const InputDecoration(labelText: 'Sorumluluk Alanı', border: OutlineInputBorder(), isDense: true)),
          const SizedBox(height: 8),
          TextField(controller: wCtrl, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Resmi Web Adresi', border: OutlineInputBorder(), isDense: true)),
          const SizedBox(height: 8),
          TextField(controller: eCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-posta (opsiyonel)', border: OutlineInputBorder(), isDense: true)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(onPressed: () async {
            final name = nCtrl.text.trim();
            if (name.length < 2) return;
            final wu = wCtrl.text.trim(), em = eCtrl.text.trim().toLowerCase();
            setState(() {
              _customInsts.add(InstItem(name, aCtrl.text.trim().isEmpty ? 'Kamu Hizmeti' : aCtrl.text.trim(), 'Yeni', 'Takip Başladı'));
              if (em.isNotEmpty || wu.isNotEmpty) _setInstContact(name, email: em.isNotEmpty ? em : null, webUrl: wu.isNotEmpty ? wu : null, source: em.isNotEmpty ? 'Manuel Kayıt' : '');
            });
            await _saveInstContacts();
            if (ctx.mounted) Navigator.pop(ctx);
            if (em.isEmpty && wu.isNotEmpty) _fetchSingleInstEmail(name, overrideUrl: wu);
          }, child: const Text('Ekle')),
        ],
      ),
    );
  }

  String _siteBaseUrl() {
    final uri = _normalizeUrl(_siteUrl);
    if (uri == null) return '';
    var s = uri.toString();
    if (s.endsWith('/index.html')) s = s.substring(0, s.length - 11);
    return s.endsWith('/') ? s.substring(0, s.length - 1) : s;
  }

  String _siteIssueUrl(IssueItem item) => _siteBaseUrl().isEmpty ? '' : '${_siteBaseUrl()}/?kod=${Uri.encodeComponent(item.code)}';

  Future<void> _openExternalUrl(String rawUrl) async {
    final uri = rawUrl.startsWith('mailto:') ? Uri.tryParse(rawUrl) : _normalizeUrl(rawUrl);
    if (uri == null) { _snack('Geçerli bir adres bulunamadı.'); return; }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) { Clipboard.setData(ClipboardData(text: uri.toString())); _snack('Açılamadı, kopyalandı: $uri'); }
    } catch (_) { Clipboard.setData(ClipboardData(text: uri.toString())); _snack('Açılamadı, kopyalandı: $uri'); }
  }

  Future<void> _syncWithWebsite({String? overrideUrl}) async {
    if (_syncingSite) return;
    if (overrideUrl != null) _siteUrl = overrideUrl.trim();
    final base = _siteBaseUrl();
    if (base.isEmpty) { _openSiteSettingsDialog(); return; }
    setState(() => _syncingSite = true);
    var mailCount = 0, issueCount = 0, cmpCount = 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSiteUrlKey, base);
      final nMail = await _importDirectoryFromJsonUrl('$base/kurum_mailleri.json');
      if (nMail > 0) mailCount = nMail;
      final bUri = _normalizeUrl('$base/bildirimler.json?t=${DateTime.now().millisecondsSinceEpoch}');
      final bBody = bUri != null ? await _httpGetBody(bUri) : null;
      if (bBody != null) {
        final decoded = jsonDecode(bBody);
        final rawList = decoded is List ? decoded : (decoded is Map && decoded['issues'] is List ? decoded['issues'] as List : []);
        const allowed = {'pending_admin', 'pending_community', 'open', 'in_progress', 'resolved'};
        for (final entry in rawList) {
          if (entry is! Map) continue;
          final code = entry['code']?.toString().trim() ?? '';
          final id = entry['id']?.toString().trim() ?? code;
          final desc = entry['description']?.toString().trim() ?? '';
          if (code.isEmpty || desc.isEmpty) continue;
          final dist = entry['district']?.toString().trim() ?? 'Arnavutköy';
          final created = DateTime.tryParse(entry['createdAt']?.toString() ?? '') ?? DateTime.now();
          final stRaw = entry['status']?.toString().trim() ?? 'pending_community';
          final days = entry['daysWaiting'] is num ? (entry['daysWaiting'] as num).toInt() : DateTime.now().difference(created).inDays;
          final approved = entry['adminApproved'] == true;
          final ev = entry['evidence'] is Map ? entry['evidence'] as Map : null;
          final idx = _issues.indexWhere((x) => x.code == code || x.id == id);
          final prev = idx >= 0 ? _issues[idx] : null;
          final item = IssueItem(
            id: prev?.id ?? id, code: code,
            seal: (entry['seal']?.toString().trim().isNotEmpty == true) ? entry['seal'].toString().trim() : makeSeal('$code|$dist|${created.toIso8601String()}'),
            reporterId: entry['reporterId']?.toString() ?? prev?.reporterId ?? 'web_kayit',
            district: dist, category: entry['category']?.toString().trim() ?? 'Altyapı',
            institution: entry['institution']?.toString().trim() ?? '$dist Belediyesi',
            description: desc, alias: entry['alias']?.toString().trim() ?? 'Misafir',
            kind: entry['kind']?.toString() == 'request' ? 'request' : 'issue',
            createdAt: created, daysWaiting: days < 0 ? 0 : days,
            status: allowed.contains(stRaw) ? stRaw : 'pending_community',
            adminApproved: approved, confirms: entry['confirms'] is num ? (entry['confirms'] as num).toInt() : 0,
            pressNotified: entry['pressNotified'] == true || days >= 7,
            imagePath: prev?.imagePath, imageUrl: entry['imageUrl']?.toString().trim(),
            blurZones: prev?.blurZones, lat: (entry['lat'] as num?)?.toDouble() ?? prev?.lat, lng: (entry['lng'] as num?)?.toDouble() ?? prev?.lng,
            liveCamera: ev?['liveCamera'] == true, gpsVerified: ev?['gpsMatched'] == true,
            gpsAccuracy: (ev?['gpsAccuracyMeters'] as num?)?.toDouble(), legalAccepted: entry['legalAccepted'] != false,
          );
          if (idx >= 0) { if (!prev!.adminApproved || approved) _issues[idx] = item; } else { _issues.add(item); }
          issueCount++;
        }
      }
      final cUri = _normalizeUrl('$base/kampanyalar.json?t=${DateTime.now().millisecondsSinceEpoch}');
      final cBody = cUri != null ? await _httpGetBody(cUri) : null;
      if (cBody != null) {
        final decoded = jsonDecode(cBody);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is! Map) continue; {
            final c = CampaignItem.fromMap(entry);
            if (c.businessName.isEmpty || c.title.isEmpty || c.isExpired) continue;
            final idx = _campaigns.indexWhere((x) => x.id == c.id);
            if (idx >= 0) { _campaigns[idx] = c; } else { _campaigns.add(c); }
            cmpCount++;
          }
          await _saveCampaigns();
        }
      }
      _lastSiteSync = fmtDate(DateTime.now());
    } catch (_) {}
    if (!mounted) return;
    setState(() => _syncingSite = false);
    _snack('Eşitleme bitti: $issueCount bildirim/istek, $cmpCount güncel kampanya, $mailCount kurum e-postası.');
  }

  void _openSiteSettingsDialog() {
    final ctrl = TextEditingController(text: _siteUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İnternet Sitesi Bağlantısı'),
        content: TextField(controller: ctrl, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Site Ana URL', hintText: 'https://aliyuce71-ctrl.github.io/depo-adi/', border: OutlineInputBorder(), isDense: true)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          if (_siteBaseUrl().isNotEmpty) OutlinedButton(onPressed: () { Navigator.pop(ctx); _openExternalUrl(_siteBaseUrl()); }, child: const Text('Siteyi Aç')),
          FilledButton(onPressed: () { final u = ctrl.text.trim(); Navigator.pop(ctx); _syncWithWebsite(overrideUrl: u); }, child: const Text('Kaydet ve Eşitle')),
        ],
      ),
    );
  }

  Color _modeColor(AccountMode m) => m == AccountMode.registered ? const Color(0xFF16A34A) : const Color(0xFFEA580C);
  String _modeLabel(AccountMode m) => m == AccountMode.registered ? '1 • Kayıtlı Kullanıcı' : '2 • Misafir';
  Color _modeTint(AccountMode m) => m == AccountMode.registered ? const Color(0xFFDCFCE7) : const Color(0xFFFFEDD5);

  Widget _dot(Color c, {double size = 12}) => Container(
    width: size, height: size,
    decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2)]),
  );

  Color _statusColor(IssueItem item) {
    if (!item.adminApproved) return const Color(0xFF6B21A8);
    if (item.kind == 'request') return kRequestTeal;
    if (item.status == 'open') return const Color(0xFFDC2626);
    if (item.status == 'in_progress') return const Color(0xFFEA580C);
    if (item.status == 'resolved') return const Color(0xFF16A34A);
    return const Color(0xFF475569);
  }

  String _statusLabel(IssueItem item) {
    if (!item.adminApproved) return 'Yönetici Kontrolü Bekliyor';
    if (item.kind == 'request') return item.status == 'resolved' ? 'İSTEK • Tamamlandı' : (item.status == 'in_progress' ? 'İSTEK • Değerlendiriliyor' : 'İSTEK • ${item.confirms} Destek/Onay');
    if (item.status == 'open') return (item.pressNotified || item.daysWaiting >= 7) ? 'CEVAPSIZ • ${item.daysWaiting} Gün • Basına İletildi' : 'Cevapsız • ${item.daysWaiting} Gün';
    if (item.status == 'in_progress') return 'İşlemde • Kurum İncelemesinde';
    if (item.status == 'resolved') return 'Çözümlendi';
    return 'Onay Bekliyor (${item.confirms}/3)';
  }

  Widget _legendDot(Color c, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 11, height: 11, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.black26))),
    const SizedBox(width: 4),
    Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kDeepForest)),
  ]);

  @override
  Widget build(BuildContext context) {
    final pendingCount = _issues.where((e) => !e.adminApproved).length;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: InkWell(
          onTap: _onHeaderDistrictTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.verified_user, size: 17, color: Color(0xFFA7F3D0)),
              const SizedBox(width: 5),
              const Text('maviGÖZ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
              const SizedBox(width: 6),
              const Flexible(child: Text('halkın sesi', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Color(0xFFD1FAE5), fontWeight: FontWeight.w400))),
              if (_admin) ...[
                const SizedBox(width: 5),
                Container(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1), decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(4)), child: const Text('Y', style: TextStyle(fontSize: 9, color: Colors.black, fontWeight: FontWeight.bold))),
              ],
            ]),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(_gpsResolved || _admin ? Icons.location_on : Icons.location_searching, size: 12, color: const Color(0xFFA7F3D0)),
              const SizedBox(width: 2),
              Flexible(child: Text(_district == 'Tüm İstanbul' ? 'Tüm İstanbul' : 'İstanbul / $_district', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Color(0xFFD1FAE5)))),
              if (_admin) const Icon(Icons.arrow_drop_down, size: 16, color: Color(0xFFD1FAE5)),
            ]),
          ]),
        ),
        actions: [
          Center(child: Container(margin: const EdgeInsets.only(right: 2), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: const Color(0xFF042F2E), borderRadius: BorderRadius.circular(12)), child: Text('$_myPoints puan', style: const TextStyle(fontSize: 11, color: Color(0xFFA7F3D0), fontWeight: FontWeight.bold)))),
          IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.shield_outlined, size: 21), tooltip: 'Gizlilik ve Kurallar', onPressed: _showShieldInfo),
          IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.my_location, size: 21), tooltip: 'GPS Yenile', onPressed: _detectGpsAndDistrict),
        ],
      ),
      body: [_buildFeed(pendingCount), _buildMap(), _buildInstitutions(), _buildAccount(pendingCount)][_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.feed_outlined), label: 'Akış'),
          const NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Harita'),
          const NavigationDestination(icon: Icon(Icons.account_balance_outlined), label: 'Kurumlar'),
          NavigationDestination(
            icon: Stack(clipBehavior: Clip.none, children: [const Icon(Icons.person_outline), Positioned(right: -4, top: -2, child: _dot(_modeColor(_accountMode), size: 10))]),
            label: 'Hesap',
          ),
        ],
      ),
    );
  }

  Widget _buildFeed(int pendingCount) {
    final filters = ['Tümü', if (_admin) 'Yönetici Onayı', 'Cevapsız (7+ Gün)', 'İşlemde', 'Onay Bekleyen', 'İstekler', 'Çözümlenen'];
    if (!filters.contains(_filter)) _filter = 'Tümü';
    final items = _visibleIssues;
    return Column(children: [
      Container(
        width: double.infinity, color: const Color(0xFFD1FAE5), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(children: [
          const Expanded(child: Text('Bağımsızlık, şeffaflık ve doğruluk temel ilkemizdir', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kDeepForest))),
          InkWell(onTap: _syncingSite ? null : () => _siteBaseUrl().isEmpty ? _openSiteSettingsDialog() : _syncWithWebsite(), child: Padding(padding: const EdgeInsets.only(left: 4), child: Icon(_syncingSite ? Icons.sync : Icons.language, size: 17, color: kDeepForest))),
        ]),
      ),
      if (_admin)
        Container(width: double.infinity, color: Colors.amber.shade100, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5), child: Text('Yönetici Modu: Kontrol bekleyen $pendingCount kayıt var • İlçe kilidi açık.', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.brown.shade900))),
      SizedBox(
        height: 46,
        child: ListView.separated(
          scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          itemCount: filters.length, separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final f = filters[i], sel = _filter == f;
            return ChoiceChip(label: Text(f, style: TextStyle(color: sel ? Colors.white : kDeepForest, fontWeight: FontWeight.w600, fontSize: 12)), selected: sel, selectedColor: kDeepForest, backgroundColor: Colors.white, checkmarkColor: Colors.white, onSelected: (_) => setState(() => _filter = f));
          },
        ),
      ),
      Expanded(child: items.isEmpty ? const Center(child: Text('Bu bölgede henüz yayınlanmış kayıt yok.')) : ListView.builder(padding: const EdgeInsets.fromLTRB(12, 4, 12, 8), itemCount: items.length, itemBuilder: (_, i) => _buildCard(items[i]))),
      Container(
        color: kMintBg, padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Material(
            color: kDeepForest, borderRadius: BorderRadius.circular(22), elevation: 3,
            child: InkWell(
              borderRadius: BorderRadius.circular(22), onTap: () => _openCreate(kind: 'issue'),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.camera_alt_outlined, color: Colors.white, size: 22), SizedBox(width: 8),
                    Flexible(child: Text('SORUN BİLDİR', overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 0.4))),
                  ]),
                  SizedBox(height: 1),
                  Text('Görüp geçme, bana ne deme, bildir!', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFE6F9F0), fontSize: 12.5, fontWeight: FontWeight.w500)),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Row(children: [
            Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(backgroundColor: const Color(0xFFF0FDF4), foregroundColor: kDeepForest, side: const BorderSide(color: kDeepForest, width: 1.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)), padding: const EdgeInsets.symmetric(vertical: 10)), onPressed: _openDiscover, icon: const Icon(Icons.explore_outlined, size: 19), label: const Text('Keşfet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(backgroundColor: const Color(0xFFF0FDF4), foregroundColor: kDeepForest, side: const BorderSide(color: kDeepForest, width: 1.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)), padding: const EdgeInsets.symmetric(vertical: 10)), onPressed: () => _openCreate(kind: 'request'), icon: const Icon(Icons.lightbulb_outline, size: 19), label: const Text('İstek', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)))),
          ]),
        ]),
      ),
    ]);
  }

  IconData _catIcon(String cat) {
    if (cat == 'Aydınlatma') return Icons.lightbulb_outline;
    if (cat == 'Su / Kanalizasyon') return Icons.water_drop_outlined;
    if (cat == 'Toplu Ulaşım') return Icons.directions_bus_outlined;
    if (cat == 'Doğalgaz') return Icons.local_fire_department_outlined;
    if (cat == 'Park & Yeşil Alan') return Icons.park_outlined;
    return Icons.photo_camera_outlined;
  }

  Widget _emptyThumb(IssueItem item, double size) => Container(
    width: size, height: size,
    decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFA7F3D0))),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(_catIcon(item.category), size: 26, color: kDeepForest), const SizedBox(height: 4), const Text('Resim Yok', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: kDeepForest))]),
  );

  List<Widget> _blurOverlays(IssueItem item, double w, double h, {double bw = 72, double bh = 44, double sigma = 16}) {
    if (_admin) return const [];
    final maxX = (w - bw) > 0 ? w - bw : 0.0;
    final maxY = (h - bh) > 0 ? h - bh : 0.0;
    return item.blurZones.map((pt) => Positioned(
      left: (pt.dx * w - bw / 2).clamp(0.0, maxX), top: (pt.dy * h - bh / 2).clamp(0.0, maxY),
      child: ClipRRect(borderRadius: BorderRadius.circular(6), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma), child: Container(width: bw, height: bh, color: Colors.black12))),
    )).toList();
  }

  Widget _buildThumb(IssueItem item, {double size = 88}) {
    final hasFile = item.imagePath != null && File(item.imagePath!).existsSync();
    final hasUrl = item.imageUrl != null && item.imageUrl!.trim().startsWith('http');
    if (!hasFile && !hasUrl) return _emptyThumb(item, size);
    final Widget img = hasFile
        ? Image.file(File(item.imagePath!), width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _emptyThumb(item, size))
        : Image.network(item.imageUrl!.trim(), width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _emptyThumb(item, size));
    return GestureDetector(
      onTap: () => _openImagePreview(item),
      child: Container(width: size, height: size, decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFA7F3D0))), clipBehavior: Clip.antiAlias, child: Stack(children: [img, ..._blurOverlays(item, size, size, bw: 24, bh: 16, sigma: 8)])),
    );
  }

  void _openImagePreview(IssueItem item) {
    final hasFile = item.imagePath != null && File(item.imagePath!).existsSync();
    final hasUrl = item.imageUrl != null && item.imageUrl!.trim().startsWith('http');
    if (!hasFile && !hasUrl) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black, insetPadding: const EdgeInsets.all(12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Padding(padding: const EdgeInsets.only(left: 14), child: Text('Bildirim Resmi • ${item.code}', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold))),
            IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(ctx)),
          ]),
          InteractiveViewer(
            maxScale: 4,
            child: LayoutBuilder(builder: (_, c) {
              final w = c.maxWidth;
              const h = 320.0;
              final Widget img = hasFile ? Image.file(File(item.imagePath!), width: w, height: h, fit: BoxFit.cover) : Image.network(item.imageUrl!.trim(), width: w, height: h, fit: BoxFit.cover);
              return Stack(children: [img, ..._blurOverlays(item, w, h)]);
            }),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Widget _buildCard(IssueItem item) {
    final badge = _statusColor(item), label = _statusLabel(item);
    final text = _admin ? item.description : sanitizeText(item.description);
    final done = _confirmed.contains(item.id);
    final hasAv = item.avatarPath != null && File(item.avatarPath!).existsSync();
    return Card(
      margin: const EdgeInsets.only(bottom: 10), color: Colors.white, clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0x40064E3B))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: double.infinity, color: badge, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))), Text(item.code, style: const TextStyle(color: Colors.white70, fontSize: 11))])),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, runSpacing: 2, children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFA7F3D0))), child: Text(item.institution, style: const TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.bold))),
                  Text(item.category, style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
                  InkWell(onTap: () => _openAudit(item), child: const Padding(padding: EdgeInsets.all(2), child: Icon(Icons.more_vert, size: 18))),
                ]),
                const SizedBox(height: 6),
                Text(text, style: const TextStyle(fontSize: 13.5, height: 1.3)),
              ])),
              const SizedBox(width: 10),
              _buildThumb(item),
            ]),
            if (item.liveCamera && item.gpsVerified && !item.imageSuspicious)
              const Padding(padding: EdgeInsets.only(top: 6), child: Chip(backgroundColor: Color(0xFFDCFCE7), visualDensity: VisualDensity.compact, avatar: Icon(Icons.gps_fixed, size: 14, color: kDeepForest), label: Text('Anlık Kamera + GPS Eşleşti', style: TextStyle(fontSize: 10, color: kDeepForest, fontWeight: FontWeight.bold)))),
            if (_admin && item.imageSuspicious)
              Padding(padding: const EdgeInsets.only(top: 6), child: Chip(backgroundColor: Colors.amber.shade100, visualDensity: VisualDensity.compact, avatar: Icon(Icons.warning_amber_rounded, size: 14, color: Colors.orange.shade900), label: Text(item.imageCheckStatus, style: TextStyle(fontSize: 10, color: Colors.orange.shade900, fontWeight: FontWeight.bold)))),
            const SizedBox(height: 8),
            InkWell(onTap: () => _openAudit(item), child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(0xFFA7F3D0))), child: Row(children: [const Icon(Icons.verified_user, size: 14, color: kDeepForest), const SizedBox(width: 4), Expanded(child: Text('${item.seal} • ${fmtDate(item.createdAt)}', style: const TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.w600))), const Text('Denetim', style: TextStyle(fontSize: 11, color: kDeepForest, decoration: TextDecoration.underline))]))),
            const SizedBox(height: 8),
            if (_admin && !item.adminApproved)
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => setState(() => _issues.removeWhere((x) => x.id == item.id)), child: const Text('Reddet', style: TextStyle(color: Colors.red)))),
                const SizedBox(width: 8),
                Expanded(child: FilledButton(onPressed: () => _approveByAdmin(item), child: const Text('İzin Ver ve Yayınla'))),
              ])
            else
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(child: Row(children: [
                  if (hasAv) ...[CircleAvatar(radius: 10, backgroundImage: FileImage(File(item.avatarPath!))), const SizedBox(width: 5)],
                  Flexible(child: Text('${item.alias} • ${item.district}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700), overflow: TextOverflow.ellipsis)),
                ])),
                FilledButton.tonalIcon(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD1FAE5), foregroundColor: kDeepForest), onPressed: () => _confirmIssue(item), icon: Icon(done ? Icons.verified : Icons.verified_outlined, size: 16), label: Text(done ? 'Onaylandı (${item.confirms})' : 'Onayla (${item.confirms})')),
              ]),
          ]),
        ),
      ]),
    );
  }
// === PARÇA 3/4 SONU ===
  // === PARÇA 4/4 BAŞLANGIÇ ===
  Widget _buildMap() {
    final filters = ['Tümü', if (_admin) 'Yönetici Onayı', 'Cevapsız (7+ Gün)', 'İşlemde', 'Onay Bekleyen', 'İstekler', 'Çözümlenen'];
    if (!filters.contains(_filter)) _filter = 'Tümü';
    final mapItems = _visibleIssues.where((e) => e.lat != null && e.lng != null).toList();
    final center = mapItems.isNotEmpty ? LatLng(mapItems.first.lat!, mapItems.first.lng!) : _gps;
    final zoom = _district == 'Tüm İstanbul' ? 10.0 : 13.5;
    return Column(children: [
      Container(
        width: double.infinity, color: const Color(0xFFD1FAE5), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Wrap(spacing: 10, runSpacing: 4, alignment: WrapAlignment.center, children: [
          _legendDot(const Color(0xFFDC2626), 'Cevapsız'), _legendDot(const Color(0xFFEA580C), 'İşlemde'),
          _legendDot(const Color(0xFF16A34A), 'Çözümlendi'), _legendDot(const Color(0xFF475569), 'Onay Bekleyen'),
          _legendDot(kRequestTeal, 'İstek'), if (_admin) _legendDot(const Color(0xFF6B21A8), 'Yönetici Kontrolü'),
        ]),
      ),
      SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          itemCount: filters.length, separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final f = filters[i], sel = _filter == f;
            return ChoiceChip(label: Text(f, style: TextStyle(color: sel ? Colors.white : kDeepForest, fontWeight: FontWeight.w600, fontSize: 11.5)), selected: sel, selectedColor: kDeepForest, backgroundColor: Colors.white, checkmarkColor: Colors.white, onSelected: (_) => setState(() => _filter = f));
          },
        ),
      ),
      Expanded(
        child: Stack(children: [
          FlutterMap(
            key: ValueKey('map_${_district}_$_filter'),
            options: MapOptions(initialCenter: center, initialZoom: zoom),
            children: [
              TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'org.mavigoz.app'),
              MarkerLayer(markers: mapItems.map((item) => Marker(
                point: LatLng(item.lat!, item.lng!), width: 40, height: 40,
                child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _openUnitSheet(item), child: Center(child: Container(width: 24, height: 24, decoration: BoxDecoration(color: _statusColor(item), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3), boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 5, offset: Offset(0, 2))])))),
              )).toList()),
            ],
          ),
          if (mapItems.isEmpty) const Center(child: Card(child: Padding(padding: EdgeInsets.all(12), child: Text('Bu bölgede konumlu sorun veya istek yok.')))),
          Positioned(bottom: 10, left: 12, right: 12, child: Card(color: const Color(0xE6FFFFFF), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7), child: Text('${mapItems.length} sorun/istek • Kampanyalar için Akış → Keşfet ekranını açın.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: kDeepForest))))),
        ]),
      ),
    ]);
  }

  void _openUnitSheet(IssueItem item) {
    final c = _statusColor(item), instEmail = _emailFor(item.institution);
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Container(width: 14, height: 14, decoration: BoxDecoration(color: c, shape: BoxShape.circle)), const SizedBox(width: 8), Expanded(child: Text(_statusLabel(item), style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 13))), Text(item.code, style: TextStyle(color: Colors.grey.shade600, fontSize: 11))]),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(10), border: Border.all(color: kDeepForest)),
            child: Row(children: [
              const CircleAvatar(backgroundColor: kDeepForest, child: Icon(Icons.account_balance, color: Colors.white, size: 20)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('İLGİLİ YETKİLİ BİRİM', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: kDeepForest)),
                Text(item.institution, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kDeepForest)),
                if (instEmail.isNotEmpty) InkWell(onTap: () => _openExternalUrl('mailto:$instEmail'), child: Text(instEmail, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kDeepForest))),
              ])),
            ]),
          ),
          const SizedBox(height: 10),
          Text(_admin ? item.description : sanitizeText(item.description), style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () { Navigator.pop(ctx); _openAudit(item); }, icon: const Icon(Icons.verified_user, size: 16), label: const Text('Denetim'))),
            const SizedBox(width: 8),
            Expanded(child: FilledButton.icon(onPressed: () { Navigator.pop(ctx); setState(() { _focusInst = item.institution; _tab = 2; }); }, icon: const Icon(Icons.account_balance, size: 16), label: const Text('Birimi Aç'))),
          ]),
        ]),
      ),
    );
  }

  Widget _buildInstitutions() {
    final list = List<InstItem>.from(_institutions);
    if (_focusInst != null && !list.any((x) => x.name == _focusInst)) list.insert(0, InstItem(_focusInst!, 'Haritadan Seçilen Birim', '-', 'Takip Ediliyor'));
    if (_focusInst != null) list.sort((a, b) => (a.name == _focusInst ? 0 : 1).compareTo(b.name == _focusInst ? 0 : 1));
    final savedCount = list.where((x) => _emailFor(x.name).isNotEmpty).length;
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 4), child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [Text('Kurumlar (${list.length}) • $savedCount E-posta', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kDeepForest)), FilledButton.icon(onPressed: _addInstDialog, icon: const Icon(Icons.add_business, size: 17), label: const Text('Yetkili Kurum Ekle'))])),
      Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 4), child: Wrap(spacing: 8, runSpacing: 6, children: [FilledButton.tonalIcon(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD1FAE5), foregroundColor: kDeepForest), onPressed: _fetchingAllEmails ? null : _fetchAllInstEmails, icon: const Icon(Icons.cloud_download_outlined, size: 16), label: Text(_fetchingAllEmails ? 'Çekiliyor...' : 'Toplu E-posta Çek')), OutlinedButton.icon(onPressed: _openDirectoryUrlDialog, icon: const Icon(Icons.link, size: 16), label: const Text('Liste URL (JSON)'))])),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.all(12), itemCount: list.length,
          itemBuilder: (_, i) {
            final inst = list[i], focused = _focusInst != null && inst.name == _focusInst;
            final email = _emailFor(inst.name), webUrl = _webUrlFor(inst.name), isBusy = _fetchingInstName == inst.name;
            return Card(
              color: focused ? const Color(0xFFD1FAE5) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: focused ? const BorderSide(color: kDeepForest, width: 2) : BorderSide.none),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const CircleAvatar(backgroundColor: Color(0xFFD1FAE5), child: Icon(Icons.account_balance, color: kDeepForest)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(inst.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)), Text('${inst.area} • Ort: ${inst.avg}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700))])),
                    Chip(backgroundColor: const Color(0xFFE6F9F0), label: Text(inst.rate, style: const TextStyle(fontWeight: FontWeight.bold, color: kDeepForest))),
                  ]),
                  const SizedBox(height: 6),
                  InkWell(onTap: email.isNotEmpty ? () => _openExternalUrl('mailto:$email') : null, child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFA7F3D0))), child: Text(email.isNotEmpty ? email : 'E-posta kayıtlı değil • İnternetten çekin veya düzenleyin.', style: TextStyle(fontSize: 11.5, fontWeight: email.isNotEmpty ? FontWeight.bold : FontWeight.normal, color: email.isNotEmpty ? kDeepForest : Colors.grey.shade700)))),
                  Wrap(spacing: 6, children: [
                    TextButton.icon(onPressed: isBusy ? null : () => _fetchSingleInstEmail(inst.name), icon: const Icon(Icons.travel_explore, size: 15), label: Text(isBusy ? 'Taranıyor...' : 'İnternetten Çek', style: const TextStyle(fontSize: 12))),
                    TextButton.icon(onPressed: () => _openEditInstContactDialog(inst.name), icon: const Icon(Icons.edit_outlined, size: 15), label: const Text('Düzenle', style: TextStyle(fontSize: 12))),
                    if (email.isNotEmpty) TextButton.icon(onPressed: () { Clipboard.setData(ClipboardData(text: email)); _snack('Kopyalandı: $email'); }, icon: const Icon(Icons.copy, size: 15), label: const Text('Kopyala', style: TextStyle(fontSize: 12))),
                    if (webUrl.isNotEmpty) TextButton.icon(onPressed: () => _openExternalUrl(webUrl), icon: const Icon(Icons.open_in_new, size: 15), label: const Text('Site', style: TextStyle(fontSize: 12))),
                  ]),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }

  Future<void> _pickAvatar(ImageSource src) async {
    final f = await ImagePicker().pickImage(source: src, imageQuality: 70, maxWidth: 400);
    if (f == null || !mounted) return;
    setState(() => _regAvatarPath = f.path);
    await _saveAccount();
  }

  Future<void> _saveRegisteredProfile() async {
    final name = _regNameCtrl.text.trim(), phone = _regPhoneCtrl.text.trim();
    final nick = _regNickCtrl.text.trim(), email = _regEmailCtrl.text.trim();
    if (name.length < 3) { _snack('Ad soyad zorunludur.'); return; }
    if (phone.replaceAll(RegExp(r'\D'), '').length < 10) { _snack('Geçerli bir telefon numarası girin (en az 10 rakam).'); return; }
    if (nick.length < 3) { _snack('Kamuda görünecek nick en az 3 karakter olmalıdır.'); return; }
    if (email.isNotEmpty && !isValidEmail(email)) { _snack('Geçerli bir e-posta adresi girin veya boş bırakın.'); return; }
    setState(() { _regName = name; _regPhone = phone; _regNick = nick; _regEmail = email; _accountMode = AccountMode.registered; });
    await _saveAccount();
    _snack('Kayıtlı profil kaydedildi. Kamuda yalnızca "$nick" görünecek.');
  }

  Widget _buildAccount(int pendingCount) {
    final activeColor = _modeColor(_accountMode);
    final hasAv = _accountMode == AccountMode.registered && _regAvatarPath != null && File(_regAvatarPath!).existsSync();
    final leaders = [
      {'name': 'KentGozcusu', 'pts': 145, 'mode': AccountMode.registered},
      {'name': 'ModaSakin', 'pts': 110, 'mode': AccountMode.registered},
      {'name': _currentAlias, 'pts': _myPoints, 'mode': _accountMode},
      {'name': 'Misafir #9104', 'pts': 65, 'mode': AccountMode.guest},
    ]..sort((a, b) => (b['pts'] as int).compareTo(a['pts'] as int));

    return ListView(padding: const EdgeInsets.all(12), children: [
      Card(
        color: kDeepForest,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            CircleAvatar(radius: 22, backgroundColor: const Color(0xFFD1FAE5), backgroundImage: hasAv ? FileImage(File(_regAvatarPath!)) : null, child: hasAv ? null : Icon(Icons.person, color: activeColor, size: 26)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _dot(activeColor, size: 11), const SizedBox(width: 6),
                Flexible(child: Text(_currentAlias, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15), overflow: TextOverflow.ellipsis)),
                if (_admin) ...[const SizedBox(width: 6), Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(4)), child: const Text('YÖNETİCİ', style: TextStyle(fontSize: 9, color: Colors.black, fontWeight: FontWeight.bold)))],
              ]),
              const SizedBox(height: 3),
              Text('${_modeLabel(_accountMode)} • ${rankTitle(_myPoints)}', style: const TextStyle(color: Color(0xFFA7F3D0), fontSize: 12)),
            ])),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Hesap Türü', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kDeepForest)),
        TextButton.icon(
          onPressed: _authBusy ? null : () {
            if (_admin) { setState(() { _admin = false; _district = _gpsDistrict; }); _snack('Yönetici modundan çıkıldı.'); }
            else { _authenticateAdminWithFingerprint(); }
          },
          icon: Icon(_admin ? Icons.lock_open : Icons.fingerprint, size: 18),
          label: Text(_admin ? 'Yönetici Çıkış' : (_authBusy ? 'Okutuluyor...' : 'Parmak İzi'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ]),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: _modeTint(_accountMode), borderRadius: BorderRadius.circular(10), border: Border.all(color: activeColor, width: 1.8)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true, value: _accountMode.name,
            items: [
              DropdownMenuItem(value: 'registered', child: Row(children: [_dot(_modeColor(AccountMode.registered)), const SizedBox(width: 8), const Text('1. Kayıtlı Kullanıcı (Nick ile)', style: TextStyle(fontWeight: FontWeight.w600))])),
              DropdownMenuItem(value: 'guest', child: Row(children: [_dot(_modeColor(AccountMode.guest)), const SizedBox(width: 8), const Text('2. Misafir', style: TextStyle(fontWeight: FontWeight.w600))])),
              DropdownMenuItem(value: 'admin', child: Row(children: [Icon(_admin ? Icons.admin_panel_settings : Icons.fingerprint, size: 17, color: kDeepForest), const SizedBox(width: 8), Text(_admin ? 'Yönetici Modu (Açık • $pendingCount)' : 'Yönetici Girişi (Parmak İzi)', style: const TextStyle(fontWeight: FontWeight.w600, color: kDeepForest))])),
            ],
            onChanged: (v) async {
              if (v == null) return;
              if (v == 'admin') {
                if (_admin) { setState(() { _admin = false; _district = _gpsDistrict; }); _snack('Yönetici modundan çıkıldı.'); }
                else { await _authenticateAdminWithFingerprint(); }
                return;
              }
              setState(() => _accountMode = v == 'registered' ? AccountMode.registered : AccountMode.guest);
              await _saveAccount();
            },
          ),
        ),
      ),
      if (_accountMode == AccountMode.registered)
        Card(
          margin: const EdgeInsets.only(top: 10),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Kayıt Bilgileri', style: TextStyle(fontWeight: FontWeight.bold, color: kDeepForest)),
              const SizedBox(height: 3),
              const Text('Ad soyad, telefon ve e-posta gizlidir; kamuda yalnızca nick ve isteğe bağlı profil resmi görünür.', style: TextStyle(fontSize: 11, color: Colors.black54)),
              const SizedBox(height: 8),
              Row(children: [
                OutlinedButton.icon(onPressed: () => _pickAvatar(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined, size: 16), label: const Text('Resim Yükle (İsteğe Bağlı)')),
                if (_regAvatarPath != null) IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () async { setState(() => _regAvatarPath = null); await _saveAccount(); }),
              ]),
              const SizedBox(height: 8),
              TextField(controller: _regNameCtrl, decoration: const InputDecoration(labelText: 'Adı Soyadı * (Gizli)', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              TextField(controller: _regPhoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Telefon Numarası * (Gizli)', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              TextField(controller: _regNickCtrl, decoration: const InputDecoration(labelText: 'Nick / Takma İsim * (Herkese Açık)', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              TextField(controller: _regEmailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-posta Adresi (İsteğe Bağlı • Gizli)', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 8),
              FilledButton(onPressed: _saveRegisteredProfile, child: const Text('Profili Kaydet')),
            ]),
          ),
        ),
      const SizedBox(height: 12),
      const Text('En Aktif Vatandaş Denetçileri', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kDeepForest)),
      ...leaders.map((u) => ListTile(dense: true, leading: Row(mainAxisSize: MainAxisSize.min, children: [_dot(_modeColor(u['mode'] as AccountMode), size: 10), const SizedBox(width: 6), const Icon(Icons.emoji_events, color: kDeepForest, size: 19)]), title: Text(u['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)), subtitle: Text(rankTitle(u['pts'] as int), style: const TextStyle(fontSize: 11)))),
      const Divider(),
      Card(
        color: const Color(0xFFF0FDF4), margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFF86EFAC))),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [Icon(Icons.language, color: kDeepForest, size: 18), SizedBox(width: 6), Text('Web Portalı Entegrasyonu', style: TextStyle(fontWeight: FontWeight.bold, color: kDeepForest))]),
            const SizedBox(height: 4),
            Text(_siteBaseUrl().isNotEmpty ? '${_siteBaseUrl()}${_lastSiteSync.isNotEmpty ? '\nSon eşitleme: $_lastSiteSync' : ''}' : 'Henüz web sitesi bağlanmadı.', style: TextStyle(fontSize: 11, color: Colors.grey.shade800)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              FilledButton.tonalIcon(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD1FAE5), foregroundColor: kDeepForest, visualDensity: VisualDensity.compact), onPressed: _syncingSite ? null : _syncWithWebsite, icon: const Icon(Icons.cloud_sync_outlined, size: 15), label: Text(_syncingSite ? 'Eşitleniyor...' : 'Siteden Güncelle', style: const TextStyle(fontSize: 12))),
              OutlinedButton.icon(style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact), onPressed: _openSiteSettingsDialog, icon: const Icon(Icons.settings, size: 15), label: const Text('Site Ayarı', style: TextStyle(fontSize: 12))),
              if (_siteBaseUrl().isNotEmpty) OutlinedButton.icon(style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact), onPressed: () => _openExternalUrl(_siteBaseUrl()), icon: const Icon(Icons.open_in_new, size: 15), label: const Text('Siteyi Aç', style: TextStyle(fontSize: 12))),
            ]),
          ]),
        ),
      ),
      Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(10)), child: const Text('Resmi Kurum Bilgilendirmesi: maviGÖZ halkın sesi resmi bir devlet kurumu uygulaması değildir ve herhangi bir kamu kurumunu temsil etmez. Bağımsız vatandaş denetim platformudur.', style: TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.w600))),
      ListTile(
        leading: const Icon(Icons.delete_forever, color: Colors.red),
        title: const Text('Hesabımı Kalıcı Olarak Sil', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
        subtitle: const Text('Ad soyad, telefon, nick, e-posta ve profil resmini sil', style: TextStyle(fontSize: 11)),
        onTap: () => showDialog(context: context, builder: (ctx) => AlertDialog(
          title: const Text('Hesabı Sil'), content: const Text('Kayıtlı tüm profil verileriniz kalıcı olarak silinecektir. Onaylıyor musunuz?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () async { Navigator.pop(ctx); setState(() { _regName = ''; _regPhone = ''; _regNick = ''; _regEmail = ''; _regAvatarPath = null; _regNameCtrl.clear(); _regPhoneCtrl.clear(); _regNickCtrl.clear(); _regEmailCtrl.clear(); _accountMode = AccountMode.guest; }); await _saveAccount(); _snack('Hesap verileriniz temizlendi.'); }, child: const Text('Sil')),
          ],
        )),
      ),
    ]);
  }
}

class CampaignMapPage extends StatefulWidget {
  final String district;
  final LatLng gps;
  final bool isAdmin;
  final List<CampaignItem> campaigns;
  final Future<void> Function() onSave;
  const CampaignMapPage({super.key, required this.district, required this.gps, required this.isAdmin, required this.campaigns, required this.onSave});
  @override
  State<CampaignMapPage> createState() => _CampaignMapPageState();
}

class _CampaignMapPageState extends State<CampaignMapPage> {
  bool _showList = false;
  List<CampaignItem> get _liveCampaigns => widget.campaigns.where((c) => c.isLive && (widget.district == 'Tüm İstanbul' || c.district == widget.district)).toList();
  String _isoDay(DateTime dt) => '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  void _openCampaignDetail(CampaignItem c) {
    showModalBottomSheet(context: context, builder: (ctx) => Padding(
      padding: const EdgeInsets.all(16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 6, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: const Color(0xFFE0F2FE), borderRadius: BorderRadius.circular(8)), child: const Text('İşletme Fırsatı / Sponsorlu', style: TextStyle(fontSize: 11, color: kCampaignBlue, fontWeight: FontWeight.bold))),
          if (c.isExpired) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(8)), child: const Text('Süresi Doldu / Pasif', style: TextStyle(fontSize: 11, color: Colors.red, fontWeight: FontWeight.bold))),
        ]),
        const SizedBox(height: 8),
        Text(c.businessName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kDeepForest)),
        Text(c.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kCampaignBlue)),
        const SizedBox(height: 6), Text(c.description, style: const TextStyle(fontSize: 13)),
        if (c.address != null && c.address!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Adres: ${c.address}', style: const TextStyle(fontSize: 12, color: Colors.black54))),
        const SizedBox(height: 6), Text('Son Geçerlilik: ${c.expiryDate != null ? fmtDay(c.expiryDate!) : 'Belirtilmemiş'} • ${c.district}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kDeepForest)),
        if (widget.isAdmin) ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () async { Navigator.pop(ctx); setState(() => widget.campaigns.removeWhere((x) => x.id == c.id)); await widget.onSave(); }, child: const Text('Sil', style: TextStyle(color: Colors.red)))),
            const SizedBox(width: 8),
            Expanded(child: FilledButton(onPressed: () { Navigator.pop(ctx); _openAdminCampaignForm(existing: c); }, child: const Text('Düzenle'))),
          ]),
        ],
      ]),
    ));
  }

  void _openAdminCampaignForm({CampaignItem? existing}) {
    final bCtrl = TextEditingController(text: existing?.businessName ?? '');
    final tCtrl = TextEditingController(text: existing?.title ?? '');
    final dCtrl = TextEditingController(text: existing?.description ?? '');
    final eCtrl = TextEditingController(text: existing?.expiresAt ?? _isoDay(DateTime.now().add(const Duration(days: 30))));
    final aCtrl = TextEditingController(text: existing?.address ?? '');
    final latCtrl = TextEditingController(text: (existing?.lat ?? widget.gps.latitude).toStringAsFixed(5));
    final lngCtrl = TextEditingController(text: (existing?.lng ?? widget.gps.longitude).toStringAsFixed(5));
    final dist = existing?.district ?? (widget.district == 'Tüm İstanbul' ? 'Arnavutköy' : widget.district);
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(existing == null ? 'Kampanya Ekle' : 'Kampanyayı Düzenle'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: bCtrl, decoration: const InputDecoration(labelText: 'İşletme Adı *', border: OutlineInputBorder(), isDense: true)), const SizedBox(height: 6),
        TextField(controller: tCtrl, decoration: const InputDecoration(labelText: 'Fırsat Başlığı *', border: OutlineInputBorder(), isDense: true)), const SizedBox(height: 6),
        TextField(controller: dCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Açıklama', border: OutlineInputBorder(), isDense: true)), const SizedBox(height: 6),
        TextField(controller: eCtrl, decoration: const InputDecoration(labelText: 'Bitiş Tarihi * (YYYY-AA-GG)', border: OutlineInputBorder(), isDense: true)), const SizedBox(height: 6),
        TextField(controller: aCtrl, decoration: const InputDecoration(labelText: 'Adres', border: OutlineInputBorder(), isDense: true)), const SizedBox(height: 6),
        Row(children: [Expanded(child: TextField(controller: latCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Enlem', border: OutlineInputBorder(), isDense: true))), const SizedBox(width: 6), Expanded(child: TextField(controller: lngCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Boylam', border: OutlineInputBorder(), isDense: true)))]),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
        FilledButton(onPressed: () async {
          final exp = parseExpiry(eCtrl.text.trim());
          if (bCtrl.text.trim().isEmpty || tCtrl.text.trim().isEmpty || exp == null || exp.isBefore(DateTime.now())) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('İşletme, başlık ve bugünden ileri bitiş tarihi zorunludur.')));
            return;
          }
          final item = CampaignItem(id: existing?.id ?? 'cmp_${DateTime.now().millisecondsSinceEpoch}', businessName: bCtrl.text.trim(), title: tCtrl.text.trim(), description: dCtrl.text.trim(), district: dist, expiresAt: eCtrl.text.trim(), lat: double.tryParse(latCtrl.text.trim()) ?? widget.gps.latitude, lng: double.tryParse(lngCtrl.text.trim()) ?? widget.gps.longitude, address: aCtrl.text.trim(), adminApproved: true);
          setState(() { if (existing != null) { final i = widget.campaigns.indexWhere((x) => x.id == existing.id); if (i >= 0) widget.campaigns[i] = item; } else { widget.campaigns.add(item); } });
          await widget.onSave();
          if (ctx.mounted) Navigator.pop(ctx);
        }, child: const Text('Kaydet')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final live = _liveCampaigns, center = live.isNotEmpty ? LatLng(live.first.lat, live.first.lng) : widget.gps;
    final allAdmin = widget.campaigns.where((c) => widget.district == 'Tüm İstanbul' || c.district == widget.district).toList();
    return Scaffold(
      appBar: AppBar(title: Text('Keşfet • ${widget.district}'), actions: [if (widget.isAdmin) IconButton(icon: Icon(_showList ? Icons.map : Icons.list_alt), onPressed: () => setState(() => _showList = !_showList)), if (widget.isAdmin) IconButton(icon: const Icon(Icons.add_business), onPressed: () => _openAdminCampaignForm())]),
      body: Column(children: [
        Container(width: double.infinity, color: const Color(0xFFE0F2FE), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), child: const Text('Yerel işletme kampanyaları • Süresi dolan kampanyalar yayınlanmaz.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: kRequestTeal))),
        Expanded(
          child: _showList && widget.isAdmin
              ? ListView.builder(padding: const EdgeInsets.all(12), itemCount: allAdmin.length, itemBuilder: (_, i) { final c = allAdmin[i]; return Card(child: ListTile(leading: Icon(Icons.local_offer, color: c.isExpired ? Colors.grey : kCampaignBlue), title: Text(c.businessName, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('${c.title}\nBitiş: ${c.expiresAt} ${c.isExpired ? '(Süresi Doldu)' : '(Yayında)'}'), isThreeLine: true, onTap: () => _openCampaignDetail(c))); })
              : Stack(children: [
                  FlutterMap(options: MapOptions(initialCenter: center, initialZoom: widget.district == 'Tüm İstanbul' ? 10.0 : 13.5), children: [TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'org.mavigoz.app'), MarkerLayer(markers: live.map((c) => Marker(point: LatLng(c.lat, c.lng), width: 42, height: 42, child: GestureDetector(onTap: () => _openCampaignDetail(c), child: Container(decoration: BoxDecoration(color: kCampaignBlue, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 5)]), child: const Icon(Icons.local_offer, color: Colors.white, size: 19))))).toList())]),
                  if (live.isEmpty) const Center(child: Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Bu bölgede aktif kampanya yok.')))),
                  Positioned(bottom: 12, left: 12, right: 12, child: Card(color: const Color(0xE6FFFFFF), child: Padding(padding: const EdgeInsets.all(8), child: Text('${live.length} aktif kampanya • Sorunlar için alt menüdeki Harita sekmesini kullanın.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: kDeepForest))))),
                ]),
        ),
      ]),
    );
  }
}

class CreateSheet extends StatefulWidget {
  final String kind, userId, alias, district;
  final String? avatarPath, privateContact;
  final bool isAdmin;
  final LatLng gps;
  final List<InstItem> institutions;
  final VoidCallback onAddInst;
  const CreateSheet({super.key, required this.kind, required this.userId, required this.alias, required this.district, required this.isAdmin, required this.gps, required this.institutions, required this.onAddInst, this.avatarPath, this.privateContact});
  @override
  State<CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends State<CreateSheet> {
  final _desc = TextEditingController(), _picker = ImagePicker();
  final List<Offset> _blurs = [];
  String? _photo, _inst;
  late String _district, _cat;
  LatLng? _latLng, _liveGps;
  double? _gpsAccuracy;
  bool _gpsLoading = false, _legalAccepted = false, _checkingImg = false;
  DateTime? _photoCapturedAt;
  AiImageCheckResult? _imgCheck;
  bool get _isReq => widget.kind == 'request';

  @override
  void initState() { super.initState(); _district = widget.district; _latLng = widget.gps; _cat = _isReq ? 'Park & Yeşil Alan' : 'Altyapı'; _refreshLiveGps(); }
  @override
  void dispose() { _desc.dispose(); super.dispose(); }

  Future<void> _refreshLiveGps() async {
    setState(() => _gpsLoading = true);
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) { if (mounted) setState(() => _gpsLoading = false); return; }
      final pos = await Geolocator.getCurrentPosition();
      final pt = LatLng(pos.latitude, pos.longitude);
      if (mounted) setState(() { _liveGps = pt; _latLng = pt; _gpsAccuracy = pos.accuracy; _gpsLoading = false; });
    } catch (_) { if (mounted) setState(() => _gpsLoading = false); }
  }

  Future<void> _pickVerifiedCameraPhoto() async {
    final f = await _picker.pickImage(source: ImageSource.camera);
    if (f == null || !mounted) return;
    setState(() => _checkingImg = true);
    final res = await inspectImageAuthenticity(f.path);
    if (!mounted) return;
    if (res.blocked) {
      setState(() { _photo = null; _photoCapturedAt = null; _imgCheck = null; _blurs.clear(); _checkingImg = false; });
      showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('Görsel Kabul Edilmedi'), content: Text('Yapay zeka / sentetik içerik izi tespit edildi.\n\n• ${res.findings.join('\n• ')}'), actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam'))]));
      return;
    }
    setState(() { _photo = f.path; _photoCapturedAt = DateTime.now(); _imgCheck = res; _blurs.clear(); _checkingImg = false; });
    if (_liveGps == null) _refreshLiveGps();
  }

  bool get _isGpsMatched => _liveGps != null && _latLng != null && Geolocator.distanceBetween(_liveGps!.latitude, _liveGps!.longitude, _latLng!.latitude, _latLng!.longitude) <= 150;
  String _defaultInst(String c) => c == 'Aydınlatma' ? electricFor(_district) : (c == 'Su / Kanalizasyon' ? 'İSKİ' : (c == 'Doğalgaz' ? 'İGDAŞ' : (c == 'Toplu Ulaşım' ? 'İETT' : '$_district Belediyesi')));

  Widget _dd(String label, String value, List<String> items, ValueChanged<String?>? onChanged) => InputDecorator(
    decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
    child: DropdownButtonHideUnderline(child: DropdownButton<String>(isExpanded: true, isDense: true, value: value, items: items.map((x) => DropdownMenuItem(value: x, child: Text(x, overflow: TextOverflow.ellipsis))).toList(), onChanged: onChanged)),
  );

  @override
  Widget build(BuildContext context) {
    final dists = kDistricts.where((d) => d != 'Tüm İstanbul').toList();
    final cats = _isReq ? ['Park & Yeşil Alan', 'Yaya Geçidi / Trafik', 'Aydınlatma Talebi', 'Bank / Kaldırım', 'Toplu Ulaşım', 'Diğer İstek'] : ['Altyapı', 'Aydınlatma', 'Su / Kanalizasyon', 'Doğalgaz', 'Toplu Ulaşım', 'Çevre / Çöp'];
    final names = widget.institutions.map((e) => e.name).toSet().toList();
    final activeInst = (_inst != null && names.contains(_inst)) ? _inst! : _defaultInst(_cat);
    if (!names.contains(activeInst)) names.insert(0, activeInst);
    final hasLiveCam = _photo != null && _photoCapturedAt != null, matched = _isGpsMatched;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(_isReq ? 'Yeni Kamusal İstek (${widget.alias})' : 'Yeni Sorun Bildir (${widget.alias})', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _isReq ? kRequestTeal : kDeepForest)),
        const SizedBox(height: 6),
        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFF59E0B))), child: const Text('Kaydınız yönetici kontrolü ve gizlilik incelemesinden sonra yayınlanır.', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF78350F)))),
        const SizedBox(height: 8),
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFECFDF5), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF34D399))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Anlık Kamera ve GPS Eşleşmesi (+10 ek puan)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kDeepForest)),
          const Text('Yalnızca uygulama içi kameradan anlık çekim alınır. Yapay zeka izi taşıyan görseller kabul edilmez.', style: TextStyle(fontSize: 11)),
          const SizedBox(height: 4),
          Wrap(spacing: 10, children: [
            Text(hasLiveCam ? '✓ Anlık Kamera Çekildi' : '○ Kamera Bekliyor', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: hasLiveCam ? const Color(0xFF15803D) : Colors.orange.shade800)),
            Text(_gpsLoading ? 'GPS Alınıyor...' : (matched ? '✓ GPS Eşleşti${_gpsAccuracy != null ? ' (±${_gpsAccuracy!.round()} m)' : ''}' : '○ GPS Eşleşmedi'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: matched ? const Color(0xFF15803D) : Colors.orange.shade800)),
          ]),
        ])),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: _checkingImg ? null : _pickVerifiedCameraPhoto, icon: const Icon(Icons.camera_alt), label: Text(_checkingImg ? 'Taranıyor...' : (_photo == null ? (_isReq ? 'Fotoğraf (Ops.)' : 'Anlık Çek') : 'Yeniden Çek')))),
          const SizedBox(width: 6),
          Expanded(child: OutlinedButton.icon(onPressed: _gpsLoading ? null : _refreshLiveGps, icon: const Icon(Icons.my_location), label: const Text('GPS Eşleştir'))),
        ]),
        if (_photo != null) ...[
          const SizedBox(height: 6), const Text('Yüz/plaka gizlemek için fotoğrafa dokunun:', style: TextStyle(fontSize: 11, color: kDeepForest)),
          LayoutBuilder(builder: (_, c) {
            final w = c.maxWidth; const h = 150.0; final maxX = (w - 70.0) > 0 ? w - 70.0 : 0.0;
            return GestureDetector(
              onTapDown: (d) => setState(() => _blurs.add(Offset((d.localPosition.dx / w).clamp(0.0, 1.0), (d.localPosition.dy / h).clamp(0.0, 1.0)))),
              child: Stack(children: [Image.file(File(_photo!), width: w, height: h, fit: BoxFit.cover), ..._blurs.map((pt) => Positioned(left: (pt.dx * w - 35.0).clamp(0.0, maxX), top: (pt.dy * h - 20.0).clamp(0.0, h - 40.0), child: ClipRRect(borderRadius: BorderRadius.circular(6), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16), child: Container(width: 70, height: 40, color: Colors.black12)))))]),
            );
          }),
          if (_imgCheck != null) Container(margin: const EdgeInsets.only(top: 5), padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: _imgCheck!.suspicious ? const Color(0xFFFFFBEB) : const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8), border: Border.all(color: _imgCheck!.suspicious ? Colors.amber.shade700 : const Color(0xFF16A34A))), child: Text(_imgCheck!.suspicious && _imgCheck!.findings.isNotEmpty ? '${_imgCheck!.statusLabel}: ${_imgCheck!.findings.first}' : _imgCheck!.statusLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
        ],
        const SizedBox(height: 8), _dd(widget.isAdmin ? 'İlçe (Yönetici)' : 'İlçe (GPS Kilitli)', _district, dists, widget.isAdmin ? (v) { if (v != null) setState(() { _district = v; _inst = null; }); } : null),
        const SizedBox(height: 8), _dd('Kategori', _cat, cats, (v) { if (v != null) setState(() { _cat = v; _inst = null; }); }),
        const SizedBox(height: 8), Row(children: [Expanded(child: _dd('Yetkili Kurum', activeInst, names, (v) => setState(() => _inst = v))), const SizedBox(width: 6), IconButton.filledTonal(onPressed: () { Navigator.pop(context); widget.onAddInst(); }, icon: const Icon(Icons.add_business))]),
        const SizedBox(height: 8), TextField(controller: _desc, maxLines: 3, decoration: InputDecoration(labelText: _isReq ? 'Kamusal talebinizi yazın' : 'Sorunu nesnel ifadelerle açıklayın', border: const OutlineInputBorder())),
        const SizedBox(height: 8),
        Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFCBD5E1))), child: const Text('Topluluk Kuralları\n• Yalnızca gerçek ve güncel sorun/istekleri paylaşın; yapay zeka ile üretilmiş, montajlanmış veya ekrandan çekilmiş görseller yasaktır.\n• Hakaret, iftira, reklam ve kişi hedef gösterme yasaktır.\n• Kişisel veriler gizlenir; yönetici kontrolünden sonra yayınlanır.\n• Acil durumlarda önce 112 / 186 / 187 hatlarını arayın.', style: TextStyle(fontSize: 11, height: 1.35))),
        const SizedBox(height: 6),
        Container(decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(8), border: Border.all(color: kDeepForest, width: 1.3)), child: CheckboxListTile(value: _legalAccepted, activeColor: kDeepForest, controlAffinity: ListTileControlAffinity.leading, contentPadding: const EdgeInsets.symmetric(horizontal: 6), title: const Text('Topluluk Kurallarını okudum. Paylaştığım içeriğin doğruluğundan ve doğabilecek hukuki sorumluluktan bizzat sorumlu olduğumu, kaydın yönetici kontrolünden sonra yayınlanacağını kabul ediyorum.', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kDeepForest)), onChanged: (v) => setState(() => _legalAccepted = v ?? false))),
        const SizedBox(height: 10),
        FilledButton(onPressed: _legalAccepted ? () {
          if (_desc.text.trim().length < 5) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('En az 5 karakter açıklama girin.'))); return; }
          final now = DateTime.now(), code = makeCode(now);
          Navigator.pop(context, IssueItem(id: now.millisecondsSinceEpoch.toString(), code: code, seal: makeSeal('$code|$_district|${_latLng?.latitude},${_latLng?.longitude}|${now.toIso8601String()}'), reporterId: widget.userId, district: _district, category: _cat, institution: activeInst, description: _desc.text.trim(), alias: widget.alias, avatarPath: widget.avatarPath, privateContact: widget.privateContact, kind: widget.kind, createdAt: now, daysWaiting: 0, status: 'pending_admin', adminApproved: false, confirms: 0, imagePath: _photo, blurZones: List.of(_blurs), lat: _latLng?.latitude, lng: _latLng?.longitude, liveCamera: hasLiveCam, gpsVerified: matched, gpsAccuracy: _gpsAccuracy, legalAccepted: true, imageCheckStatus: _imgCheck?.statusLabel ?? 'Görsel Eklenmedi', imageSuspicious: _imgCheck?.suspicious ?? false, imageFindings: _imgCheck?.findings));
        } : null, child: const Text('Mühürle ve Yönetici Kontrolüne Gönder')),
      ])),
    );
  }
}
// === PARÇA 4/4 SONU ===
// --- DOSYA SONU ---
