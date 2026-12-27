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
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kayıtlı kullanıcıların taslağı önce sizin kontrolünüze gönderebileceği maviGÖZ adresini girin. '
              'APK içine şifre konmaz; gelen iletileri kontrol edip ilgili kuruma siz iletirsiniz.\n\n'
              'Tüm kullanıcı telefonlarına otomatik dağılması için kurum_mailleri.json içine "_mavigoz_email" alanını da ekleyebilirsiniz.',
              style: TextStyle(fontSize: 11.5, height: 1.35),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'maviGÖZ E-posta (boş bırakırsanız kapanır)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () async {
              final raw = ctrl.text.trim().toLowerCase();
              if (raw.isNotEmpty && !isValidEmail(raw)) {
                _snack('Geçerli bir e-posta adresi girin veya boş bırakın.');
                return;
              }
              setState(() => _maviGozEmail = raw);
              await _saveMaviGozEmail();
              if (ctx.mounted) Navigator.pop(ctx);
              _snack(raw.isEmpty
                  ? 'maviGÖZ iletim adresi kaldırıldı; sadece doğrudan taslak açık kalır.'
                  : 'maviGÖZ iletim adresi kaydedildi: $raw');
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
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDBA74)),
                  ),
                  child: const Text(
                    'Misafir modunda sadece yayınlanan kamusal sorun ve istekler görüntülenir; kayıt, kişisel bilgi, puan ve e-posta yoktur.',
                    style: TextStyle(fontSize: 11, color: Color(0xFF9A3412), fontWeight: FontWeight.w600),
                  ),
                ),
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
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() => _issues.removeWhere((x) => x.id == item.id));
                          _saveIssues();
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
                  ],
                )
              else if (_admin && item.resolvedPending)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _rejectResolutionByAdmin(item);
                        },
                        child: const Text('Çözümü Reddet', style: TextStyle(color: Colors.red)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _approveResolutionByAdmin(item);
                        },
                        child: const Text('Çözüldü Onayla'),
                      ),
                    ),
                  ],
                )
              else if (_admin && item.adminApproved)
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('İşlemde'),
                      onPressed: () {
                        setState(() => item.status = 'in_progress');
                        _saveIssues();
                        Navigator.pop(ctx);
                      },
                    ),
                    ActionChip(
                      label: const Text('Çözüldü Fotoğrafı Ekle'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openResolutionSheet(item);
                      },
                    ),
                    ActionChip(
                      label: const Text('Çözümlendi'),
                      onPressed: () {
                        setState(() {
                          item.status = 'resolved';
                          item.resolvedAt ??= DateTime.now();
                        });
                        _saveIssues();
                        Navigator.pop(ctx);
                      },
                    ),
                    if (item.kind == 'issue')
                      ActionChip(
                        label: const Text('Cevapsız'),
                        onPressed: () {
                          setState(() => item.status = 'open');
                          _saveIssues();
                          Navigator.pop(ctx);
                        },
                      ),
                  ],
                )
              else ...[
                if (!_isGuest && item.adminApproved && item.status != 'resolved' && !item.resolvedPending)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openResolutionSheet(item);
                      },
                      icon: const Icon(Icons.add_a_photo_outlined, size: 16),
                      label: const Text('Çözüldü Bildir (Sonrası Fotoğrafı)'),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() => _hidden.add(item.id));
                          _saveUserState();
                          Navigator.pop(ctx);
                          _snack('İçerik raporlandı ve gizlendi.');
                        },
                        child: const Text('Raporla / Gizle', style: TextStyle(color: Colors.orange)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() => _blocked.add(item.alias));
                          _saveUserState();
                          Navigator.pop(ctx);
                          _snack('Kullanıcı engellendi.');
                        },
                        child: const Text('Engelle', style: TextStyle(color: Colors.red)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => ContentModerationSheet(targetId: item.code),
                    );
                  },
                  icon: const Icon(Icons.flag_outlined, size: 16),
                  label: const Text('5651 / 5846 İçerik & Telif Bildir'),
                ),
                const SizedBox(height: 6),
                FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat')),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openCreate({String kind = 'issue'}) async {
    final isGuestNow = _isGuest;
    final effKind = kind == 'request' ? 'request' : 'issue';
    final rawRes = await showModalBottomSheet<IssueItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CreateSheet(
        kind: effKind,
        userId: isGuestNow ? 'misafir' : _userId,
        alias: isGuestNow ? 'Misafir' : _currentAlias,
        avatarPath: isGuestNow ? null : (_accountMode == AccountMode.registered ? _regAvatarPath : null),
        privateContact: isGuestNow ? null : _currentPrivateContact,
        district: _district == 'Tüm İstanbul' ? _gpsDistrict : _district,
        isAdmin: _admin,
        isGuest: isGuestNow,
        gps: _gps,
        institutions: _institutions,
        onAddInst: _addInstDialog,
      ),
    );
    if (rawRes == null || !mounted) return;

    final maskedDesc = sanitizeText(rawRes.description);
    final wasMasked = isGuestNow && maskedDesc != rawRes.description;
    final res = isGuestNow
        ? IssueItem(
            id: rawRes.id,
            code: rawRes.code,
            seal: rawRes.seal,
            reporterId: 'misafir',
            district: rawRes.district,
            category: rawRes.category,
            institution: rawRes.institution,
            description: maskedDesc,
            alias: 'Misafir',
            kind: effKind,
            createdAt: rawRes.createdAt,
            daysWaiting: 0,
            status: 'pending_admin',
            adminApproved: false,
            confirms: 0,
            imagePath: rawRes.imagePath,
            blurZones: List.of(rawRes.blurZones),
            lat: rawRes.lat,
            lng: rawRes.lng,
            liveCamera: rawRes.liveCamera,
            gpsVerified: rawRes.gpsVerified,
            gpsAccuracy: rawRes.gpsAccuracy,
            legalAccepted: true,
            imageCheckStatus: rawRes.imageCheckStatus,
            imageSuspicious: rawRes.imageSuspicious,
            imageFindings: rawRes.imageFindings,
          )
        : rawRes;

    final exactSameUser = _issues.any((e) =>
        e.reporterId == res.reporterId &&
        e.kind == res.kind &&
        e.district == res.district &&
        e.category == res.category &&
        normalizeTurkish(e.description) == normalizeTurkish(res.description) &&
        e.status != 'resolved');
    if (exactSameUser) {
      _snack('Aynı içerik için mükerrer kayıt oluşturulamaz.');
      return;
    }

    final match = findLikelyDuplicate(candidate: res, existing: _issues);
    if (match != null && mounted) {
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Benzer Kayıt Bulundu'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(match.reason, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Text(
                  '${match.item.code} • ${match.item.district}\n${_admin ? match.item.description : sanitizeText(match.item.description)}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isGuestNow
                    ? 'Benzer bir kamusal kayıt daha önce gönderilmiş olabilir. Yine de göndermek isterseniz yönetici kontrolüne gider.'
                    : 'Tekrara düşmek yerine mevcut kaydı destekleyip (+5 puan) önceliğini artırabilirsiniz.',
                style: const TextStyle(fontSize: 11.5, color: Colors.black54),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, 'cancel'), child: const Text('Vazgeç')),
            OutlinedButton(onPressed: () => Navigator.pop(ctx, 'send'), child: const Text('Yine de Gönder')),
            if (!isGuestNow)
              FilledButton(onPressed: () => Navigator.pop(ctx, 'support'), child: const Text('Mevcudu Onayla')),
          ],
        ),
      );
      if (!mounted || action == 'cancel' || action == null) return;
      if (action == 'support' && !isGuestNow) {
        if (_confirmed.contains(match.item.id)) {
          _snack('${match.item.code} kaydına daha önce onay verdiniz.');
        } else {
          setState(() {
            _confirmed.add(match.item.id);
            match.item.confirms++;
            _myPoints += 5;
            if (match.item.kind == 'issue' && match.item.status == 'pending_community' && match.item.confirms >= 3) {
              match.item.status = 'open';
            }
          });
          _saveIssues();
          _saveUserState();
          _snack('${match.item.code} desteklendi (+5 puan). Tekrar kayıt oluşturulmadı.');
        }
        return;
      }
    }

    setState(() => _issues.insert(0, res));
    _saveIssues();
    _snack(
      isGuestNow
          ? '${res.code} yönetici kontrolüne gönderildi. Onaylanırsa yayınlanır${wasMasked ? ' (kişisel bilgi izi gizlendi)' : ''}.'
          : '${res.code} kaydedildi (${res.seal}). Yönetici kontrolünden sonra yayınlanacaktır.',
    );
  }

  void _openDiscover({String initialCategory = 'hub'}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CampaignMapPage(
          district: _district,
          gps: _gps,
          isAdmin: _admin,
          campaigns: _campaigns,
          onSave: () async {
            setState(() {});
            await _saveCampaigns();
          },
          guidePlaces: _guidePlaces,
          onSaveGuide: () async {
            setState(() {});
            await _saveGuidePlaces();
          },
          initialCategory: initialCategory,
        ),
      ),
    );
  }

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
      req.headers.set(HttpHeaders.userAgentHeader, 'maviGOZ/1.0 (civic-app)');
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
      try {
        cand = Uri.decodeComponent(cand);
      } catch (_) {}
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
    final sorted = found.toList();
    sorted.sort((a, b) => score(b).compareTo(score(a)));
    return sorted;
  }

  Future<List<String>> _scanEmailsFromSite(Uri baseUri) async {
    final urls = <Uri>[baseUri];
    if (baseUri.path.isEmpty || baseUri.path == '/') {
      urls.addAll([
        baseUri.replace(path: '/iletisim'),
        baseUri.replace(path: '/bize-ulasin'),
        baseUri.replace(path: '/kurumsal/iletisim'),
      ]);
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
        if (em.isNotEmpty && isValidEmail(em)) {
          _setInstContact(name, email: em, webUrl: wu.isNotEmpty ? wu : null, source: 'Merkezi Liste');
          count++;
        } else if (wu.isNotEmpty) {
          _setInstContact(name, webUrl: wu);
        }
      }

      var updatedMaviGoz = false;
      if (decoded is Map) {
        decoded.forEach((k, v) {
          final key = k.toString().trim();
          if (key.toLowerCase() == '_mavigoz_email' && v is String && isValidEmail(v.trim())) {
            _maviGozEmail = v.trim().toLowerCase();
            updatedMaviGoz = true;
            return;
          }
          if (key.startsWith('_')) return;
          if (v is String) {
            apply(key, v.trim(), '');
          } else if (v is Map) {
            apply(
              key,
              v['email']?.toString().trim() ?? '',
              v['webUrl']?.toString().trim() ?? '',
            );
          }
        });
      } else if (decoded is List) {
        for (final x in decoded) {
          if (x is! Map) continue;
          apply(
            x['name']?.toString().trim() ?? '',
            x['email']?.toString().trim() ?? '',
            x['webUrl']?.toString().trim() ?? '',
          );
        }
      }
      if (updatedMaviGoz) {
        await _saveMaviGozEmail();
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

  Future<void> _fetchSingleInstEmail(String instName, {String? overrideUrl}) async {
    final uri = _normalizeUrl((overrideUrl ?? _webUrlFor(instName)).trim());
    if (uri == null) {
      _openEditInstContactDialog(instName);
      return;
    }
    setState(() => _fetchingInstName = instName);
    final emails = await _scanEmailsFromSite(uri);
    if (!mounted) return;
    setState(() => _fetchingInstName = null);
    if (emails.isEmpty) {
      _snack('$instName sitesinde açık e-posta bulunamadı.');
      _openEditInstContactDialog(instName, prefillUrl: uri.toString());
      return;
    }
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
            shrinkWrap: true,
            itemCount: emails.length > 8 ? 8 : emails.length,
            itemBuilder: (_, i) {
              final em = emails[i];
              return ListTile(
                dense: true,
                leading: const Icon(Icons.email_outlined, color: kDeepForest),
                title: Text(em, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                onTap: () async {
                  Navigator.pop(ctx);
                  setState(() => _setInstContact(instName, email: em, webUrl: uri.toString(), source: uri.host));
                  await _saveInstContacts();
                  _snack('Kaydedildi: $em');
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
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlCtrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'Resmi Web Adresi', border: OutlineInputBorder(), isDense: true),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: mailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'E-posta Adresi (opsiyonel)', border: OutlineInputBorder(), isDense: true),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          OutlinedButton(
            onPressed: () {
              final u = urlCtrl.text.trim();
              Navigator.pop(ctx);
              _fetchSingleInstEmail(instName, overrideUrl: u);
            },
            child: const Text('Çek'),
          ),
          FilledButton(
            onPressed: () async {
              final em = mailCtrl.text.trim().toLowerCase();
              final wu = urlCtrl.text.trim();
              if (em.isNotEmpty && !isValidEmail(em)) {
                _snack('Geçerli e-posta girin.');
                return;
              }
              setState(() => _setInstContact(
                    instName,
                    email: em,
                    webUrl: wu,
                    source: em.isNotEmpty ? 'Manuel Kayıt' : (_instContacts[instName]?['source'] ?? ''),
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
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'JSON Liste URL', border: OutlineInputBorder(), isDense: true),
        ),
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
              _snack(count >= 0 ? '$count kurum e-postası kaydedildi.' : 'Liste okunamadı.');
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
    var updated = 0;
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
    _snack(updated > 0 ? '$updated kurum e-postası güncellendi.' : 'Yeni e-posta bulunamadı.');
  }

  void _addInstDialog() {
    final nCtrl = TextEditingController();
    final aCtrl = TextEditingController();
    final wCtrl = TextEditingController();
    final eCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yetkili Kurum Ekle'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Kurum Adı', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 8),
              TextField(controller: aCtrl, decoration: const InputDecoration(labelText: 'Sorumluluk Alanı', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 8),
              TextField(controller: wCtrl, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Resmi Web Adresi', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 8),
              TextField(controller: eCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-posta (opsiyonel)', border: OutlineInputBorder(), isDense: true)),
            ],
          ),
        ),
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
      _snack('Geçerli bir adres bulunamadı.');
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        Clipboard.setData(ClipboardData(text: uri.toString()));
        _snack('Açılamadı, kopyalandı: $uri');
      }
    } catch (_) {
      Clipboard.setData(ClipboardData(text: uri.toString()));
      _snack('Açılamadı, kopyalandı: $uri');
    }
  }

  bool get _hasOwnRegisteredContact =>
      _accountMode == AccountMode.registered &&
      (_regName.trim().isNotEmpty || _regPhone.trim().isNotEmpty || _regEmail.trim().isNotEmpty);

  String _buildInstitutionMessageSubject(IssueItem item, {bool viaMaviGoz = false}) =>
      viaMaviGoz
          ? 'maviGÖZ İletim Talebi - ${item.code} (${item.district})'
          : 'maviGÖZ Bildirim Notu - ${item.code} (${item.district})';

  String _buildInstitutionMessageBody(
    IssueItem item, {
    bool includeSenderInfo = false,
    bool viaMaviGoz = false,
    String? targetInstEmail,
  }) {
    final kindLabel = item.kind == 'request' ? 'Kamusal İstek / Öneri' : 'Sorun Bildirimi';
    final safeDesc = sanitizeText(item.description);
    final lines = <String>[];
    if (viaMaviGoz) {
      lines.addAll([
        'Sayın maviGÖZ Yönetimi,',
        '',
        'Aşağıdaki kamusal bildirim notunun kontrol edilerek ilgili kuruma iletilmesini rica ederim:',
        'Hedef Kurum E-postası: ${(targetInstEmail != null && targetInstEmail.isNotEmpty) ? targetInstEmail : 'Kurumlar listesinden kontrol ediniz'}',
      ]);
    } else {
      lines.addAll([
        'Sayın Yetkili,',
        '',
        'Aşağıdaki kayıt vatandaş gözlemi olarak bilginize sunulmuştur:',
      ]);
    }
    lines.addAll([
      'Kurum: ${item.institution}',
      'Kayıt Kodu: ${item.code} | Özet: ${item.seal}',
      'Tür / Kategori: $kindLabel / ${item.category}',
      'İlçe: ${item.district}',
      'Tarih: ${fmtDate(item.createdAt)}',
      'Açıklama: $safeDesc',
    ]);
    if (item.lat != null && item.lng != null) {
      final la = item.lat!.toStringAsFixed(6);
      final lo = item.lng!.toStringAsFixed(6);
      lines.add('Konum: https://www.openstreetmap.org/?mlat=$la&mlon=$lo#map=18/$la/$lo');
    }
    final siteLink = _siteIssueUrl(item);
    if (siteLink.isNotEmpty) {
      lines.add('Kayıt Bağlantısı: $siteLink');
    }
    if (includeSenderInfo && _hasOwnRegisteredContact) {
      lines.add('');
      lines.add('Bildiren (Kayıtlı Kullanıcı — Kendi Rızasıyla Eklendi):');
      if (_regName.trim().isNotEmpty) lines.add('Ad Soyad: ${_regName.trim()}');
      if (_regPhone.trim().isNotEmpty) lines.add('Telefon: ${_regPhone.trim()}');
      if (_regEmail.trim().isNotEmpty) lines.add('E-posta: ${_regEmail.trim()}');
      if (viaMaviGoz) {
        lines.add('(Bilgilerimin bu bildirim kapsamında ilgili kuruma iletilmesine izin veriyorum.)');
      }
    }
    if (item.imagePath != null || (item.imageUrl != null && item.imageUrl!.trim().startsWith('http'))) {
      lines.add('');
      lines.add('Not: E-posta taslağına fotoğraf otomatik eklenmez; göndermeden önce dilerseniz el ile ekleyebilirsiniz.');
    }
    lines.addAll([
      '',
      '---',
      'Bu ileti maviGÖZ halkın sesi uygulaması üzerinden hazırlanmış ve gönderilmiştir.',
      'maviGÖZ resmi bir devlet kurumu değildir ve herhangi bir kamu kurumunu temsil etmez.',
      'Bu mesaj yalnızca bilgilendirme notudur; resmi evrak veya 3071 sayılı Kanun kapsamında resmi dilekçe niteliğinde değildir.',
      'İçerik ve gönderim sorumluluğu gönderen kullanıcıya aittir.',
    ]);
    return lines.join('\n');
  }

  Uri? _buildMailtoUri(String email, {String? subject, String? body}) {
    final cleanEmail = email.trim();
    if (!isValidEmail(cleanEmail)) return null;
    final params = <String>[];
    if (subject != null && subject.isNotEmpty) {
      params.add('subject=${Uri.encodeComponent(subject)}');
    }
    if (body != null && body.isNotEmpty) {
      params.add('body=${Uri.encodeComponent(body)}');
    }
    final q = params.isEmpty ? '' : '?${params.join('&')}';
    return Uri.tryParse('mailto:$cleanEmail$q');
  }

  void _copyInstitutionMessage(
    IssueItem item, {
    bool includeSenderInfo = false,
    bool viaMaviGoz = false,
    String? targetInstEmail,
  }) {
    if (_isGuest) return;
    final subject = _buildInstitutionMessageSubject(item, viaMaviGoz: viaMaviGoz);
    final body = _buildInstitutionMessageBody(
      item,
      includeSenderInfo: includeSenderInfo,
      viaMaviGoz: viaMaviGoz,
      targetInstEmail: targetInstEmail,
    );
    Clipboard.setData(ClipboardData(text: 'Konu: $subject\n\n$body'));
    _snack('Metin kopyalandı (CİMER / WhatsApp / Çözüm Merkezi için hazır).');
  }

  Future<void> _launchEmailDraftChecked({
    required String email,
    required String targetLabel,
    String? subject,
    String? body,
    VoidCallback? onCopyInstead,
  }) async {
    if (_isGuest) {
      _snack('Misafir modunda e-posta özelliği kapalıdır.');
      return;
    }
    final uri = _buildMailtoUri(email, subject: subject, body: body);
    if (uri == null) {
      _snack('Geçerli e-posta adresi bulunamadı.');
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        Clipboard.setData(ClipboardData(text: body != null ? '$email\n\n$body' : email));
        _snack('E-posta uygulaması açılamadı; adres ve metin kopyalandı.');
      } else {
        _snack('E-posta taslağı açıldı. Gönderim kullanıcıya aittir.');
      }
    } catch (_) {
      Clipboard.setData(ClipboardData(text: body != null ? '$email\n\n$body' : email));
      _snack('E-posta uygulaması açılamadı; adres ve metin kopyalandı.');
    }
  }

  Future<void> _openInstitutionEmailDraft(IssueItem item) async {
    if (_isGuest) return;
    final instEmail = _emailFor(item.institution).trim();
    final hasRelay = isValidEmail(_maviGozEmail);
    final canIncludeOwn = _hasOwnRegisteredContact;
    var includeSender = false;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setD) => AlertDialog(
          title: const Text('E-posta Taslağı', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kDeepForest)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Kurum: ${item.institution}',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  instEmail.isNotEmpty
                      ? 'Kurum E-postası: $instEmail'
                      : 'Kurum e-postası henüz kayıtlı değil (Kurumlar sekmesinden ekleyebilir veya metni kopyalayabilirsiniz).',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: instEmail.isNotEmpty ? kDeepForest : Colors.orange.shade900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (canIncludeOwn) ...[
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: CheckboxListTile(
                      value: includeSender,
                      activeColor: kDeepForest,
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                      title: const Text(
                        'Kendi kayıtlı iletişim bilgilerimi (ad-soyad, telefon, e-posta) açık rızamla taslağa ekle',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: kDeepForest),
                      ),
                      onChanged: (v) => setD(() => includeSender = v ?? false),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: const Text(
                    'Alt not otomatik eklenir:\n'
                    '"Bu ileti maviGÖZ halkın sesi uygulaması üzerinden hazırlanmış ve gönderilmiştir. Resmi kurum değildir; 3071 sayılı Kanun kapsamında resmi dilekçe niteliğinde değildir."',
                    style: TextStyle(fontSize: 10.5, height: 1.35, color: Colors.black87),
                  ),
                ),
                if (hasRelay)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'maviGÖZ Mailine İlet seçilirse taslak $_maviGozEmail kutusuna gider; yönetici kontrol edip kuruma iletir.',
                      style: TextStyle(fontSize: 10.5, color: Colors.grey.shade700),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç'),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(ctx, {'mode': 'copy', 'include': includeSender}),
              icon: const Icon(Icons.copy, size: 15),
              label: const Text('Metni Kopyala'),
            ),
            if (hasRelay)
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(ctx, {'mode': 'relay', 'include': includeSender}),
                icon: const Icon(Icons.forward_to_inbox_outlined, size: 15),
                label: const Text('maviGÖZ Mailine İlet'),
              ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, {'mode': 'direct', 'include': includeSender}),
              icon: const Icon(Icons.mail_outline, size: 15),
              label: const Text('Kendi Mailimden Aç'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    final mode = result['mode']?.toString() ?? '';
    final inc = result['include'] == true;

    if (mode == 'copy') {
      _copyInstitutionMessage(item, includeSenderInfo: inc);
      return;
    }
    if (mode == 'relay' && hasRelay) {
      final subject = _buildInstitutionMessageSubject(item, viaMaviGoz: true);
      final body = _buildInstitutionMessageBody(
        item,
        includeSenderInfo: inc,
        viaMaviGoz: true,
        targetInstEmail: instEmail,
      );
      await _launchEmailDraftChecked(
        email: _maviGozEmail.trim(),
        targetLabel: 'maviGÖZ yönetimi',
        subject: subject,
        body: body,
        onCopyInstead: () => _copyInstitutionMessage(
          item,
          includeSenderInfo: inc,
          viaMaviGoz: true,
          targetInstEmail: instEmail,
        ),
      );
      return;
    }

    final subject = _buildInstitutionMessageSubject(item);
    final body = _buildInstitutionMessageBody(item, includeSenderInfo: inc);
    if (instEmail.isEmpty) {
      Clipboard.setData(ClipboardData(text: 'Konu: $subject\n\n$body'));
      _snack('${item.institution} için kayıtlı e-posta yok. Metin kopyalandı; Kurumlar sekmesinden e-posta ekleyebilirsiniz.');
      return;
    }
    await _launchEmailDraftChecked(
      email: instEmail,
      targetLabel: item.institution,
      subject: subject,
      body: body,
      onCopyInstead: () => _copyInstitutionMessage(item, includeSenderInfo: inc),
    );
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
    var mailCount = 0;
    var issueCount = 0;
    var cmpCount = 0;
    var guideCount = 0;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSiteUrlKey, base);
    } catch (_) {}

    try {
      final nMail = await _importDirectoryFromJsonUrl('$base/kurum_mailleri.json');
      if (nMail > 0) mailCount = nMail;
    } catch (_) {}

    try {
      final bUri = _normalizeUrl('$base/bildirimler.json?t=${DateTime.now().millisecondsSinceEpoch}');
      final bBody = bUri != null ? await _httpGetBody(bUri) : null;
      if (bBody != null) {
        final decoded = jsonDecode(bBody);
        final List rawList;
        if (decoded is List) {
          rawList = decoded;
        } else if (decoded is Map && decoded['issues'] is List) {
          rawList = decoded['issues'] as List;
        } else {
          rawList = [];
        }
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
          final days = entry['daysWaiting'] is num
              ? (entry['daysWaiting'] as num).toInt()
              : DateTime.now().difference(created).inDays;
          final approved = entry['adminApproved'] == true;
          final ev = entry['evidence'] is Map ? entry['evidence'] as Map : null;
          final resImgRaw = entry['resolvedImageUrl']?.toString().trim();
          final resNoteRaw = entry['resolvedNote']?.toString().trim();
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
            alias: (entry['alias']?.toString().trim() ?? '').startsWith('Misafir #') || (entry['alias']?.toString().trim() ?? '').isEmpty ? 'Misafir' : entry['alias']!.toString().trim(),
            kind: entry['kind']?.toString() == 'request' ? 'request' : 'issue',
            createdAt: created,
            daysWaiting: days < 0 ? 0 : days,
            status: allowed.contains(stRaw) ? stRaw : 'pending_community',
            adminApproved: approved,
            confirms: entry['confirms'] is num ? (entry['confirms'] as num).toInt() : 0,
            pressNotified: entry['pressNotified'] == true || days >= 7,
            imagePath: prev?.imagePath,
            imageUrl: entry['imageUrl']?.toString().trim() ?? prev?.imageUrl,
            avatarPath: prev?.avatarPath,
            privateContact: prev?.privateContact,
            blurZones: prev?.blurZones,
            lat: parseCoord(entry['lat']) ?? prev?.lat,
            lng: parseCoord(entry['lng']) ?? prev?.lng,
            liveCamera: ev?['liveCamera'] == true || (prev?.liveCamera ?? false),
            gpsVerified: ev?['gpsMatched'] == true || (prev?.gpsVerified ?? false),
            gpsAccuracy: parseCoord(ev?['gpsAccuracyMeters']) ?? prev?.gpsAccuracy,
            legalAccepted: entry['legalAccepted'] != false,
            imageSuspicious: prev?.imageSuspicious ?? false,
            imageCheckStatus: prev?.imageCheckStatus ?? 'Web Kaydı',
            imageFindings: prev?.imageFindings,
            resolvedImagePath: prev?.resolvedImagePath,
            resolvedImageUrl: (resImgRaw != null && resImgRaw.isNotEmpty) ? resImgRaw : prev?.resolvedImageUrl,
            resolvedAt: DateTime.tryParse(entry['resolvedAt']?.toString() ?? '') ?? prev?.resolvedAt,
            resolvedPending: prev?.resolvedPending ?? false,
            resolvedByAlias: prev?.resolvedByAlias,
            resolvedGpsVerified: prev?.resolvedGpsVerified ?? false,
            resolvedImageCheckStatus: prev?.resolvedImageCheckStatus ?? '',
            resolvedImageFindings: prev?.resolvedImageFindings,
            resolvedNote: (resNoteRaw != null && resNoteRaw.isNotEmpty) ? resNoteRaw : prev?.resolvedNote,
            thanksCount: entry['thanksCount'] is num ? (entry['thanksCount'] as num).toInt() : (prev?.thanksCount ?? 0),
          );
          if (idx >= 0) {
            if (!prev!.adminApproved || approved) _issues[idx] = item;
          } else {
            _issues.add(item);
          }
          issueCount++;
        }
        if (issueCount > 0) await _saveIssues();
      }
    } catch (_) {}

    try {
      final cUri = _normalizeUrl('$base/kampanyalar.json?t=${DateTime.now().millisecondsSinceEpoch}');
      final cBody = cUri != null ? await _httpGetBody(cUri) : null;
      if (cBody != null) {
        final decoded = jsonDecode(cBody);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is! Map) continue;
            final c = CampaignItem.fromMap(entry);
            if (c.businessName.isEmpty || c.title.isEmpty || c.isExpired) continue;
            final idx = _campaigns.indexWhere((x) => x.id == c.id);
            if (idx >= 0) {
              _campaigns[idx] = c;
            } else {
              _campaigns.add(c);
            }
            cmpCount++;
          }
          await _saveCampaigns();
        }
      }
    } catch (_) {}

    try {
      final gUri = _normalizeUrl('$base/rehber.json?t=${DateTime.now().millisecondsSinceEpoch}');
      final gBody = gUri != null ? await _httpGetBody(gUri) : null;
      if (gBody != null) {
        final decoded = jsonDecode(gBody);
        if (decoded is List) {
          final remoteGuide = <GuidePlace>[];
          for (final entry in decoded) {
            if (entry is! Map) continue;
            final g = GuidePlace.fromMap(entry);
            if (g.name.isEmpty || g.isExpired) continue;
            remoteGuide.add(g);
          }
          if (remoteGuide.isNotEmpty) {
            final hasReal = remoteGuide.any((x) => !x.isSample);
            if (hasReal) {
              _guidePlaces.removeWhere((x) => x.isSample);
            }
            for (final g in remoteGuide) {
              final idx = _guidePlaces.indexWhere((x) => x.id == g.id);
              if (idx >= 0) {
                _guidePlaces[idx] = g;
              } else {
                _guidePlaces.add(g);
              }
              guideCount++;
            }
            await _saveGuidePlaces();
          }
        }
      }
    } catch (_) {}

    _lastSiteSync = fmtDate(DateTime.now());
    if (!mounted) return;
    setState(() => _syncingSite = false);
    _snack('Eşitleme bitti: $issueCount bildirim/istek, $cmpCount kampanya, $guideCount rehber kaydı, $mailCount kurum e-postası.');
  }

  void _openSiteSettingsDialog() {
    final ctrl = TextEditingController(text: _siteUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İnternet Sitesi Bağlantısı'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'Site Ana URL',
            hintText: 'https://kullanici.github.io/depo-adi/',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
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
              final u = ctrl.text.trim();
              Navigator.pop(ctx);
              _syncWithWebsite(overrideUrl: u);
            },
            child: const Text('Kaydet ve Eşitle'),
          ),
        ],
      ),
    );
  }

  Color _modeColor(AccountMode m) =>
      m == AccountMode.registered ? const Color(0xFF16A34A) : const Color(0xFFEA580C);

  String _modeLabel(AccountMode m) =>
      m == AccountMode.registered ? '1 • Kayıtlı Kullanıcı' : '2 • Misafir';

  Color _modeTint(AccountMode m) =>
      m == AccountMode.registered ? const Color(0xFFDCFCE7) : const Color(0xFFFFEDD5);

  Widget _dot(Color c, {double size = 12}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2)],
        ),
      );

  Color _statusColor(IssueItem item) {
    if (!item.adminApproved || (item.resolvedPending && _admin)) return const Color(0xFF6B21A8);
    if (item.kind == 'request') return kRequestTeal;
    if (item.status == 'open') return const Color(0xFFDC2626);
    if (item.status == 'in_progress') return const Color(0xFFEA580C);
    if (item.status == 'resolved') return const Color(0xFF16A34A);
    return const Color(0xFF475569);
  }

  String _statusLabel(IssueItem item) {
    if (!item.adminApproved) return 'Yönetici Kontrolü Bekliyor';
    if (item.resolvedPending && _admin) return 'Çözüm Fotoğrafı Onayı Bekliyor';
    if (item.kind == 'request') {
      if (item.status == 'resolved') return 'İSTEK • Tamamlandı';
      if (item.status == 'in_progress') return 'İSTEK • Değerlendiriliyor';
      return 'İSTEK • ${item.confirms} Destek/Onay';
    }
    if (item.status == 'open') {
      return (item.pressNotified || item.daysWaiting >= 7)
          ? 'CEVAPSIZ • ${item.daysWaiting} Gün • Basına İletildi'
          : 'Cevapsız • ${item.daysWaiting} Gün';
    }
    if (item.status == 'in_progress') return 'İşlemde • Kurum İncelemesinde';
    if (item.status == 'resolved') return 'Çözümlendi';
    return 'Onay Bekliyor (${item.confirms}/3)';
  }

  Widget _legendDot(Color c, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: c,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black26),
            ),
          ),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kDeepForest)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final pendingCount = _issues.where((e) => !e.adminApproved || e.resolvedPending).length;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: InkWell(
          onTap: _onHeaderDistrictTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/icon/mavigoz_logo.png',
                    width: 24,
                    height: 24,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                  ),
                  const SizedBox(width: 5),
                  const Text('maviGÖZ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
                  const SizedBox(width: 6),
                  const Flexible(
                    child: Text(
                      'halkın sesi',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: Color(0xFFD1FAE5), fontWeight: FontWeight.w400),
                    ),
                  ),
                  if (_admin) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(4)),
                      child: const Text('Y', style: TextStyle(fontSize: 9, color: Colors.black, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_gpsResolved || _admin ? Icons.location_on : Icons.location_searching, size: 12, color: const Color(0xFFA7F3D0)),
                  const SizedBox(width: 2),
                  Flexible(
                    child: Text(
                      _district == 'Tüm İstanbul' ? 'Tüm İstanbul' : 'İstanbul / $_district',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFFD1FAE5)),
                    ),
                  ),
                  if (_admin) const Icon(Icons.arrow_drop_down, size: 16, color: Color(0xFFD1FAE5)),
                ],
              ),
            ],
          ),
        ),
        actions: [
          if (!_isGuest)
            Center(
              child: Container(
                margin: const EdgeInsets.only(right: 2),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFF042F2E), borderRadius: BorderRadius.circular(12)),
                child: Text(
                  '$_myPoints puan',
                  style: const TextStyle(fontSize: 11, color: Color(0xFFA7F3D0), fontWeight: FontWeight.bold),
                ),
              ),
            ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.policy_outlined, size: 21),
            tooltip: 'KVKK ve Yasal Bilgiler',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LegalNoticeScreen()),
              );
            },
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.my_location, size: 21),
            tooltip: 'GPS Yenile',
            onPressed: _detectGpsAndDistrict,
          ),
        ],
      ),
      body: [_buildFeed(pendingCount), _buildMap(), _buildInstitutions(), _buildAccount(pendingCount)][_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.feed_outlined), label: 'Akış'),
          const NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Sorun Haritası'),
          const NavigationDestination(icon: Icon(Icons.account_balance_outlined), label: 'Kurumlar'),
          NavigationDestination(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.person_outline),
                Positioned(right: -4, top: -2, child: _dot(_modeColor(_accountMode), size: 10)),
              ],
            ),
            label: 'Hesap',
          ),
        ],
      ),
    );
  }

  Widget _buildFeed(int pendingCount) {
    final filters = [
      'Tümü',
      if (_admin) 'Yönetici Onayı',
      'Cevapsız (7+ Gün)',
      'İşlemde',
      'Onay Bekleyen',
      'İstekler',
      'Çözümlenen',
    ];
    if (!filters.contains(_filter)) _filter = 'Tümü';
    final items = _visibleIssues;
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: const Color(0xFFD1FAE5),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Bağımsızlık, şeffaflık ve doğruluk temel ilkemizdir',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kDeepForest),
                ),
              ),
              InkWell(
                onTap: _syncingSite ? null : () => _siteBaseUrl().isEmpty ? _openSiteSettingsDialog() : _syncWithWebsite(),
                child: Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(_syncingSite ? Icons.sync : Icons.language, size: 17, color: kDeepForest),
                ),
              ),
            ],
          ),
        ),
        if (_admin)
          Container(
            width: double.infinity,
            color: Colors.amber.shade100,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            child: Text(
              'Yönetici Modu: Kontrol bekleyen $pendingCount kayıt/çözüm var • İlçe kilidi açık.',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.brown.shade900),
            ),
          ),
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final f = filters[i];
              final sel = _filter == f;
              return ChoiceChip(
                label: Text(
                  f,
                  style: TextStyle(color: sel ? Colors.white : kDeepForest, fontWeight: FontWeight.w600, fontSize: 12),
                ),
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
              ? const Center(child: Text('Bu bölgede henüz yayınlanmış kayıt yok.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  itemCount: items.length,
                  itemBuilder: (_, i) => _buildCard(items[i]),
                ),
        ),
        Container(
          color: kMintBg,
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Material(
                color: kDeepForest,
                borderRadius: BorderRadius.circular(22),
                elevation: 3,
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => _openCreate(kind: 'issue'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt_outlined, color: Colors.white, size: 22),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'SORUN BİLDİR',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 0.4),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          _isGuest
                              ? 'Kamusal sorun & istek • Yönetici onayıyla yayınlanır'
                              : 'Görüp geçme, bana ne deme, bildir!',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFFE6F9F0), fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFF0FDF4),
                        foregroundColor: kDeepForest,
                        side: const BorderSide(color: kDeepForest, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                      ),
                      onPressed: () => _openCreate(kind: 'request'),
                      icon: const Icon(Icons.lightbulb_outline, size: 17),
                      label: const Text('İstek', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFF0FDF4),
                        foregroundColor: kDeepForest,
                        side: const BorderSide(color: kDeepForest, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                      ),
                      onPressed: () => _openDiscover(),
                      icon: const Icon(Icons.explore_outlined, size: 17),
                      label: const Text('Keşfet', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: kDeepForest,
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: kDeepForest, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const EntertainmentPage()),
                        );
                      },
                      icon: const Icon(Icons.sports_esports_outlined, size: 17),
                      label: const Text('Eğlence', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  IconData _catIcon(String cat) {
    if (cat == 'Aydınlatma' || cat == 'Aydınlatma Talebi') return Icons.lightbulb_outline;
    if (cat == 'Su / Kanalizasyon') return Icons.water_drop_outlined;
    if (cat == 'Toplu Ulaşım') return Icons.directions_bus_outlined;
    if (cat == 'Doğalgaz') return Icons.local_fire_department_outlined;
    if (cat == 'Park & Yeşil Alan') return Icons.park_outlined;
    return Icons.photo_camera_outlined;
  }

  Widget _emptyThumb(IssueItem item, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFA7F3D0)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_catIcon(item.category), size: 26, color: kDeepForest),
            const SizedBox(height: 4),
            const Text('Resim Yok', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: kDeepForest)),
          ],
        ),
      );

  List<Widget> _blurOverlays(IssueItem item, double w, double h, {double bw = 72, double bh = 44, double sigma = 16}) {
    if (_admin) return const [];
    final maxX = (w - bw) > 0 ? w - bw : 0.0;
    final maxY = (h - bh) > 0 ? h - bh : 0.0;
    return item.blurZones
        .map((pt) => Positioned(
              left: (pt.dx * w - bw / 2).clamp(0.0, maxX),
              top: (pt.dy * h - bh / 2).clamp(0.0, maxY),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                  child: Container(width: bw, height: bh, color: Colors.black12),
                ),
              ),
            ))
        .toList();
  }

  Widget _buildThumb(IssueItem item, {double size = 88}) {
    final hasFile = item.imagePath != null && File(item.imagePath!).existsSync();
    final hasUrl = item.imageUrl != null && item.imageUrl!.trim().startsWith('http');
    if (!hasFile && !hasUrl) return _emptyThumb(item, size);
    final Widget img = hasFile
        ? Image.file(File(item.imagePath!), width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _emptyThumb(item, size))
        : Image.network(item.imageUrl!.trim(), width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _emptyThumb(item, size));
    return GestureDetector(
      onTap: () => _openImagePreview(title: 'Önce • ${item.code}', filePath: item.imagePath, url: item.imageUrl, blurItem: item),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFA7F3D0))),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [img, ..._blurOverlays(item, size, size, bw: 24, bh: 16, sigma: 8)]),
      ),
    );
  }

  Widget _buildResolvedThumb(IssueItem item, {double width = 100, double height = 66}) {
    final hasFile = item.resolvedImagePath != null && File(item.resolvedImagePath!).existsSync();
    final hasUrl = item.resolvedImageUrl != null && item.resolvedImageUrl!.trim().startsWith('http');
    if (!hasFile && !hasUrl) return const SizedBox.shrink();
    final Widget img = hasFile
        ? Image.file(File(item.resolvedImagePath!), width: width, height: height, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink())
        : Image.network(item.resolvedImageUrl!.trim(), width: width, height: height, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink());
    return GestureDetector(
      onTap: () => _openImagePreview(title: 'Çözüm Sonrası • ${item.code}', filePath: item.resolvedImagePath, url: item.resolvedImageUrl),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF16A34A), width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            img,
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(color: const Color(0xDD15803D), borderRadius: BorderRadius.circular(4)),
                child: const Text('SONRA', style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openImagePreview({required String title, String? filePath, String? url, IssueItem? blurItem}) {
    final hasFile = filePath != null && File(filePath).existsSync();
    final hasUrl = url != null && url.trim().startsWith('http');
    if (!hasFile && !hasUrl) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: Text(title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                ),
                IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.0,
              child: LayoutBuilder(
                builder: (_, c) {
                  final w = c.maxWidth;
                  const h = 380.0;
                  final Widget img = hasFile
                      ? Image.file(File(filePath), width: w, height: h, fit: BoxFit.contain)
                      : Image.network(url!.trim(), width: w, height: h, fit: BoxFit.contain);
                  return Stack(children: [img, if (blurItem != null) ..._blurOverlays(blurItem, w, h)]);
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(IssueItem item) {
    final badge = _statusColor(item);
    final label = _statusLabel(item);
    final text = _admin ? item.description : sanitizeText(item.description);
    final done = _confirmed.contains(item.id);
    final thanked = _thanked.contains(item.id);
    final hasAv = item.avatarPath != null && File(item.avatarPath!).existsSync();
    final hasResolvedPhoto = (item.resolvedImagePath != null && File(item.resolvedImagePath!).existsSync()) ||
        (item.resolvedImageUrl != null && item.resolvedImageUrl!.trim().startsWith('http'));

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0x40064E3B))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: badge,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
                Text(item.code, style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 2,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD1FAE5),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFFA7F3D0)),
                                ),
                                child: Text(item.institution, style: const TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.bold)),
                              ),
                              Text(item.category, style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
                              InkWell(
                                onTap: () => _openAudit(item),
                                child: const Padding(padding: EdgeInsets.all(2), child: Icon(Icons.more_vert, size: 18)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(text, style: const TextStyle(fontSize: 13.5, height: 1.3)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildThumb(item),
                  ],
                ),
                if (item.liveCamera && item.gpsVerified && !item.imageSuspicious)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Chip(
                      backgroundColor: Color(0xFFDCFCE7),
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(Icons.gps_fixed, size: 14, color: kDeepForest),
                      label: Text('Anlık Kamera + GPS Eşleşti', style: TextStyle(fontSize: 10, color: kDeepForest, fontWeight: FontWeight.bold)),
                    ),
                  ),
                if (_admin && item.imageSuspicious)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Chip(
                      backgroundColor: Colors.amber.shade100,
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(Icons.warning_amber_rounded, size: 14, color: Colors.orange.shade900),
                      label: Text(item.imageCheckStatus, style: TextStyle(fontSize: 10, color: Colors.orange.shade900, fontWeight: FontWeight.bold)),
                    ),
                  ),
                if (item.status == 'resolved' || (_admin && item.resolvedPending)) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: item.resolvedPending ? const Color(0xFFFFFBEB) : const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: item.resolvedPending ? Colors.amber.shade700 : const Color(0xFF16A34A)),
                    ),
                    child: Row(
                      children: [
                        if (hasResolvedPhoto) ...[
                          _buildResolvedThumb(item),
                          const SizedBox(width: 8),
                        ] else ...[
                          Icon(
                            item.resolvedPending ? Icons.hourglass_top : Icons.volunteer_activism,
                            color: item.resolvedPending ? Colors.orange.shade800 : const Color(0xFF15803D),
                            size: 26,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.resolvedPending ? 'Çözüm Fotoğrafı Onayı Bekliyor' : 'Çözüldü • Topluluk Teşekkür Rozeti',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: item.resolvedPending ? Colors.orange.shade900 : const Color(0xFF14532D),
                                ),
                              ),
                              if (item.resolvedNote != null && item.resolvedNote!.isNotEmpty)
                                Text(item.resolvedNote!, style: const TextStyle(fontSize: 11)),
                              if (!item.resolvedPending)
                                Text(
                                  '${item.thanksCount} vatandaş teşekkür etti',
                                  style: TextStyle(fontSize: 10.5, color: Colors.grey.shade700),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user, size: 14, color: kDeepForest),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${item.seal} • ${fmtDate(item.createdAt)}',
                            style: const TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const Text('Denetim', style: TextStyle(fontSize: 11, color: kDeepForest, decoration: TextDecoration.underline)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (_admin && !item.adminApproved)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() => _issues.removeWhere((x) => x.id == item.id));
                            _saveIssues();
                          },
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
                    ],
                  )
                else if (_admin && item.resolvedPending)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _rejectResolutionByAdmin(item),
                          child: const Text('Çözümü Reddet', style: TextStyle(color: Colors.red)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => _approveResolutionByAdmin(item),
                          child: const Text('Çözüldü Onayla'),
                        ),
                      ),
                    ],
                  )
                else
                  Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                if (hasAv) ...[
                                  CircleAvatar(
                                    radius: 10,
                                    backgroundImage: FileImage(File(item.avatarPath!)),
                                    onBackgroundImageError: (_, __) {},
                                  ),
                                  const SizedBox(width: 5),
                                ],
                                Flexible(
                                  child: Text(
                                    '${item.alias} • ${item.district}',
                                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_isGuest)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: item.status == 'resolved' ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                item.status == 'resolved' ? '${item.thanksCount} teşekkür' : '${item.confirms} onay',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: item.status == 'resolved' ? const Color(0xFF14532D) : const Color(0xFF334155),
                                ),
                              ),
                            )
                          else if (item.status == 'resolved')
                            FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFDCFCE7),
                                foregroundColor: const Color(0xFF14532D),
                              ),
                              onPressed: () => _thankResolved(item),
                              icon: Icon(thanked ? Icons.favorite : Icons.volunteer_activism, size: 16),
                              label: Text(thanked ? 'Teşekkür Edildi (${item.thanksCount})' : 'Teşekkür Et (${item.thanksCount})'),
                            )
                          else
                            FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD1FAE5), foregroundColor: kDeepForest),
                              onPressed: () => _confirmIssue(item),
                              icon: Icon(done ? Icons.verified : Icons.verified_outlined, size: 16),
                              label: Text(done ? 'Onaylandı (${item.confirms})' : 'Onayla (${item.confirms})'),
                            ),
                        ],
                      ),
                      if (!_isGuest && item.status != 'resolved' && item.adminApproved && !item.resolvedPending)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                            onPressed: () => _openResolutionSheet(item),
                            icon: const Icon(Icons.add_a_photo_outlined, size: 15),
                            label: const Text('Çözüldü Bildir', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                          ),
                        )
                      else if (item.resolvedPending && !_admin)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              'Çözüm fotoğrafı yönetici kontrolünde',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFB45309)),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    final filters = [
      'Tümü',
      if (_admin) 'Yönetici Onayı',
      'Cevapsız (7+ Gün)',
      'İşlemde',
      'Onay Bekleyen',
      'İstekler',
      'Çözümlenen',
    ];
    if (!filters.contains(_filter)) _filter = 'Tümü';
    final mapItems = _visibleIssues.where((e) => e.lat != null && e.lng != null).toList();
    final center = mapItems.isNotEmpty ? LatLng(mapItems.first.lat!, mapItems.first.lng!) : _gps;
    final zoom = _district == 'Tüm İstanbul' ? 10.0 : 13.5;

    return Column(
      children: [
        Container(
          width: double.infinity,
          color: const Color(0xFFD1FAE5),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Wrap(
            spacing: 10,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: [
              _legendDot(const Color(0xFFDC2626), 'Cevapsız'),
              _legendDot(const Color(0xFFEA580C), 'İşlemde'),
              _legendDot(const Color(0xFF16A34A), 'Çözümlendi'),
              _legendDot(const Color(0xFF475569), 'Onay Bekleyen'),
              _legendDot(kRequestTeal, 'İstek'),
              if (_admin) _legendDot(const Color(0xFF6B21A8), 'Yönetici Kontrolü'),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final f = filters[i];
              final sel = _filter == f;
              return ChoiceChip(
                label: Text(
                  f,
                  style: TextStyle(color: sel ? Colors.white : kDeepForest, fontWeight: FontWeight.w600, fontSize: 11.5),
                ),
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
          child: Stack(
            children: [
              FlutterMap(
                key: ValueKey('map_${_district}_$_filter'),
                options: MapOptions(initialCenter: center, initialZoom: zoom),
                children: [
                  TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'org.mavigoz.app'),
                  MarkerLayer(
                    markers: mapItems
                        .map((item) => Marker(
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
                            ))
                        .toList(),
                  ),
                ],
              ),
              if (mapItems.isEmpty)
                const Center(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Bu bölgede konumlu sorun veya istek yok.'),
                    ),
                  ),
                ),
              Positioned(
                bottom: 10,
                left: 12,
                right: 12,
                child: Card(
                  color: const Color(0xE6FFFFFF),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    child: Text(
                      '${mapItems.length} sorun/istek • Eczane, gezi, restoran, kafe, otel ve AVM için Akış → Keşfet.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: kDeepForest),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openUnitSheet(IssueItem item) {
    final c = _statusColor(item);
    final instEmail = _emailFor(item.institution);
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(width: 14, height: 14, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Expanded(child: Text(_statusLabel(item), style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 13))),
                Text(item.code, style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFD1FAE5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kDeepForest),
              ),
              child: Row(
                children: [
                  const CircleAvatar(backgroundColor: kDeepForest, child: Icon(Icons.account_balance, color: Colors.white, size: 20)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('İLGİLİ YETKİLİ BİRİM', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: kDeepForest)),
                        Text(item.institution, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kDeepForest)),
                        if (!_isGuest && instEmail.isNotEmpty)
                          InkWell(
                            onTap: () => _launchEmailDraftChecked(email: instEmail, targetLabel: item.institution),
                            child: Text(instEmail, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kDeepForest)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(_admin ? item.description : sanitizeText(item.description), style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openAudit(item);
                    },
                    icon: const Icon(Icons.verified_user, size: 16),
                    label: const Text('Denetim'),
                  ),
                ),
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
              ],
            ),
          ],
        ),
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

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _isGuest ? 'Kurumlar (${list.length})' : 'Kurumlar (${list.length}) • $savedCount E-posta',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kDeepForest),
              ),
              if (!_isGuest)
                FilledButton.icon(
                  onPressed: _addInstDialog,
                  icon: const Icon(Icons.add_business, size: 17),
                  label: const Text('Yetkili Kurum Ekle'),
                ),
            ],
          ),
        ),
        if (!_isGuest)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD1FAE5), foregroundColor: kDeepForest),
                  onPressed: _fetchingAllEmails ? null : _fetchAllInstEmails,
                  icon: const Icon(Icons.cloud_download_outlined, size: 16),
                  label: Text(_fetchingAllEmails ? 'Çekiliyor...' : 'Toplu E-posta Çek'),
                ),
                OutlinedButton.icon(
                  onPressed: _openDirectoryUrlDialog,
                  icon: const Icon(Icons.link, size: 16),
                  label: const Text('Liste URL (JSON)'),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final inst = list[i];
              final focused = _focusInst != null && inst.name == _focusInst;
              final email = _emailFor(inst.name);
              final webUrl = _webUrlFor(inst.name);
              final isBusy = _fetchingInstName == inst.name;
              final instThanks = _issues
                  .where((x) => x.institution == inst.name && x.status == 'resolved')
                  .fold(0, (sum, x) => sum + x.thanksCount);

              return Card(
                color: focused ? const Color(0xFFD1FAE5) : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: focused ? const BorderSide(color: kDeepForest, width: 2) : BorderSide.none,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(backgroundColor: Color(0xFFD1FAE5), child: Icon(Icons.account_balance, color: kDeepForest)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(inst.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                Text('${inst.area} • Ort: ${inst.avg}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                                if (instThanks > 0)
                                  Text(
                                    'Topluluk Teşekkürü: $instThanks',
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF15803D)),
                                  ),
                              ],
                            ),
                          ),
                          Chip(
                            backgroundColor: const Color(0xFFE6F9F0),
                            label: Text(inst.rate, style: const TextStyle(fontWeight: FontWeight.bold, color: kDeepForest)),
                          ),
                        ],
                      ),
                      if (!_isGuest) ...[
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: email.isNotEmpty ? () => _launchEmailDraftChecked(email: email, targetLabel: inst.name) : null,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFA7F3D0)),
                            ),
                            child: Text(
                              email.isNotEmpty ? email : 'E-posta kayıtlı değil • İnternetten çekin veya düzenleyin.',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: email.isNotEmpty ? FontWeight.bold : FontWeight.normal,
                                color: email.isNotEmpty ? kDeepForest : Colors.grey.shade700,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (!_isGuest || webUrl.isNotEmpty)
                        Wrap(
                          spacing: 6,
                          children: [
                            if (!_isGuest) ...[
                              TextButton.icon(
                                onPressed: isBusy ? null : () => _fetchSingleInstEmail(inst.name),
                                icon: const Icon(Icons.travel_explore, size: 15),
                                label: Text(isBusy ? 'Taranıyor...' : 'İnternetten Çek', style: const TextStyle(fontSize: 12)),
                              ),
                              TextButton.icon(
                                onPressed: () => _openEditInstContactDialog(inst.name),
                                icon: const Icon(Icons.edit_outlined, size: 15),
                                label: const Text('Düzenle', style: TextStyle(fontSize: 12)),
                              ),
                              if (email.isNotEmpty)
                                TextButton.icon(
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: email));
                                    _snack('Kopyalandı: $email');
                                  },
                                  icon: const Icon(Icons.copy, size: 15),
                                  label: const Text('Kopyala', style: TextStyle(fontSize: 12)),
                                ),
                            ],
                            if (webUrl.isNotEmpty)
                              TextButton.icon(
                                onPressed: () => _openExternalUrl(webUrl),
                                icon: const Icon(Icons.open_in_new, size: 15),
                                label: const Text('Site', style: TextStyle(fontSize: 12)),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _pickAvatar(ImageSource src) async {
    final f = await ImagePicker().pickImage(source: src, imageQuality: 70, maxWidth: 400);
    if (f == null || !mounted) return;
    setState(() => _regAvatarPath = f.path);
    await _saveAccount();
  }

  Future<void> _saveRegisteredProfile() async {
    final name = _regNameCtrl.text.trim();
    final phone = _regPhoneCtrl.text.trim();
    final nick = _regNickCtrl.text.trim();
    final email = _regEmailCtrl.text.trim();
    if (name.length < 3) {
      _snack('Ad soyad zorunludur.');
      return;
    }
    if (phone.replaceAll(RegExp(r'\D'), '').length < 10) {
      _snack('Geçerli bir telefon numarası girin (en az 10 rakam).');
      return;
    }
    if (nick.length < 3) {
      _snack('Kamuda görünecek nick en az 3 karakter olmalıdır.');
      return;
    }
    if (email.isNotEmpty && !isValidEmail(email)) {
      _snack('Geçerli bir e-posta adresi girin veya boş bırakın.');
      return;
    }
    setState(() {
      _regName = name;
      _regPhone = phone;
      _regNick = nick;
      _regEmail = email;
      _accountMode = AccountMode.registered;
    });
    await _saveAccount();
    _snack('Kayıtlı profil kaydedildi. Kamuda yalnızca "$nick" görünecek.');
  }

  Widget _buildAccount(int pendingCount) {
    final activeColor = _modeColor(_accountMode);
    final hasAv = _accountMode == AccountMode.registered &&
        _regAvatarPath != null &&
        File(_regAvatarPath!).existsSync();
    final leaders = [
      {'name': 'KentGozcusu', 'pts': 145, 'mode': AccountMode.registered},
      {'name': 'ModaSakin', 'pts': 110, 'mode': AccountMode.registered},
      if (_accountMode == AccountMode.registered)
        {'name': _currentAlias, 'pts': _myPoints, 'mode': AccountMode.registered},
    ];
    leaders.sort((a, b) => (b['pts'] as int).compareTo(a['pts'] as int));

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          color: kDeepForest,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFFD1FAE5),
                  backgroundImage: hasAv ? FileImage(File(_regAvatarPath!)) : null,
                  onBackgroundImageError: hasAv ? (_, __) {} : null,
                  child: hasAv ? null : Icon(Icons.person, color: activeColor, size: 26),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _dot(activeColor, size: 11),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _currentAlias,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_admin) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(4)),
                              child: const Text('YÖNETİCİ', style: TextStyle(fontSize: 9, color: Colors.black, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _isGuest
                            ? '2 • Misafir (Kayıt, puan ve mail yok)'
                            : '${_modeLabel(_accountMode)} • ${rankTitle(_myPoints)}',
                        style: const TextStyle(color: Color(0xFFA7F3D0), fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Hesap Türü', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kDeepForest)),
            TextButton.icon(
              onPressed: _authBusy
                  ? null
                  : () {
                      if (_admin) {
                        setState(() {
                          _admin = false;
                          _district = _gpsDistrict;
                        });
                        _snack('Yönetici modundan çıkıldı.');
                      } else {
                        _authenticateAdminWithFingerprint();
                      }
                    },
              icon: Icon(_admin ? Icons.lock_open : Icons.fingerprint, size: 18),
              label: Text(
                _admin ? 'Yönetici Çıkış' : (_authBusy ? 'Okutuluyor...' : 'Parmak İzi'),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: _modeTint(_accountMode),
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
                  child: Row(
                    children: [
                      _dot(_modeColor(AccountMode.registered)),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text('1. Kayıtlı Kullanıcı (Nick ile)', overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
                DropdownMenuItem(
                  value: 'guest',
                  child: Row(
                    children: [
                      _dot(_modeColor(AccountMode.guest)),
                      const SizedBox(width: 8),
                      const Text('2. Misafir', style: TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                DropdownMenuItem(
                  value: 'admin',
                  child: Row(
                    children: [
                      Icon(_admin ? Icons.admin_panel_settings : Icons.fingerprint, size: 17, color: kDeepForest),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _admin ? 'Yönetici Modu (Açık • $pendingCount)' : 'Yönetici Girişi (Parmak İzi)',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600, color: kDeepForest),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              onChanged: (v) async {
                if (v == null) return;
                if (v == 'admin') {
                  if (_admin) {
                    setState(() {
                      _admin = false;
                      _district = _gpsDistrict;
                    });
                    _snack('Yönetici modundan çıkıldı.');
                  } else {
                    await _authenticateAdminWithFingerprint();
                  }
                  return;
                }
                setState(() => _accountMode = v == 'registered' ? AccountMode.registered : AccountMode.guest);
                await _saveAccount();
              },
            ),
          ),
        ),
        if (_accountMode == AccountMode.guest)
          Card(
            margin: const EdgeInsets.only(top: 10),
            color: const Color(0xFFFFF7ED),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFFB923C)),
            ),
            child: const Padding(
              padding: EdgeInsets.all(11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Misafir Modu (Kayıtsız)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF9A3412)),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '• Misafir için kayıt, profil, takip kodu veya kişisel bilgi yoktur.\n'
                    '• Kamusal sorun bildirimi ve istek gönderebilirsiniz (yazarak veya konuşarak); yönetici onayından sonra yayınlanır.\n'
                    '• Puan, sıralama, onay/teşekkür, çözüm fotoğrafı ve e-posta yoktur; yayınlanan kamusal sorun ve istekler görünür.\n'
                    '• Metinde T.C., telefon, e-posta veya plaka varsa otomatik gizlenir.',
                    style: TextStyle(fontSize: 11, height: 1.35, color: Color(0xFF7C2D12)),
                  ),
                ],
              ),
            ),
          ),
        if (_accountMode == AccountMode.registered)
          Card(
            margin: const EdgeInsets.only(top: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Kayıt Bilgileri', style: TextStyle(fontWeight: FontWeight.bold, color: kDeepForest)),
                  const SizedBox(height: 3),
                  const Text(
                    'Ad soyad, telefon ve e-posta gizlidir; kamuda yalnızca nick ve isteğe bağlı profil resmi görünür.',
                    style: TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _pickAvatar(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 16),
                        label: const Text('Galeriden Resim'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _pickAvatar(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 16),
                        label: const Text('Kamera'),
                      ),
                      if (_regAvatarPath != null)
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () async {
                            setState(() => _regAvatarPath = null);
                            await _saveAccount();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _regNameCtrl,
                    decoration: const InputDecoration(labelText: 'Adı Soyadı * (Gizli)', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _regPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Telefon Numarası * (Gizli)', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _regNickCtrl,
                    decoration: const InputDecoration(labelText: 'Nick / Takma İsim * (Herkese Açık)', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _regEmailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'E-posta Adresi (İsteğe Bağlı • Gizli)', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(onPressed: _saveRegisteredProfile, child: const Text('Profili Kaydet')),
                ],
              ),
            ),
          ),
        if (!_isGuest) ...[
          const SizedBox(height: 12),
          const Text('En Aktif Vatandaş Denetçileri', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kDeepForest)),
          ...leaders.map(
            (u) => ListTile(
              dense: true,
              leading: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dot(_modeColor(u['mode'] as AccountMode), size: 10),
                  const SizedBox(width: 6),
                  const Icon(Icons.emoji_events, color: kDeepForest, size: 19),
                ],
              ),
              title: Text(u['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(rankTitle(u['pts'] as int), style: const TextStyle(fontSize: 11)),
            ),
          ),
        ],
        const Divider(),
        Card(
          color: const Color(0xFFF0FDF4),
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFF86EFAC))),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.language, color: kDeepForest, size: 18),
                    SizedBox(width: 6),
                    Text('Web Portalı Entegrasyonu', style: TextStyle(fontWeight: FontWeight.bold, color: kDeepForest)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  (_siteBaseUrl().isNotEmpty
                          ? '${_siteBaseUrl()}${_lastSiteSync.isNotEmpty ? '\nSon eşitleme: $_lastSiteSync' : ''}'
                          : 'Henüz web sitesi bağlanmadı.') +
                      (isValidEmail(_maviGozEmail) ? '\nmaviGÖZ iletim maili: $_maviGozEmail' : ''),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade800),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFD1FAE5),
                        foregroundColor: kDeepForest,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: _syncingSite ? null : _syncWithWebsite,
                      icon: const Icon(Icons.cloud_sync_outlined, size: 15),
                      label: Text(_syncingSite ? 'Eşitleniyor...' : 'Siteden Güncelle', style: const TextStyle(fontSize: 12)),
                    ),
                    if (!_isGuest)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: _openSiteSettingsDialog,
                        icon: const Icon(Icons.settings, size: 15),
                        label: const Text('Site Ayarı', style: TextStyle(fontSize: 12)),
                      ),
                    if (_siteBaseUrl().isNotEmpty)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: () => _openExternalUrl(_siteBaseUrl()),
                        icon: const Icon(Icons.open_in_new, size: 15),
                        label: const Text('Siteyi Aç', style: TextStyle(fontSize: 12)),
                      ),
                    if (_admin) ...[
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: _openMaviGozEmailDialog,
                        icon: const Icon(Icons.alternate_email, size: 15),
                        label: const Text('maviGÖZ Mail', style: TextStyle(fontSize: 12)),
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.amber.shade100,
                          foregroundColor: Colors.brown.shade900,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: _exportApprovedPublicJson,
                        icon: const Icon(Icons.code, size: 15),
                        label: const Text('Onaylıları JSON Kopyala', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(10)),
          child: const Text(
            'Resmi Kurum Bilgilendirmesi: maviGÖZ halkın sesi resmi bir devlet kurumu uygulaması değildir ve herhangi bir kamu kurumunu temsil etmez. Bağımsız vatandaş denetim platformudur.',
            style: TextStyle(fontSize: 11, color: kDeepForest, fontWeight: FontWeight.w600),
          ),
        ),
        if (_accountMode == AccountMode.registered || _regName.isNotEmpty || _regPhone.isNotEmpty || _regNick.isNotEmpty)
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text('Hesabımı Kalıcı Olarak Sil', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
            subtitle: const Text('Ad soyad, telefon, nick, e-posta ve profil resmini sil', style: TextStyle(fontSize: 11)),
            onTap: () => showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Hesabı Sil'),
                content: const Text('Kayıtlı tüm profil verileriniz kalıcı olarak silinecektir. Onaylıyor musunuz?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      setState(() {
                        _regName = '';
                        _regPhone = '';
                        _regNick = '';
                        _regEmail = '';
                        _regAvatarPath = null;
                        _regNameCtrl.clear();
                        _regPhoneCtrl.clear();
                        _regNickCtrl.clear();
                        _regEmailCtrl.clear();
                        _accountMode = AccountMode.guest;
                      });
                      await _saveAccount();
                      try {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.remove(_kUserStateKey);
                      } catch (_) {}
                      _snack('Hesap verileriniz temizlendi.');
                    },
                    child: const Text('Sil'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}