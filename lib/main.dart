import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'campaign_page.dart';
import 'core.dart';
import 'create_sheet.dart';
import 'entertainment_page.dart';
import 'legal_compliance.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF042F2E),
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const MaviGozApp());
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
          style: FilledButton.styleFrom(backgroundColor: kDeepForest, foregroundColor: Colors.white),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFFD1FAE5),
          indicatorColor: kDeepForest,
          iconTheme: WidgetStateProperty.resolveWith(
            (s) => IconThemeData(color: s.contains(WidgetState.selected) ? Colors.white : kDeepForest),
          ),
        ),
      ),
      home: const LegalGate(child: MainScreen()),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final String _userId = 'vatandas_01';
  final LocalAuthentication _localAuth = LocalAuthentication();
  final _regNameCtrl = TextEditingController();
  final _regPhoneCtrl = TextEditingController();
  final _regNickCtrl = TextEditingController();
  final _regEmailCtrl = TextEditingController();

  bool _admin = false;
  bool _gpsResolved = false;
  bool _authBusy = false;
  bool _fetchingAllEmails = false;
  bool _syncingSite = false;

  int _tab = 0;
  int _myPoints = 30;
  String _district = 'Arnavutköy';
  String _gpsDistrict = 'Arnavutköy';
  String _filter = 'Tümü';
  String _regName = '';
  String _regPhone = '';
  String _regNick = '';
  String _regEmail = '';
  String _directoryUrl = '';
  String _siteUrl = '';
  String _maviGozEmail = '';
  String _lastSiteSync = '';
  String? _regAvatarPath;
  String? _focusInst;
  String? _fetchingInstName;

  LatLng _gps = const LatLng(41.1856, 28.7412);
  AccountMode _accountMode = AccountMode.guest;

  final Set<String> _hidden = {};
  final Set<String> _blocked = {};
  final Set<String> _confirmed = {};
  final Set<String> _thanked = {};
  final List<InstItem> _customInsts = [];
  Map<String, Map<String, String>> _instContacts = {};

  final List<CampaignItem> _campaigns = [
    CampaignItem(
      id: 'cmp_1',
      businessName: 'Hadımköy Fırın & Kafe',
      title: 'Sabah Kahvesi %20 İndirim',
      description: 'Hafta içi 07:30–11:00 arası filtre kahve ve poğaça menülerinde %20 indirim.',
      district: 'Arnavutköy',
      expiresAt: '2027-01-31',
      lat: 41.1872,
      lng: 28.7448,
      address: 'Merkez Mah. Atatürk Cad. No:18',
    ),
    CampaignItem(
      id: 'cmp_2',
      businessName: 'Yeşilpark Kırtasiye',
      title: 'Okul Defterlerinde 3 Al 2 Öde',
      description: 'Seçili defter ve boya kalemlerinde yerel esnaf fırsatı.',
      district: 'Arnavutköy',
      expiresAt: '2027-02-28',
      lat: 41.1838,
      lng: 28.7365,
      address: 'İstiklal Cad. No:42',
    ),
    CampaignItem(
      id: 'cmp_3',
      businessName: 'Moda Kahvecisi',
      title: '2. İçecek %50 İndirim',
      description: 'Hafta sonu yerel esnaf kampanyası.',
      district: 'Kadıköy',
      expiresAt: '2027-01-25',
      lat: 40.9875,
      lng: 29.0268,
      address: 'Caferağa Mah. Moda Cad.',
    ),
    CampaignItem(
      id: 'cmp_exp',
      businessName: 'Süresi Dolmuş Test Kampanyası',
      title: 'Eski Fırsat (Gizli Kalmalı)',
      description: 'Süresi dolduğu için Keşfet haritasında görünmez.',
      district: 'Arnavutköy',
      expiresAt: '2026-11-30',
      lat: 41.1890,
      lng: 28.7460,
    ),
  ];

  static const _kContactsKey = 'mg_inst_contacts_v2';
  static const _kCustomInstsKey = 'mg_custom_insts_v2';
  static const _kDirUrlKey = 'mg_inst_dir_url_v2';
  static const _kSiteUrlKey = 'mg_site_url_v2';
  static const _kAccountKey = 'mg_account_v2';
  final List<GuidePlace> _guidePlaces = [
    GuidePlace(
      id: 'gp_tpl_gezi',
      category: 'gezi',
      name: 'Örnek Gezilecek Yer (Şablon)',
      description: 'docs/rehber.json dosyasına gerçek park, meydan ve tarihî noktaları eklediğinizde burada görünür.',
      district: 'Arnavutköy',
      lat: 41.1864,
      lng: 28.7426,
      hours: 'Her gün',
      isSample: true,
    ),
    GuidePlace(
      id: 'gp_tpl_avm',
      category: 'avm',
      name: 'Örnek Alışveriş Merkezi (Şablon)',
      description: 'Canlı AVM listesi için Keşfet → Alışveriş Merkezleri haritasını açın.',
      district: 'Arnavutköy',
      lat: 41.1852,
      lng: 28.7460,
      hours: '10:00–22:00',
      isSample: true,
    ),
    GuidePlace(
      id: 'gp_tpl_restoran',
      category: 'restoran',
      name: 'Örnek Restoran (Şablon)',
      description: 'Canlı liste için üstteki "Haritada Ara" butonunu kullanın; kalıcı kayıtları rehber.json ile ekleyin.',
      district: 'Arnavutköy',
      lat: 41.1846,
      lng: 28.7392,
      isSample: true,
    ),
    GuidePlace(
      id: 'gp_tpl_kafe',
      category: 'kafe',
      name: 'Örnek Kafe (Şablon)',
      description: 'Canlı liste için üstteki "Haritada Ara" butonunu kullanın; kalıcı kayıtları rehber.json ile ekleyin.',
      district: 'Arnavutköy',
      lat: 41.1832,
      lng: 28.7438,
      isSample: true,
    ),
    GuidePlace(
      id: 'gp_tpl_otel',
      category: 'otel',
      name: 'Örnek Otel / Konaklama (Şablon)',
      description: 'Canlı liste için üstteki "Haritada Ara" butonunu kullanın; kalıcı kayıtları rehber.json ile ekleyin.',
      district: 'Arnavutköy',
      lat: 41.1881,
      lng: 28.7376,
      isSample: true,
    ),
  ];

  static const _kCampaignsKey = 'mg_campaigns_v2';
  static const _kGuideKey = 'mg_guide_v1';
  static const _kIssuesKey = 'mg_issues_v1';
  static const _kUserStateKey = 'mg_user_state_v1';
  static const _kMaviGozMailKey = 'mg_mavigoz_email_v1';

  bool get _isGuest => !_admin && _accountMode == AccountMode.guest;

  bool _isGuestIssue(IssueItem item) =>
      item.reporterId == 'misafir' ||
      item.alias == 'Misafir' ||
      item.alias.startsWith('Misafir #');

  bool _isGuestAlias(String? alias) =>
      alias == null ||
      alias.trim().isEmpty ||
      alias.trim() == 'Misafir' ||
      alias.trim().startsWith('Misafir #');

  String get _currentAlias {
    if (_accountMode == AccountMode.registered && _regNick.trim().isNotEmpty) {
      return _regNick.trim();
    }
    return 'Misafir';
  }

  String? get _currentPrivateContact {
    if (_accountMode != AccountMode.registered) return null;
    final mail = _regEmail.trim().isNotEmpty ? ' | E-posta: ${_regEmail.trim()}' : '';
    return 'Ad: ${_regName.trim()} | Tel: ${_regPhone.trim()}$mail';
  }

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
      alias: 'Misafir', createdAt: DateTime.now().subtract(const Duration(days: 1)),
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
      resolvedAt: DateTime.now().subtract(const Duration(days: 1)),
      thanksCount: 6,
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

  Map<String, dynamic> _issueToLocalMap(IssueItem item) => {
        'id': item.id,
        'code': item.code,
        'seal': item.seal,
        'reporterId': item.reporterId,
        'district': item.district,
        'category': item.category,
        'institution': item.institution,
        'description': _isGuestIssue(item) ? sanitizeText(item.description) : item.description,
        'alias': _isGuestIssue(item) ? 'Misafir' : item.alias,
        'kind': item.kind,
        'createdAt': item.createdAt.toIso8601String(),
        'daysWaiting': item.daysWaiting,
        'status': item.status,
        'adminApproved': item.adminApproved,
        'pressNotified': item.pressNotified,
        'confirms': item.confirms,
        'imagePath': item.imagePath,
        'imageUrl': item.imageUrl,
        'avatarPath': item.avatarPath,
        'privateContact': item.privateContact,
        'blurZones': item.blurZones.map((pt) => {'dx': pt.dx, 'dy': pt.dy}).toList(),
        'lat': item.lat,
        'lng': item.lng,
        'gpsAccuracy': item.gpsAccuracy,
        'liveCamera': item.liveCamera,
        'gpsVerified': item.gpsVerified,
        'legalAccepted': item.legalAccepted,
        'imageSuspicious': item.imageSuspicious,
        'imageCheckStatus': item.imageCheckStatus,
        'imageFindings': item.imageFindings,
        'resolvedImagePath': item.resolvedImagePath,
        'resolvedImageUrl': item.resolvedImageUrl,
        'resolvedAt': item.resolvedAt?.toIso8601String(),
        'resolvedPending': item.resolvedPending,
        'resolvedByAlias': item.resolvedByAlias,
        'resolvedGpsVerified': item.resolvedGpsVerified,
        'resolvedImageCheckStatus': item.resolvedImageCheckStatus,
        'resolvedImageFindings': item.resolvedImageFindings,
        'resolvedNote': item.resolvedNote,
        'thanksCount': item.thanksCount,
      };

  IssueItem? _issueFromLocalMap(Map m) {
    final code = m['code']?.toString().trim() ?? '';
    final id = m['id']?.toString().trim() ?? code;
    final desc = m['description']?.toString().trim() ?? '';
    if (code.isEmpty || desc.isEmpty) return null;
    final dist = m['district']?.toString().trim() ?? 'Arnavutköy';
    final created = DateTime.tryParse(m['createdAt']?.toString() ?? '') ?? DateTime.now();
    const allowed = {'pending_admin', 'pending_community', 'open', 'in_progress', 'resolved'};
    final stRaw = m['status']?.toString().trim() ?? 'pending_community';
    final status = allowed.contains(stRaw) ? stRaw : 'pending_community';
    final calcDays = DateTime.now().difference(created).inDays;
    final savedDays = m['daysWaiting'] is num ? (m['daysWaiting'] as num).toInt() : 0;
    final days = status == 'resolved' ? 0 : (calcDays > savedDays ? calcDays : savedDays);

    final blurs = <Offset>[];
    if (m['blurZones'] is List) {
      for (final b in (m['blurZones'] as List)) {
        if (b is Map) {
          final dx = parseCoord(b['dx']);
          final dy = parseCoord(b['dy']);
          if (dx != null && dy != null) blurs.add(Offset(dx, dy));
        }
      }
    }

    final imgFindings = <String>[];
    if (m['imageFindings'] is List) {
      for (final f in (m['imageFindings'] as List)) {
        if (f != null) imgFindings.add(f.toString());
      }
    }
    final resFindings = <String>[];
    if (m['resolvedImageFindings'] is List) {
      for (final f in (m['resolvedImageFindings'] as List)) {
        if (f != null) resFindings.add(f.toString());
      }
    }

    return IssueItem(
      id: id,
      code: code,
      seal: (m['seal']?.toString().trim().isNotEmpty == true)
          ? m['seal'].toString().trim()
          : makeSeal('$code|$dist|${created.toIso8601String()}'),
      reporterId: m['reporterId']?.toString() ?? 'ornek',
      district: dist,
      category: m['category']?.toString().trim() ?? 'Altyapı',
      institution: m['institution']?.toString().trim() ?? '$dist Belediyesi',
      description: desc,
      alias: (m['alias']?.toString().trim() ?? '').startsWith('Misafir #') || (m['alias']?.toString().trim() ?? '').isEmpty ? 'Misafir' : m['alias']!.toString().trim(),
      kind: m['kind']?.toString() == 'request' ? 'request' : 'issue',
      createdAt: created,
      daysWaiting: days < 0 ? 0 : days,
      status: status,
      adminApproved: m['adminApproved'] == true,
      pressNotified: m['pressNotified'] == true || days >= 7,
      confirms: m['confirms'] is num ? (m['confirms'] as num).toInt() : 0,
      imagePath: m['imagePath']?.toString(),
      imageUrl: m['imageUrl']?.toString(),
      avatarPath: m['avatarPath']?.toString(),
      privateContact: m['privateContact']?.toString(),
      blurZones: blurs,
      lat: parseCoord(m['lat']),
      lng: parseCoord(m['lng']),
      gpsAccuracy: parseCoord(m['gpsAccuracy']),
      liveCamera: m['liveCamera'] == true,
      gpsVerified: m['gpsVerified'] == true,
      legalAccepted: m['legalAccepted'] != false,
      imageSuspicious: m['imageSuspicious'] == true,
      imageCheckStatus: m['imageCheckStatus']?.toString() ?? 'Görsel Eklenmedi',
      imageFindings: imgFindings,
      resolvedImagePath: m['resolvedImagePath']?.toString(),
      resolvedImageUrl: m['resolvedImageUrl']?.toString(),
      resolvedAt: DateTime.tryParse(m['resolvedAt']?.toString() ?? ''),
      resolvedPending: m['resolvedPending'] == true,
      resolvedByAlias: m['resolvedByAlias']?.toString(),
      resolvedGpsVerified: m['resolvedGpsVerified'] == true,
      resolvedImageCheckStatus: m['resolvedImageCheckStatus']?.toString() ?? '',
      resolvedImageFindings: resFindings,
      resolvedNote: m['resolvedNote']?.toString(),
      thanksCount: m['thanksCount'] is num ? (m['thanksCount'] as num).toInt() : 0,
    );
  }

  Map<String, dynamic> _issueToPublicMap(IssueItem item) {
    final safeDesc = sanitizeText(item.description);
    final rawResNote = item.resolvedNote?.trim() ?? '';
    final out = <String, dynamic>{
      'id': item.id,
      'code': item.code,
      'seal': item.seal,
      'kind': item.kind,
      'district': item.district,
      'category': item.category,
      'institution': item.institution,
      'description': safeDesc,
      'alias': _isGuestIssue(item) ? 'Misafir' : item.alias,
      'createdAt': item.createdAt.toIso8601String(),
      'daysWaiting': item.daysWaiting,
      'status': item.status,
      'adminApproved': item.adminApproved,
      'confirms': item.confirms,
      'pressNotified': item.pressNotified,
      'legalAccepted': item.legalAccepted,
      'thanksCount': item.thanksCount,
      'evidence': {
        'liveCamera': item.liveCamera,
        'gpsMatched': item.gpsVerified,
        if (item.gpsAccuracy != null) 'gpsAccuracyMeters': item.gpsAccuracy,
      },
    };
    if (item.lat != null && item.lng != null) {
      out['lat'] = item.lat;
      out['lng'] = item.lng;
    }
    final imgUrl = item.imageUrl?.trim() ?? '';
    if (imgUrl.startsWith('http')) out['imageUrl'] = imgUrl;
    final resImgUrl = item.resolvedImageUrl?.trim() ?? '';
    if (resImgUrl.startsWith('http')) out['resolvedImageUrl'] = resImgUrl;
    if (item.resolvedAt != null) out['resolvedAt'] = item.resolvedAt!.toIso8601String();
    if (rawResNote.isNotEmpty) out['resolvedNote'] = sanitizeText(rawResNote);
    return out;
  }

  Future<void> _saveIssues() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kIssuesKey,
        jsonEncode(_issues.map(_issueToLocalMap).toList()),
      );
    } catch (_) {}
  }

  Future<void> _saveUserState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_isGuest) {
        return;
      }
      await prefs.setString(
        _kUserStateKey,
        jsonEncode({
          'points': _myPoints,
          'confirmed': _confirmed.toList(),
          'thanked': _thanked.toList(),
          'hidden': _hidden.toList(),
          'blocked': _blocked.toList(),
        }),
      );
    } catch (_) {}
  }

  void _exportApprovedPublicJson() {
    final approved = _issues.where((e) => e.adminApproved && !e.resolvedPending).toList();
    if (approved.isEmpty) {
      _snack('Dışa aktarılacak onaylı kayıt yok.');
      return;
    }
    final jsonText = const JsonEncoder.withIndent('  ')
        .convert(approved.map(_issueToPublicMap).toList());
    Clipboard.setData(ClipboardData(text: jsonText));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Anonim JSON Kopyalandı'),
        content: Text(
          '${approved.length} onaylı kayıt panoya kopyalandı.\n\n'
          '• Ad-soyad, telefon, e-posta, yerel fotoğraf yolları ve ham yönetici bulguları dahil edilmedi.\n'
          '• Açıklamalar ve çözüm notları T.C./telefon/plaka/isim maskelemesinden geçirildi.\n'
          '• Misafir bildirimlerinde kimlik, takip kodu veya kişisel veri yoktur; yalnızca "Misafir" olarak aktarılır.\n\n'
          'Bu metni web deponuzdaki docs/bildirimler.json dosyasına yapıştırıp kaydedebilirsiniz.',
          style: const TextStyle(fontSize: 12.5, height: 1.35),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam')),
        ],
      ),
    );
  }

  Future<void> _loadAllPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawContacts = prefs.getString(_kContactsKey);
      final rawCustom = prefs.getString(_kCustomInstsKey);
      final rawAcc = prefs.getString(_kAccountKey);
      final rawCmp = prefs.getString(_kCampaignsKey);
      final rawGuide = prefs.getString(_kGuideKey);
      final rawIssues = prefs.getString(_kIssuesKey);
      final rawUserState = prefs.getString(_kUserStateKey);
      final dirUrl = prefs.getString(_kDirUrlKey) ?? '';
      final siteUrl = prefs.getString(_kSiteUrlKey) ?? '';
      final maviGozEmail = prefs.getString(_kMaviGozMailKey) ?? '';

      final loadedContacts = <String, Map<String, String>>{};
      if (rawContacts != null && rawContacts.isNotEmpty) {
        final decoded = jsonDecode(rawContacts);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            if (v is Map) {
              loadedContacts[k.toString()] = v.map((mk, mv) => MapEntry(mk.toString(), mv?.toString() ?? ''));
            }
          });
        }
      }

      final loadedCustom = <InstItem>[];
      if (rawCustom != null && rawCustom.isNotEmpty) {
        final decoded = jsonDecode(rawCustom);
        if (decoded is List) {
          for (final x in decoded) {
            if (x is! Map) continue;
            final n = x['name']?.toString().trim() ?? '';
            if (n.isEmpty) continue;
            loadedCustom.add(InstItem(
              n,
              x['area']?.toString() ?? 'Kamu Hizmeti',
              x['rate']?.toString() ?? 'Yeni',
              x['avg']?.toString() ?? 'Takip Başladı',
            ));
          }
        }
      }

      final loadedCampaigns = <CampaignItem>[];
      if (rawCmp != null && rawCmp.isNotEmpty) {
        final decoded = jsonDecode(rawCmp);
        if (decoded is List) {
          for (final x in decoded) {
            if (x is! Map) continue;
            final c = CampaignItem.fromMap(x);
            if (c.businessName.isNotEmpty && c.title.isNotEmpty) {
              loadedCampaigns.add(c);
            }
          }
        }
      }

      final loadedGuide = <GuidePlace>[];
      if (rawGuide != null && rawGuide.isNotEmpty) {
        final decoded = jsonDecode(rawGuide);
        if (decoded is List) {
          for (final x in decoded) {
            if (x is! Map) continue;
            final g = GuidePlace.fromMap(x);
            if (g.name.isNotEmpty) loadedGuide.add(g);
          }
        }
      }

      final loadedIssues = <IssueItem>[];
      if (rawIssues != null && rawIssues.isNotEmpty) {
        final decoded = jsonDecode(rawIssues);
        if (decoded is List) {
          for (final x in decoded) {
            if (x is! Map) continue;
            final item = _issueFromLocalMap(x);
            if (item != null) loadedIssues.add(item);
          }
        }
      }

      int? loadedPoints;
      final loadedConfirmed = <String>[];
      final loadedThanked = <String>[];
      final loadedHidden = <String>[];
      final loadedBlocked = <String>[];
      if (rawUserState != null && rawUserState.isNotEmpty) {
        final decoded = jsonDecode(rawUserState);
        if (decoded is Map) {
          if (decoded['points'] is num) loadedPoints = (decoded['points'] as num).toInt();
          if (decoded['confirmed'] is List) {
            for (final v in (decoded['confirmed'] as List)) {
              if (v != null) loadedConfirmed.add(v.toString());
            }
          }
          if (decoded['thanked'] is List) {
            for (final v in (decoded['thanked'] as List)) {
              if (v != null) loadedThanked.add(v.toString());
            }
          }
          if (decoded['hidden'] is List) {
            for (final v in (decoded['hidden'] as List)) {
              if (v != null) loadedHidden.add(v.toString());
            }
          }
          if (decoded['blocked'] is List) {
            for (final v in (decoded['blocked'] as List)) {
              if (v != null) loadedBlocked.add(v.toString());
            }
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _instContacts = loadedContacts;
        _directoryUrl = dirUrl;
        _siteUrl = siteUrl;
        _maviGozEmail = maviGozEmail;
        if (loadedCustom.isNotEmpty) {
          _customInsts.clear();
          _customInsts.addAll(loadedCustom);
        }
        if (loadedCampaigns.isNotEmpty) {
          _campaigns.clear();
          _campaigns.addAll(loadedCampaigns);
        }
        if (loadedGuide.isNotEmpty) {
          _guidePlaces.clear();
          _guidePlaces.addAll(loadedGuide);
        }
        if (loadedIssues.isNotEmpty) {
          _issues.clear();
          _issues.addAll(loadedIssues);
        }
        if (loadedPoints != null) _myPoints = loadedPoints!;
        if (loadedConfirmed.isNotEmpty) {
          _confirmed.clear();
          _confirmed.addAll(loadedConfirmed);
        }
        if (loadedThanked.isNotEmpty) {
          _thanked.clear();
          _thanked.addAll(loadedThanked);
        }
        if (loadedHidden.isNotEmpty) {
          _hidden.clear();
          _hidden.addAll(loadedHidden);
        }
        if (loadedBlocked.isNotEmpty) {
          _blocked.clear();
          _blocked.addAll(loadedBlocked);
        }
        if (rawAcc != null && rawAcc.isNotEmpty) {
          final a = jsonDecode(rawAcc);
          if (a is Map) {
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
        }
      });
    } catch (_) {}
  }

  Future<void> _saveAccount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_accountMode == AccountMode.guest &&
          _regName.isEmpty &&
          _regPhone.isEmpty &&
          _regNick.isEmpty &&
          _regEmail.isEmpty &&
          _regAvatarPath == null) {
        await prefs.remove(_kAccountKey);
        return;
      }
      await prefs.setString(_kAccountKey, jsonEncode({
        'mode': _accountMode.name,
        'name': _regName,
        'phone': _regPhone,
        'nick': _regNick,
        'email': _regEmail,
        'avatar': _regAvatarPath,
      }));
    } catch (_) {}
  }

  Future<void> _saveCampaigns() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCampaignsKey, jsonEncode(_campaigns.map((c) => c.toJson()).toList()));
    } catch (_) {}
  }

  Future<void> _saveGuidePlaces() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kGuideKey, jsonEncode(_guidePlaces.map((g) => g.toJson()).toList()));
    } catch (_) {}
  }

  Future<void> _saveInstContacts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kContactsKey, jsonEncode(_instContacts));
      await prefs.setString(_kDirUrlKey, _directoryUrl);
      await prefs.setString(
        _kCustomInstsKey,
        jsonEncode(_customInsts.map((x) => {'name': x.name, 'area': x.area, 'rate': x.rate, 'avg': x.avg}).toList()),
      );
    } catch (_) {}
  }

  Future<void> _saveMaviGozEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final clean = _maviGozEmail.trim().toLowerCase();
      if (clean.isEmpty) {
        await prefs.remove(_kMaviGozMailKey);
      } else {
        await prefs.setString(_kMaviGozMailKey, clean);
      }
    } catch (_) {}
  }

  void _openMaviGozEmailDialog() {
    if (!_admin) return;
    final ctrl = TextEditingController(text: _maviGozEmail);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('maviGÖZ İletim E-posta Adresi'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'maviGÖZ E-posta',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () async {
              final raw = ctrl.text.trim().toLowerCase();
              if (raw.isNotEmpty && !isValidEmail(raw)) {
                _snack('Geçerli bir e-posta adresi girin.');
                return;
              }
              setState(() => _maviGozEmail = raw);
              await _saveMaviGozEmail();
              if (ctx.mounted) Navigator.pop(ctx);
              _snack('Kaydedildi.');
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  Future<void> _detectGpsAndDistrict() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) _snack('Cihaz konumu (GPS) kapalı. Bölge tespiti için konumu açın.');
        return;
      }
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
        if (mounted) _snack('Konum izni kapalı. Bölge tespiti için GPS iznini açın.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      var found = nearestDistrict(pos.latitude, pos.longitude);
      final geoUri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=${pos.latitude}&lon=${pos.longitude}&accept-language=tr',
      );
      final body = await _httpGetBody(geoUri);
      if (body != null) {
        final j = jsonDecode(body);
        if (j is Map && j['address'] is Map) {
          final addr = j['address'] as Map;
          final candidates = [
            addr['town'],
            addr['city_district'],
            addr['county'],
            addr['suburb'],
            addr['district'],
          ].map((e) => e?.toString().toLowerCase() ?? '').toList();
          for (final d in kDistricts.where((x) => x != 'Tüm İstanbul')) {
            if (candidates.any((c) => c.contains(d.toLowerCase()))) {
              found = d;
              break;
            }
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
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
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
        _snack('Cihazda kayıtlı parmak izi yok. Telefon Ayarlarından parmak izi ekleyin.');
      } else if (e.code == 'LockedOut' || e.code == 'PermanentlyLockedOut') {
        _snack('Çok fazla hatalı deneme yapıldı. Önce ekran kilidini açıp tekrar deneyin.');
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
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (_, sc) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('Yönetici Bölge Seçimi (39 İlçe)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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
          ],
        ),
      ),
    );
  }

  void _showShieldInfo() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('maviGÖZ • Gizlilik & Güvenlik'),
        content: const SingleChildScrollView(
          child: Text(
            '• Bağımsızlık: maviGÖZ halkın sesi resmi bir devlet kurumu uygulaması değildir ve herhangi bir kamu kurumunu temsil etmez.\n\n'
            '• KVKK & Gizlilik: Kayıtlı kullanıcıların ad soyad, telefon ve e-posta bilgileri gizli tutulur; kamuda yalnızca nick görünür. Açık metinlerde T.C., telefon, plaka ve özel isimler maskelenir.\n\n'
            '• Kayıt Kuralları: Bildirim başına tek anlık fotoğraf alınır; istekler en fazla 200 karakterdir. Aynı konum/kategoride benzer kayıtlar mükerrer uyarısıyla yönlendirilir.\n\n'
            '• Çözüm & Teşekkür: Çözülen sorunlarda tek sonrası fotoğrafı yönetici kontrolüyle yayınlanır ve Topluluk Teşekkür Rozeti açılır.\n\n'
            '• Misafir Kullanımı: Misafirler için kayıt, profil, takip kodu, kişisel bilgi, puan ve e-posta yoktur. Kamusal sorun bildirimi ve istek gönderilebilir; yönetici onayından sonra yayınlanır.\n\n'
            '• Cihaz Kaydı & Yedek: Yeni kayıtlarınız ve puanlarınız cihaz hafızasında tutulur. Yöneticinin web için kopyaladığı anonim JSON dosyasında kişisel iletişim verileri yer almaz.\n\n'
            '• Yönetici Girişi & Kanıt: Yönetici modu şifre yerine cihazın parmak izi okuyucusuyla açılır. Ekrandaki doğrulama özeti teknik kayıt takibidir; resmi zaman damgası değildir.',
            style: TextStyle(fontSize: 12.5, height: 1.4),
          ),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam'))],
      ),
    );
  }

  List<IssueItem> get _visibleIssues {
    return _issues.where((e) {
      if (_hidden.contains(e.id) || _blocked.contains(e.alias)) return false;
      if (!_admin && !e.adminApproved) return false;
      if (_district != 'Tüm İstanbul' && e.district != _district) return false;
      if (_filter == 'Yönetici Onayı') return !e.adminApproved || e.resolvedPending;
      if (_filter == 'Cevapsız (7+ Gün)') return e.kind == 'issue' && e.status == 'open';
      if (_filter == 'İşlemde') return e.status == 'in_progress';
      if (_filter == 'Onay Bekleyen') return e.status == 'pending_community';
      if (_filter == 'İstekler') return e.kind == 'request';
      if (_filter == 'Çözümlenen') return e.status == 'resolved';
      return true;
    }).toList();
  }

  void _confirmIssue(IssueItem item) {
    if (_isGuest) {
      _snack('Misafir modunda onay ve puan yoktur; sorun ve istek bildirebilirsiniz.');
      return;
    }
    if (_confirmed.contains(item.id)) {
      _snack('Her kullanıcı 1 kez onay verebilir.');
      return;
    }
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
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _confirmed.add(item.id);
                item.confirms++;
                _myPoints += 5;
                if (!isReq && item.status == 'pending_community' && item.confirms >= 3) {
                  item.status = 'open';
                }
              });
              _saveIssues();
              _saveUserState();
              _snack('Onay eklendi (+5 puan).');
            },
            child: const Text('Onaylıyorum'),
          ),
        ],
      ),
    );
  }

  void _thankResolved(IssueItem item) {
    if (_isGuest) {
      _snack('Misafir modunda teşekkür ve puan yoktur.');
      return;
    }
    if (_thanked.contains(item.id)) {
      _snack('Bu çözüm için zaten teşekkür ettiniz.');
      return;
    }
    setState(() {
      _thanked.add(item.id);
      item.thanksCount++;
      _myPoints += 2;
    });
    _saveIssues();
    _saveUserState();
    _snack('Topluluk teşekkürü eklendi (+2 puan).');
  }

  Future<void> _openResolutionSheet(IssueItem item) async {
    if (_isGuest) {
      _snack('Misafir modunda çözüm fotoğrafı gönderilemez; sorun ve istek bildirebilirsiniz.');
      return;
    }
    final res = await showModalBottomSheet<ResolutionSubmission>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ResolutionSheet(item: item, isAdmin: _admin),
    );
    if (res == null) return;
    setState(() {
      item.resolvedImagePath = res.imagePath;
      item.resolvedGpsVerified = res.gpsVerified;
      item.resolvedImageCheckStatus = res.imageCheckStatus;
      item.resolvedImageFindings = List<String>.from(res.imageFindings);
      item.resolvedNote = res.note;
      item.resolvedByAlias = _currentAlias;
      if (_admin) {
        item.status = 'resolved';
        item.resolvedPending = false;
        item.resolvedAt = DateTime.now();
      } else {
        item.resolvedPending = true;
      }
    });
    _saveIssues();
    _snack(_admin
        ? '${item.code} çözüm fotoğrafıyla kapatıldı. Topluluk Teşekkür Rozeti aktif.'
        : 'Çözüm fotoğrafı yönetici kontrolüne gönderildi.');
  }

  Future<void> _approveByAdmin(IssueItem item) async {
    final isGuestItem = _isGuestIssue(item);
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.kind == 'request' ? 'Kamusal İstek Doğrulaması' : 'Kamusal Sorun Doğrulaması'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.code} • ${item.district}${isGuestItem ? ' • Misafir Bildirimi' : ''}',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: kDeepForest),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Text(
                  sanitizeText(item.description),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.kind == 'request'
                    ? 'Bu kayıt kişisel bilgi içermeyen gerçek bir kamusal istek mi? Yalnızca kamusal içerikler onaylanıp yayınlanmalıdır.'
                    : 'Bu bildirim kişisel bilgi içermeyen gerçek bir kamusal sorun mu? Yalnızca kamusal içerikler onaylanıp yayınlanmalıdır.',
                style: const TextStyle(fontSize: 12, height: 1.35),
              ),
              if (isGuestItem)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Misafir bildirimi olduğu için kayıt, e-posta ve puan verilmez; sadece yayınlanır.',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF9A3412)),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 'cancel'), child: const Text('Vazgeç')),
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, 'reject'),
            child: const Text('Reddet', style: TextStyle(color: Colors.red)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'approve'),
            child: const Text('Onayla ve Yayınla'),
          ),
        ],
      ),
    );
    if (!mounted || action == null || action == 'cancel') return;
    if (action == 'reject') {
      setState(() => _issues.removeWhere((x) => x.id == item.id));
      _saveIssues();
      _snack('${item.code} kamusal sorun kapsamında görülmedi ve reddedildi.');
      return;
    }
    final bonus = (!isGuestItem && item.liveCamera && item.gpsVerified && !item.imageSuspicious) ? 10 : 0;
    final award = (!isGuestItem && item.reporterId == _userId) ? 25 + bonus : 0;
    setState(() {
      item.adminApproved = true;
      item.status = 'pending_community';
      if (award > 0) _myPoints += award;
    });
    _saveIssues();
    if (!isGuestItem) _saveUserState();
    _snack(
      isGuestItem
          ? '${item.code} yayınlandı (Misafir — puan verilmez).'
          : 'Yönetici onayından geçti ve yayına alındı${award > 0 ? ' (+$award puan${bonus > 0 ? ', Anlık Kamera + GPS bonusu dahil' : ''})' : ''}.',
    );
  }

  void _approveResolutionByAdmin(IssueItem item) {
    setState(() {
      item.status = 'resolved';
      item.resolvedPending = false;
      item.resolvedAt = DateTime.now();
      if (!_isGuestAlias(item.resolvedByAlias) && item.resolvedByAlias == _currentAlias) _myPoints += 15;
    });
    _saveIssues();
    _saveUserState();
    _snack('${item.code} çözüldü olarak onaylandı. Topluluk Teşekkür Rozeti açıldı.');
  }

  void _rejectResolutionByAdmin(IssueItem item) {
    setState(() {
      item.resolvedImagePath = null;
      item.resolvedImageUrl = null;
      item.resolvedPending = false;
      item.resolvedByAlias = null;
      item.resolvedGpsVerified = false;
      item.resolvedImageCheckStatus = '';
      item.resolvedImageFindings = [];
      item.resolvedNote = null;
    });
    _saveIssues();
    _snack('Çözüm fotoğrafı reddedildi, kayıt önceki durumunda kaldı.');
  }

  void _openAudit(IssueItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Denetim Dosyası • ${item.code}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kDeepForest)),
              const Divider(),
              Text('Tür: ${item.kind == 'request' ? 'Kamusal İstek / Öneri' : 'Sorun Bildirimi'}', style: const TextStyle(fontSize: 12)),
              Text('Kayıt Doğrulama Özeti: ${item.seal}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              Text('Tarih Bilgisi: ${fmtDate(item.createdAt)}', style: const TextStyle(fontSize: 12)),
              Text('Bildiren (Açık Nick): ${item.alias}', style: const TextStyle(fontSize: 12)),
              if (_admin && item.privateContact != null)
                Text(
                  'Özel İletişim (Yalnızca Yönetici): ${item.privateContact}',
                  style: TextStyle(fontSize: 11.5, color: Colors.brown.shade900, fontWeight: FontWeight.w600),
                ),
              Text('Kurum / İlçe: ${item.institution} (${item.district})', style: const TextStyle(fontSize: 12)),
              Text('KVKK Gizlilik: Kişisel veriler ve ${item.blurZones.length} görsel alan korumalı', style: const TextStyle(fontSize: 12)),
              Text(
                'Kanıt Durumu: ${item.liveCamera ? 'Anlık Kamera' : 'Görsel Yok/Diğer'} • ${item.gpsVerified ? 'GPS Eşleşti${item.gpsAccuracy != null ? ' (±${item.gpsAccuracy!.round()} m)' : ''}' : 'GPS Eşleşmedi'}',
                style: const TextStyle(fontSize: 12),
              ),
              Text('Sorumluluk Onayı: ${item.legalAccepted ? 'Doğruluk ve hukuki sorumluluk onaylandı' : 'Belirtilmedi'}', style: const TextStyle(fontSize: 12)),
              Text(
                'Görsel Gerçeklik Kontrolü: ${item.imageCheckStatus}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: item.imageSuspicious ? Colors.orange.shade900 : kDeepForest),
              ),
              if (item.resolvedAt != null)
                Text('Çözüm Tarihi: ${fmtDate(item.resolvedAt!)} • Topluluk Teşekkürü: ${item.thanksCount}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF15803D))),
              if (item.resolvedNote != null && item.resolvedNote!.isNotEmpty)
                Text('Çözüm Notu: ${item.resolvedNote}', style: const TextStyle(fontSize: 12)),
              if (_admin && item.imageFindings.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('Bulgu: ${item.imageFindings.join(' • ')}', style: const TextStyle(fontSize: 11, color: Colors.red)),
                ),
              const SizedBox(height: 10),
              if (!_isGuest && item.adminApproved)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(ctx);
                                _openInstitutionEmailDraft(item);
                              },
                              icon: const Icon(Icons.mail_outline, size: 16),
                              label: const Text('E-posta Taslağı', overflow: TextOverflow.ellipsis),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(ctx);
                                _copyInstitutionMessage(item);
                              },
                              icon: const Icon(Icons.copy, size: 16),
                              label: const Text('Metni Kopyala', overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          'Açılacak seçenekte kendi kayıtlı bilgilerinizi açık rızayla ekleyebilir, alt notta uygulamadan gittiği ve resmi olmadığı belirtilir.',
                          style: TextStyle(fontSize: 10.5, color: Colors.grey.shade700),
                        ),
                      ),
                    ],
                  ),
                )
              else if (_isGuest)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all