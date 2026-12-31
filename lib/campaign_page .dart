import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'core.dart';

class GuideCategoryMeta {
  final String key;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color softBg;
  final String searchTerm;

  const GuideCategoryMeta({
    required this.key,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.softBg,
    required this.searchTerm,
  });
}

const List<GuideCategoryMeta> kGuideCategories = [
  GuideCategoryMeta(
    key: 'eczane',
    label: 'Nöbetçi Eczane',
    subtitle: 'Eczaneler & güncel liste',
    icon: Icons.local_pharmacy_outlined,
    color: Color(0xFFDC2626),
    softBg: Color(0xFFFEE2E2),
    searchTerm: 'nöbetçi eczane',
  ),
  GuideCategoryMeta(
    key: 'gezi',
    label: 'Gezi Yerleri',
    subtitle: 'Park, müze & seyir',
    icon: Icons.park_outlined,
    color: Color(0xFF059669),
    softBg: Color(0xFFD1FAE5),
    searchTerm: 'gezilecek yerler',
  ),
  GuideCategoryMeta(
    key: 'restoran',
    label: 'Restoranlar',
    subtitle: 'Lokanta & yemek yerleri',
    icon: Icons.restaurant_outlined,
    color: Color(0xFFEA580C),
    softBg: Color(0xFFFFEDD5),
    searchTerm: 'iyi restoranlar',
  ),
  GuideCategoryMeta(
    key: 'kafe',
    label: 'Kafeler',
    subtitle: 'Kahve & buluşma noktaları',
    icon: Icons.local_cafe_outlined,
    color: Color(0xFF7C2D12),
    softBg: Color(0xFFFEF3C7),
    searchTerm: 'kafeler',
  ),
  GuideCategoryMeta(
    key: 'otel',
    label: 'Oteller',
    subtitle: 'Konaklama & pansiyon',
    icon: Icons.hotel_outlined,
    color: Color(0xFF4338CA),
    softBg: Color(0xFFE0E7FF),
    searchTerm: 'oteller',
  ),
  GuideCategoryMeta(
    key: 'avm',
    label: 'Alışveriş Merkezleri',
    subtitle: 'AVM & mağaza merkezleri',
    icon: Icons.shopping_bag_outlined,
    color: Color(0xFF7C3AED),
    softBg: Color(0xFFEDE9FE),
    searchTerm: 'alışveriş merkezi AVM',
  ),
];

GuideCategoryMeta guideMetaFor(String rawKey) {
  final k = normalizeGuideCategory(rawKey);
  for (final m in kGuideCategories) {
    if (m.key == k) return m;
  }
  return kGuideCategories[1];
}

String normalizeGuideCategory(String? raw) {
  final s = (raw ?? '').trim().toLowerCase();
  if (s.contains('eczan') || s.contains('pharm')) return 'eczane';
  if (s.contains('avm') || s.contains('alışveriş') || s.contains('alisveris') || s.contains('mall')) return 'avm';
  if (s.contains('gez') || s.contains('park') || s.contains('tarih') || s.contains('turizm')) return 'gezi';
  if (s.contains('restor') || s.contains('lokant') || s.contains('yemek') || s.contains('restaur')) return 'restoran';
  if (s.contains('kafe') || s.contains('cafe') || s.contains('kahve')) return 'kafe';
  if (s.contains('otel') || s.contains('hotel') || s.contains('konak')) return 'otel';
  return 'gezi';
}

class GuidePlace {
  final String id;
  final String category; // eczane | gezi | restoran | kafe | otel | avm
  final String name;
  final String description;
  final String district;
  final double lat;
  final double lng;
  final String? address;
  final String? phone;
  final String? hours;
  final String? url;
  final String? expiresAt;
  final bool isSample;
  final bool isLiveOsm;
  final bool featured;
  bool adminApproved;

  GuidePlace({
    required this.id,
    required this.category,
    required this.name,
    required this.description,
    required this.district,
    required this.lat,
    required this.lng,
    this.address,
    this.phone,
    this.hours,
    this.url,
    this.expiresAt,
    this.isSample = false,
    this.isLiveOsm = false,
    this.featured = false,
    this.adminApproved = true,
  });

  bool get isExpired {
    final raw = expiresAt?.trim() ?? '';
    if (raw.isEmpty) return false;
    final exp = parseExpiry(raw);
    return exp == null || exp.isBefore(DateTime.now());
  }

  bool get isLive => adminApproved && !isExpired;

  Map<String, dynamic> toJson() {
    final out = <String, dynamic>{
      'id': id,
      'category': category,
      'name': name,
      'description': description,
      'district': district,
      'lat': lat,
      'lng': lng,
      'adminApproved': adminApproved,
    };
    if (address != null && address!.trim().isNotEmpty) out['address'] = address!.trim();
    if (phone != null && phone!.trim().isNotEmpty) out['phone'] = phone!.trim();
    if (hours != null && hours!.trim().isNotEmpty) out['hours'] = hours!.trim();
    if (url != null && url!.trim().isNotEmpty) out['url'] = url!.trim();
    if (expiresAt != null && expiresAt!.trim().isNotEmpty) out['expiresAt'] = expiresAt!.trim();
    if (isSample) out['isSample'] = true;
    if (featured) out['featured'] = true;
    return out;
  }

  factory GuidePlace.fromMap(Map m) {
    final distRaw = m['district']?.toString().trim() ?? '';
    final dist = distRaw.isNotEmpty ? distRaw : 'Arnavutköy';
    final fallback = kDistrictCenters[dist] ?? [41.1856, 28.7412];
    final lat = parseCoord(m['lat']) ?? fallback[0];
    final lng = parseCoord(m['lng']) ?? fallback[1];
    final expRaw = m['expiresAt']?.toString().trim();
    return GuidePlace(
      id: m['id']?.toString().trim().isNotEmpty == true
          ? m['id'].toString().trim()
          : 'gp_${DateTime.now().millisecondsSinceEpoch}',
      category: normalizeGuideCategory(m['category']?.toString()),
      name: m['name']?.toString().trim() ?? '',
      description: m['description']?.toString().trim() ?? '',
      district: dist,
      lat: lat,
      lng: lng,
      address: m['address']?.toString().trim(),
      phone: m['phone']?.toString().trim(),
      hours: m['hours']?.toString().trim(),
      url: m['url']?.toString().trim(),
      expiresAt: (expRaw != null && expRaw.isNotEmpty) ? expRaw : null,
      isSample: m['isSample'] == true,
      featured: m['featured'] == true,
      adminApproved: m['adminApproved'] != false,
    );
  }
}

final Map<String, List<GuidePlace>> _gOsmCache = {};

double _approxMeters(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  final dLat = (lat2 - lat1) * math.pi / 180.0;
  final dLng = (lng2 - lng1) * math.pi / 180.0;
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1 * math.pi / 180.0) *
          math.cos(lat2 * math.pi / 180.0) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return 2 * r * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

String _overpassQueryFor(String catKey, double lat, double lng, int radiusM) {
  final la = lat.toStringAsFixed(5);
  final lo = lng.toStringAsFixed(5);
  String body;
  switch (catKey) {
    case 'eczane':
      body = 'nwr["amenity"="pharmacy"]["name"](around:$radiusM,$la,$lo);';
      break;
    case 'gezi':
      body =
          'nwr["tourism"~"^(attraction|museum|viewpoint|monument|gallery)\$"]["name"](around:$radiusM,$la,$lo);'
          'nwr["historic"~"^(castle|monument|memorial|ruins|fort)\$"]["name"](around:$radiusM,$la,$lo);'
          'nwr["leisure"~"^(park|nature_reserve|garden)\$"]["name"](around:$radiusM,$la,$lo);';
      break;
    case 'restoran':
      body = 'nwr["amenity"~"^(restaurant|fast_food)\$"]["name"](around:$radiusM,$la,$lo);';
      break;
    case 'kafe':
      body = 'nwr["amenity"~"^(cafe|ice_cream)\$"]["name"](around:$radiusM,$la,$lo);';
      break;
    case 'otel':
      body = 'nwr["tourism"~"^(hotel|motel|guest_house|hostel|apartment)\$"]["name"](around:$radiusM,$la,$lo);';
      break;
    case 'avm':
      body = 'nwr["shop"~"^(mall|department_store)\$"]["name"](around:$radiusM,$la,$lo);';
      break;
    default:
      body = 'nwr["tourism"="attraction"]["name"](around:$radiusM,$la,$lo);';
  }
  return '[out:json][timeout:10];($body);out center 35;';
}

Future<List<GuidePlace>?> _fetchLiveOsmPlaces({
  required String catKey,
  required String district,
  required LatLng center,
  required int radiusM,
}) async {
  final ql = _overpassQueryFor(catKey, center.latitude, center.longitude, radiusM);
  const endpoints = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.private.coffee/api/interpreter',
  ];

  for (final ep in endpoints) {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 9);
    try {
      final uri = Uri.parse(ep);
      final req = await client.postUrl(uri).timeout(const Duration(seconds: 9));
      req.headers.set(HttpHeaders.userAgentHeader, 'maviGOZ/1.0 (civic-guide)');
      req.headers.contentType = ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
      final encoded = utf8.encode('data=${Uri.encodeQueryComponent(ql)}');
      req.contentLength = encoded.length;
      req.add(encoded);
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode < 200 || res.statusCode >= 300) continue;
      final bytes = <int>[];
      await for (final chunk in res.timeout(const Duration(seconds: 12))) {
        bytes.addAll(chunk);
        if (bytes.length > 768000) break;
      }
      final raw = utf8.decode(bytes, allowMalformed: true);
      final decoded = jsonDecode(raw);
      if (decoded is! Map || decoded['elements'] is! List) continue;
      final elements = decoded['elements'] as List;

      final out = <GuidePlace>[];
      final seenNames = <String>{};
      for (final el in elements) {
        if (el is! Map) continue;
        final tags = el['tags'];
        if (tags is! Map) continue;
        final name = tags['name']?.toString().trim() ?? '';
        if (name.length < 2) continue;

        double? lat = parseCoord(el['lat']);
        double? lng = parseCoord(el['lon']);
        if (lat == null || lng == null) {
          final c = el['center'];
          if (c is Map) {
            lat = parseCoord(c['lat']);
            lng = parseCoord(c['lon']);
          }
        }
        if (lat == null || lng == null) continue;

        final normName = name.toLowerCase();
        if (seenNames.contains(normName)) continue;
        seenNames.add(normName);

        final street = tags['addr:street']?.toString().trim() ?? '';
        final house = tags['addr:housenumber']?.toString().trim() ?? '';
        final suburb = tags['addr:suburb']?.toString().trim() ?? tags['addr:neighbourhood']?.toString().trim() ?? '';
        final addrParts = <String>[
          if (suburb.isNotEmpty) suburb,
          if (street.isNotEmpty) (house.isNotEmpty ? '$street No:$house' : street),
        ];
        final phone = (tags['phone'] ?? tags['contact:phone'])?.toString().trim();
        final hours = tags['opening_hours']?.toString().trim();
        final website = (tags['website'] ?? tags['contact:website'])?.toString().trim();
        final desc = catKey == 'eczane'
            ? 'OpenStreetMap eczane kaydı. Günlük nöbet durumunu gitmeden önce doğrulayın.'
            : (tags['cuisine']?.toString().trim().isNotEmpty == true
                ? 'Mutfak: ${tags['cuisine']}'
                : (tags['description']?.toString().trim() ?? 'OpenStreetMap canlı harita kaydı.'));

        out.add(GuidePlace(
          id: 'osm_${el['type'] ?? 'n'}_${el['id'] ?? out.length}',
          category: catKey,
          name: name,
          description: desc,
          district: district == 'Tüm İstanbul' ? 'İstanbul' : district,
          lat: lat,
          lng: lng,
          address: addrParts.isEmpty ? null : addrParts.join(', '),
          phone: (phone != null && phone.isNotEmpty) ? phone : null,
          hours: (hours != null && hours.isNotEmpty) ? hours : null,
          url: (website != null && website.isNotEmpty) ? website : null,
          isLiveOsm: true,
          adminApproved: true,
        ));
      }

      out.sort((a, b) => _approxMeters(center.latitude, center.longitude, a.lat, a.lng)
          .compareTo(_approxMeters(center.latitude, center.longitude, b.lat, b.lng)));
      return out.length > 30 ? out.sublist(0, 30) : out;
    } catch (_) {
      continue;
    } finally {
      client.close(force: true);
    }
  }
  return null;
}

class CampaignMapPage extends StatefulWidget {
  final String district;
  final LatLng gps;
  final bool isAdmin;
  final List<CampaignItem> campaigns;
  final Future<void> Function() onSave;
  final List<GuidePlace>? guidePlaces;
  final Future<void> Function()? onSaveGuide;
  final String initialCategory;

  const CampaignMapPage({
    super.key,
    required this.district,
    required this.gps,
    required this.isAdmin,
    required this.campaigns,
    required this.onSave,
    this.guidePlaces,
    this.onSaveGuide,
    this.initialCategory = 'hub',
  });

  @override
  State<CampaignMapPage> createState() => _CampaignMapPageState();
}

class _CampaignMapPageState extends State<CampaignMapPage> {
  final List<GuidePlace> _fallbackGuide = [];
  List<GuidePlace> get _guide => widget.guidePlaces ?? _fallbackGuide;

  @override
  void initState() {
    super.initState();
    const validMapKeys = {'all', 'eczane', 'gezi', 'restoran', 'kafe', 'otel', 'avm', 'firsat'};
    if (validMapKeys.contains(widget.initialCategory)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _openCategoryMap(widget.initialCategory);
      });
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _saveGuide() async {
    if (widget.onSaveGuide != null) {
      await widget.onSaveGuide!();
    } else if (mounted) {
      setState(() {});
    }
  }

  bool _matchesDistrict(String itemDistrict) =>
      widget.district == 'Tüm İstanbul' || itemDistrict == widget.district;

  int _countRealGuide(String cat) => _guide
      .where((g) => g.category == cat && g.isLive && !g.isSample && _matchesDistrict(g.district))
      .length;

  int _countLiveCampaigns() =>
      widget.campaigns.where((c) => c.isLive && _matchesDistrict(c.district)).length;

  String get _scopeLabel => widget.district == 'Tüm İstanbul' ? 'Tüm İstanbul' : 'İstanbul / ${widget.district}';

  void _openCategoryMap(String catKey) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DiscoverCategoryMapPage(
          categoryKey: catKey,
          district: widget.district,
          gps: widget.gps,
          isAdmin: widget.isAdmin,
          campaigns: widget.campaigns,
          guidePlaces: _guide,
          onSaveCampaigns: widget.onSave,
          onSaveGuide: _saveGuide,
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _copyJson(Object data, String okMsg) {
    Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)));
    _snack(okMsg);
  }

  void _openAddChooser() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('Keşfet’e Ne Eklemek İstiyorsunuz?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kDeepForest)),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.place_outlined, color: kDeepForest),
              title: const Text('Rehber Noktası Ekle'),
              subtitle: const Text('Eczane, gezi, restoran, kafe, otel veya AVM', style: TextStyle(fontSize: 11.5)),
              onTap: () {
                Navigator.pop(ctx);
                _openAddGuideDialog(
                  context: context,
                  district: widget.district,
                  gps: widget.gps,
                  guide: _guide,
                  onSaved: () async {
                    await _saveGuide();
                    if (mounted) setState(() {});
                  },
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.local_offer_outlined, color: kCampaignBlue),
              title: const Text('Sponsorlu Fırsat / Kampanya Ekle'),
              subtitle: const Text('Süresi bitince otomatik gizlenen esnaf fırsatı', style: TextStyle(fontSize: 11.5)),
              onTap: () {
                Navigator.pop(ctx);
                _openAddCampaignDialog(
                  context: context,
                  district: widget.district,
                  gps: widget.gps,
                  campaigns: widget.campaigns,
                  onSaved: () async {
                    await widget.onSave();
                    if (mounted) setState(() {});
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _hubCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color softBg,
    required String badgeText,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 1.5,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withAlpha(110), width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: softBg,
                    child: Icon(icon, color: color, size: 22),
                  ),
                  Icon(Icons.map_outlined, size: 17, color: color.withAlpha(190)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color, height: 1.15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: Colors.grey.shade700),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(color: softBg, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  badgeText,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cmpCount = _countLiveCampaigns();
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Keşfet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(_scopeLabel, style: const TextStyle(fontSize: 11, color: Color(0xFFD1FAE5))),
          ],
        ),
        actions: [
          if (widget.isAdmin) ...[
            IconButton(
              tooltip: 'Rehber JSON Kopyala (docs/rehber.json)',
              icon: const Icon(Icons.code, size: 21),
              onPressed: () {
                final real = _guide.where((g) => !g.isSample).map((g) => g.toJson()).toList();
                final target = real.isNotEmpty ? real : _guide.map((g) => g.toJson()).toList();
                _copyJson(target, '${target.length} rehber kaydı JSON olarak kopyalandı.');
              },
            ),
            IconButton(
              tooltip: 'Yeni Nokta / Fırsat Ekle',
              icon: const Icon(Icons.add_circle_outline, size: 22),
              onPressed: _openAddChooser,
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFD1FAE5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF34D399)),
            ),
            child: const Row(
              children: [
                Icon(Icons.explore, color: kDeepForest, size: 22),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Bir kategori seçin; harita doğrudan açılır, işaretçiler yeri ve adıyla birlikte harita üzerinde gösterilir.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kDeepForest, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.18,
            children: [
              ...kGuideCategories.map((m) {
                final realCount = _countRealGuide(m.key);
                final badge = realCount > 0 ? '$realCount kayıt + canlı' : 'Haritada canlı aç';
                return _hubCard(
                  icon: m.icon,
                  title: m.label,
                  subtitle: m.subtitle,
                  color: m.color,
                  softBg: m.softBg,
                  badgeText: badge,
                  onTap: () => _openCategoryMap(m.key),
                );
              }),
              _hubCard(
                icon: Icons.local_offer_outlined,
                title: 'Fırsatlar',
                subtitle: 'Yerel işletme kampanyaları',
                color: kCampaignBlue,
                softBg: const Color(0xFFE0F2FE),
                badgeText: '$cmpCount aktif fırsat',
                onTap: () => _openCategoryMap('firsat'),
              ),
              _hubCard(
                icon: Icons.newspaper_outlined,
                title: 'Basın',
                subtitle: 'Yerel & ulusal haberler',
                color: const Color(0xFF0F766E),
                softBg: const Color(0xFFCCFBF1),
                badgeText: 'Basın & Duyuru',
                onTap: () async {
                  final uri = Uri.parse(
                    'https://www.google.com/search?q=${Uri.encodeComponent('${widget.district} haberleri')}',
                  );
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
              ),
              _hubCard(
                icon: Icons.share_outlined,
                title: 'Sosyal Medya',
                subtitle: 'Topluluk & duyuru hesapları',
                color: const Color(0xFFBE123C),
                softBg: const Color(0xFFFFE4E6),
                badgeText: 'Sosyal Ağlar',
                onTap: () async {
                  final uri = Uri.parse(
                    'https://www.google.com/search?q=${Uri.encodeComponent('maviGÖZ halkın sesi ${widget.district}')}',
                  );
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
              ),
              _hubCard(
                icon: Icons.account_balance_outlined,
                title: 'Arnavutköy Belediyesi',
                subtitle: 'Resmi site & duyurular',
                color: kDeepForest,
                softBg: const Color(0xFFD1FAE5),
                badgeText: 'arnavutkoy.bel.tr',
                onTap: () async {
                  final uri = Uri.parse('https://www.arnavutkoy.bel.tr');
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Not: Nöbetçi eczaneler günlük değiştiği için haritada eczane noktalarıyla birlikte güncel nöbetçi arama bağlantıları da açılır.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }
}

class DiscoverCategoryMapPage extends StatefulWidget {
  final String categoryKey; // eczane | gezi | restoran | kafe | otel | avm | firsat | all
  final String district;
  final LatLng gps;
  final bool isAdmin;
  final List<CampaignItem> campaigns;
  final List<GuidePlace> guidePlaces;
  final Future<void> Function() onSaveCampaigns;
  final Future<void> Function() onSaveGuide;

  const DiscoverCategoryMapPage({
    super.key,
    required this.categoryKey,
    required this.district,
    required this.gps,
    required this.isAdmin,
    required this.campaigns,
    required this.guidePlaces,
    required this.onSaveCampaigns,
    required this.onSaveGuide,
  });

  @override
  State<DiscoverCategoryMapPage> createState() => _DiscoverCategoryMapPageState();
}

class _DiscoverCategoryMapPageState extends State<DiscoverCategoryMapPage> {
  final MapController _mapCtrl = MapController();
  bool _loadingLive = false;
  bool _liveFailed = false;
  bool _fullMap = false;
  List<GuidePlace> _livePlaces = [];

  bool get _isGuideCategory => kGuideCategories.any((m) => m.key == widget.categoryKey);
  String get _scopeLabel => widget.district == 'Tüm İstanbul' ? 'İstanbul' : '${widget.district} İstanbul';

  Color get _accentColor {
    if (widget.categoryKey == 'firsat') return kCampaignBlue;
    if (widget.categoryKey == 'all') return kDeepForest;
    return guideMetaFor(widget.categoryKey).color;
  }

  String get _pageTitle {
    if (widget.categoryKey == 'firsat') return 'Fırsatlar';
    if (widget.categoryKey == 'all') return 'Tüm Noktalar';
    return guideMetaFor(widget.categoryKey).label;
  }

  IconData get _accentIcon {
    if (widget.categoryKey == 'firsat') return Icons.local_offer;
    if (widget.categoryKey == 'all') return Icons.place;
    return guideMetaFor(widget.categoryKey).icon;
  }

  LatLng get _searchCenter {
    if (widget.district == 'Tüm İstanbul') return widget.gps;
    final c = kDistrictCenters[widget.district];
    if (c != null && c.length == 2) return LatLng(c[0], c[1]);
    return widget.gps;
  }

  int get _searchRadiusM => widget.district == 'Tüm İstanbul' ? 2500 : 4500;

  @override
  void initState() {
    super.initState();
    if (_isGuideCategory) {
      _loadLivePlaces(force: false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _loadLivePlaces({required bool force}) async {
    if (!_isGuideCategory) return;
    final cacheKey = '${widget.categoryKey}|${widget.district}';
    if (!force && _gOsmCache.containsKey(cacheKey)) {
      setState(() {
        _livePlaces = _gOsmCache[cacheKey]!;
        _loadingLive = false;
        _liveFailed = false;
      });
      _moveMapToFirst();
      return;
    }
    setState(() {
      _loadingLive = true;
      _liveFailed = false;
    });
    final res = await _fetchLiveOsmPlaces(
      catKey: widget.categoryKey,
      district: widget.district,
      center: _searchCenter,
      radiusM: _searchRadiusM,
    );
    if (!mounted) return;
    if (res != null) {
      _gOsmCache[cacheKey] = res;
      setState(() {
        _livePlaces = res;
        _loadingLive = false;
        _liveFailed = false;
      });
      _moveMapToFirst();
    } else {
      setState(() {
        _loadingLive = false;
        _liveFailed = true;
      });
    }
  }

  void _moveMapToFirst() {
    final gPins = _visibleGuidePlaces.where((g) => g.isLive).toList();
    final cPins = _visibleCampaigns.where((c) => c.isLive).toList();
    LatLng? target;
    if (gPins.isNotEmpty) {
      target = LatLng(gPins.first.lat, gPins.first.lng);
    } else if (cPins.isNotEmpty) {
      target = LatLng(cPins.first.lat, cPins.first.lng);
    }
    if (target != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        try {
          _mapCtrl.move(target!, widget.district == 'Tüm İstanbul' ? 12.5 : 14.0);
        } catch (_) {}
      });
    }
  }

  void _focusLatLng(double lat, double lng) {
    try {
      _mapCtrl.move(LatLng(lat, lng), 16.0);
    } catch (_) {}
  }

  bool _matchesDistrict(String itemDistrict) =>
      widget.district == 'Tüm İstanbul' || itemDistrict == widget.district;

  List<GuidePlace> get _curatedGuide {
    if (widget.categoryKey == 'firsat') return const [];
    return widget.guidePlaces
        .where((g) =>
            (widget.categoryKey == 'all' || g.category == widget.categoryKey) &&
            (widget.isAdmin || g.isLive) &&
            _matchesDistrict(g.district))
        .toList();
  }

  List<GuidePlace> get _visibleGuidePlaces {
    final curated = _curatedGuide;
    if (!_isGuideCategory || _livePlaces.isEmpty) return curated;
    final hasRealCurated = curated.any((g) => !g.isSample);
    final base = hasRealCurated ? curated : curated.where((g) => !g.isSample).toList();
    final merged = List<GuidePlace>.from(base);
    final seen = base.map((x) => x.name.toLowerCase()).toSet();
    for (final lp in _livePlaces) {
      if (!seen.contains(lp.name.toLowerCase())) {
        merged.add(lp);
        seen.add(lp.name.toLowerCase());
      }
    }
    return merged;
  }

  List<CampaignItem> get _visibleCampaigns {
    if (widget.categoryKey != 'firsat' && widget.categoryKey != 'all') return const [];
    return widget.campaigns
        .where((c) => (widget.isAdmin || c.isLive) && _matchesDistrict(c.district))
        .toList();
  }

  Future<void> _openExternal(String rawUrl, {String? copyFallback}) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) {
      if (copyFallback != null && copyFallback.isNotEmpty) {
        Clipboard.setData(ClipboardData(text: copyFallback));
        _snack('Kopyalandı: $copyFallback');
      }
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && copyFallback != null && copyFallback.isNotEmpty) {
        Clipboard.setData(ClipboardData(text: copyFallback));
        _snack('Açılamadı, kopyalandı: $copyFallback');
      }
    } catch (_) {
      if (copyFallback != null && copyFallback.isNotEmpty) {
        Clipboard.setData(ClipboardData(text: copyFallback));
        _snack('Açılamadı, kopyalandı: $copyFallback');
      }
    }
  }

  void _openMapsQuery(String q) =>
      _openExternal('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(q.trim())}', copyFallback: q.trim());

  void _openWebSearch(String q) =>
      _openExternal('https://www.google.com/search?q=${Uri.encodeComponent(q.trim())}', copyFallback: q.trim());

  void _openDirections(double lat, double lng, String name) =>
      _openExternal('https://www.google.com/maps/search/?api=1&query=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}',
          copyFallback: '$name ($lat, $lng)');

  bool _hasPhone(String? raw) => (raw ?? '').replaceAll(RegExp(r'\D'), '').length >= 10;

  void _callPhone(String phone) {
    final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.replaceAll(RegExp(r'\D'), '').length < 10) return;
    _openExternal('tel:$clean', copyFallback: phone);
  }

  Widget _labeledMarker({
    required String name,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    // Pin circle sits at the exact center of (164 x 86); name label floats right above it.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            bottom: 60,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 152),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color, width: 1.4),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 1))],
                ),
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color),
                ),
              ),
            ),
          ),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 5, offset: Offset(0, 2))],
            ),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
        ],
      ),
    );
  }

  void _openGuideDetail(GuidePlace g) {
    final meta = guideMetaFor(g.category);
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
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Chip(
                    backgroundColor: meta.softBg,
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(meta.icon, size: 14, color: meta.color),
                    label: Text(meta.label, style: TextStyle(fontSize: 11, color: meta.color, fontWeight: FontWeight.bold)),
                  ),
                  if (g.isLiveOsm)
                    const Chip(
                      backgroundColor: Color(0xFFE0F2FE),
                      visualDensity: VisualDensity.compact,
                      label: Text('Canlı Harita (OSM)', style: TextStyle(fontSize: 10.5, color: kCampaignBlue, fontWeight: FontWeight.bold)),
                    ),
                  if (g.isSample)
                    const Chip(
                      backgroundColor: Color(0xFFFEF3C7),
                      visualDensity: VisualDensity.compact,
                      label: Text('Örnek Şablon', style: TextStyle(fontSize: 10.5, color: Color(0xFF92400E), fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(g.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kDeepForest)),
              if (g.description.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(g.description, style: const TextStyle(fontSize: 13, height: 1.35)),
              ],
              const SizedBox(height: 6),
              Text('İlçe: ${g.district}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
              if (g.address != null && g.address!.isNotEmpty)
                Text('Adres: ${g.address}', style: const TextStyle(fontSize: 12, color: Colors.black87)),
              if (g.hours != null && g.hours!.isNotEmpty)
                Text('Saatler: ${g.hours}', style: const TextStyle(fontSize: 12, color: Colors.black87)),
              if (g.category == 'eczane')
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Günlük nöbetçi eczaneler değişir; gitmeden önce telefonla veya bugünün listesiyle doğrulayın.',
                    style: TextStyle(fontSize: 11, color: Color(0xFF991B1B), fontWeight: FontWeight.w600),
                  ),
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: meta.color),
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (g.isSample) {
                        _openMapsQuery('$_scopeLabel ${meta.searchTerm}');
                      } else {
                        _openDirections(g.lat, g.lng, g.name);
                      }
                    },
                    icon: const Icon(Icons.directions_outlined, size: 16),
                    label: Text(g.isSample ? 'Google Haritalar’da Ara' : 'Yol Tarifi'),
                  ),
                  if (_hasPhone(g.phone))
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _callPhone(g.phone!);
                      },
                      icon: const Icon(Icons.call, size: 16),
                      label: const Text('Ara'),
                    ),
                  if (g.url != null && g.url!.trim().startsWith('http'))
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openExternal(g.url!.trim(), copyFallback: g.url!.trim());
                      },
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('Web'),
                    ),
                  if (widget.isAdmin && !g.isLiveOsm) ...[
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert(g.toJson())));
                        _snack('Rehber kaydı JSON kopyalandı.');
                      },
                      icon: const Icon(Icons.code, size: 16),
                      label: const Text('JSON'),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        widget.guidePlaces.removeWhere((x) => x.id == g.id);
                        Navigator.pop(ctx);
                        await widget.onSaveGuide();
                        if (mounted) setState(() {});
                      },
                      icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                      label: const Text('Sil', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openCampaignDetail(CampaignItem c) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Chip(
              backgroundColor: Color(0xFFE0F2FE),
              visualDensity: VisualDensity.compact,
              label: Text('İşletme Fırsatı / Sponsorlu', style: TextStyle(fontSize: 11, color: kCampaignBlue, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 6),
            Text(c.businessName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kDeepForest)),
            Text(c.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kCampaignBlue)),
            if (c.description.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(c.description, style: const TextStyle(fontSize: 13)),
            ],
            const SizedBox(height: 6),
            Text('İlçe: ${c.district}${c.address != null && c.address!.isNotEmpty ? ' • ${c.address}' : ''}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
            Text('Son gün: ${c.expiresAt}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: kCampaignBlue),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openDirections(c.lat, c.lng, c.businessName);
                  },
                  icon: const Icon(Icons.directions_outlined, size: 16),
                  label: const Text('Yol Tarifi'),
                ),
                if (c.url != null && c.url!.trim().startsWith('http'))
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openExternal(c.url!.trim(), copyFallback: c.url!.trim());
                    },
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Bağlantı'),
                  ),
                if (widget.isAdmin)
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      c.adminApproved = !c.adminApproved;
                      Navigator.pop(ctx);
                      await widget.onSaveCampaigns();
                      if (mounted) setState(() {});
                    },
                    icon: Icon(c.adminApproved ? Icons.visibility_off : Icons.check_circle, size: 16),
                    label: Text(c.adminApproved ? 'Pasife Al' : 'Onayla'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopStrip() {
    if (widget.categoryKey == 'eczane') {
      return Container(
        width: double.infinity,
        color: const Color(0xFFFEE2E2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Haritadaki noktalar OpenStreetMap eczaneleridir. Nöbetçi listesi her gün değiştiği için aşağıdan bugünün listesini doğrulayın.',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF991B1B)),
            ),
            const SizedBox(height: 5),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626), visualDensity: VisualDensity.compact),
                  onPressed: () => _openMapsQuery('$_scopeLabel nöbetçi eczane'),
                  icon: const Icon(Icons.map_outlined, size: 14),
                  label: const Text('Haritalar’da Nöbetçi Ara', style: TextStyle(fontSize: 11.5)),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF991B1B),
                    side: const BorderSide(color: Color(0xFFDC2626)),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => _openWebSearch('$_scopeLabel nöbetçi eczane bugün'),
                  icon: const Icon(Icons.search, size: 14),
                  label: const Text('Bugünün Listesi', style: TextStyle(fontSize: 11.5)),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (widget.categoryKey == 'firsat') {
      return Container(
        width: double.infinity,
        color: const Color(0xFFE0F2FE),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: const Text(
          'Yerel işletme fırsatları (sponsorlu). Süresi dolan kampanyalar otomatik gizlenir.',
          style: TextStyle(fontSize: 11.5, color: kRequestTeal, fontWeight: FontWeight.w600),
        ),
      );
    }

    if (!_isGuideCategory) {
      return Container(
        width: double.infinity,
        color: const Color(0xFFD1FAE5),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: const Text(
          'Kayıtlı rehber noktaları ve aktif fırsatlar. Canlı tarama için Keşfet içinden kategori seçin.',
          style: TextStyle(fontSize: 11.5, color: kDeepForest, fontWeight: FontWeight.w600),
        ),
      );
    }

    final meta = guideMetaFor(widget.categoryKey);
    String statusTxt;
    if (_loadingLive) {
      statusTxt = '$_scopeLabel için canlı noktalar yükleniyor...';
    } else if (_liveFailed) {
      statusTxt = 'Canlı harita verisi şu an alınamadı; Google Haritalar’dan arayabilirsiniz.';
    } else {
      statusTxt = '${_visibleGuidePlaces.where((g) => g.isLive).length} işaretçi haritada gösteriliyor (ad & konum).';
    }

    return Container(
      width: double.infinity,
      color: meta.softBg,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          if (_loadingLive)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: meta.color),
              ),
            ),
          Expanded(
            child: Text(
              statusTxt,
              style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w700, color: meta.color),
            ),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: meta.color),
            onPressed: () => _openMapsQuery('$_scopeLabel ${meta.searchTerm}'),
            icon: const Icon(Icons.open_in_new, size: 14),
            label: const Text('Haritalar', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final guideList = _visibleGuidePlaces;
    final guidePins = guideList.where((g) => g.isLive).toList();
    final cmpList = _visibleCampaigns;
    final cmpPins = cmpList.where((c) => c.isLive).toList();

    final markers = <Marker>[
      ...guidePins.map((g) {
        final m = guideMetaFor(g.category);
        return Marker(
          point: LatLng(g.lat, g.lng),
          width: 164,
          height: 86,
          child: _labeledMarker(
            name: g.name,
            color: m.color,
            icon: m.icon,
            onTap: () => _openGuideDetail(g),
          ),
        );
      }),
      ...cmpPins.map(
        (c) => Marker(
          point: LatLng(c.lat, c.lng),
          width: 164,
          height: 86,
          child: _labeledMarker(
            name: c.businessName,
            color: kCampaignBlue,
            icon: Icons.local_offer,
            onTap: () => _openCampaignDetail(c),
          ),
        ),
      ),
    ];

    final LatLng initialCenter = guidePins.isNotEmpty
        ? LatLng(guidePins.first.lat, guidePins.first.lng)
        : (cmpPins.isNotEmpty ? LatLng(cmpPins.first.lat, cmpPins.first.lng) : _searchCenter);

    final totalShown = guideList.length + cmpList.length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _accentColor,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_accentIcon, size: 17, color: Colors.white),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(_pageTitle, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            Text('$_scopeLabel • ${markers.length} işaretçi', style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
          if (_isGuideCategory)
            IconButton(
              tooltip: 'Canlı Yenile',
              icon: const Icon(Icons.refresh, size: 21),
              onPressed: _loadingLive ? null : () => _loadLivePlaces(force: true),
            ),
          IconButton(
            tooltip: _fullMap ? 'Listeyi Göster' : 'Haritayı Büyüt',
            icon: Icon(_fullMap ? Icons.view_agenda_outlined : Icons.fullscreen, size: 22),
            onPressed: () => setState(() => _fullMap = !_fullMap),
          ),
          if (widget.isAdmin)
            IconButton(
              tooltip: 'Yeni Kayıt Ekle',
              icon: const Icon(Icons.add_circle_outline, size: 21),
              onPressed: () {
                if (widget.categoryKey == 'firsat') {
                  _openAddCampaignDialog(
                    context: context,
                    district: widget.district,
                    gps: widget.gps,
                    campaigns: widget.campaigns,
                    onSaved: () async {
                      await widget.onSaveCampaigns();
                      if (mounted) setState(() {});
                    },
                  );
                } else {
                  _openAddGuideDialog(
                    context: context,
                    district: widget.district,
                    gps: widget.gps,
                    guide: widget.guidePlaces,
                    initialCategory: _isGuideCategory ? widget.categoryKey : 'gezi',
                    onSaved: () async {
                      await widget.onSaveGuide();
                      if (mounted) setState(() {});
                    },
                  );
                }
              },
            ),
        ],
      ),
      body: Column(
        children: [
          _buildTopStrip(),
          Expanded(
            flex: _fullMap ? 1 : 6,
            child: FlutterMap(
              mapController: _mapCtrl,
              options: MapOptions(
                initialCenter: initialCenter,
                initialZoom: widget.district == 'Tüm İstanbul' ? 12.5 : 13.8,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'org.mavigoz.app',
                ),
                MarkerLayer(markers: markers),
              ],
            ),
          ),
          if (!_fullMap)
            Expanded(
              flex: 4,
              child: Container(
                color: kMintBg,
                child: totalShown == 0
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _loadingLive
                                    ? 'Harita noktaları aranıyor...'
                                    : 'Henüz kayıtlı nokta bulunamadı.',
                                style: const TextStyle(fontSize: 13),
                              ),
                              if (!_loadingLive && _isGuideCategory) ...[
                                const SizedBox(height: 8),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(backgroundColor: _accentColor),
                                  onPressed: () => _openMapsQuery('$_scopeLabel ${guideMetaFor(widget.categoryKey).searchTerm}'),
                                  icon: const Icon(Icons.map_outlined, size: 16),
                                  label: const Text('Google Haritalar’da Göster'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                        children: [
                          ...guideList.map((g) {
                            final m = guideMetaFor(g.category);
                            return Card(
                              margin: const EdgeInsets.only(bottom: 7),
                              color: g.isLive ? Colors.white : const Color(0xFFFFF1F2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                                side: BorderSide(color: g.isLive ? m.color.withAlpha(90) : const Color(0xFFFCA5A5)),
                              ),
                              child: ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  radius: 17,
                                  backgroundColor: m.softBg,
                                  child: Icon(m.icon, size: 18, color: m.color),
                                ),
                                title: Text(
                                  g.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: kDeepForest),
                                ),
                                subtitle: Text(
                                  '${g.isLiveOsm ? 'Canlı OSM' : (g.isSample ? 'Örnek Şablon' : 'Rehber')}'
                                  '${g.address != null && g.address!.isNotEmpty ? ' • ${g.address}' : (g.description.isNotEmpty ? ' • ${g.description}' : '')}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11),
                                ),
                                trailing: IconButton(
                                  tooltip: 'Haritada Odakla',
                                  icon: Icon(Icons.my_location, size: 19, color: m.color),
                                  onPressed: () => _focusLatLng(g.lat, g.lng),
                                ),
                                onTap: () {
                                  _focusLatLng(g.lat, g.lng);
                                  _openGuideDetail(g);
                                },
                              ),
                            );
                          }),
                          ...cmpList.map((c) => Card(
                                margin: const EdgeInsets.only(bottom: 7),
                                color: c.isLive ? Colors.white : const Color(0xFFFFF1F2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                  side: BorderSide(color: c.isLive ? const Color(0xFFBAE6FD) : const Color(0xFFFCA5A5)),
                                ),
                                child: ListTile(
                                  dense: true,
                                  leading: const CircleAvatar(
                                    radius: 17,
                                    backgroundColor: Color(0xFFE0F2FE),
                                    child: Icon(Icons.local_offer, size: 17, color: kCampaignBlue),
                                  ),
                                  title: Text(
                                    '${c.businessName} — ${c.title}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: kDeepForest),
                                  ),
                                  subtitle: Text('Sponsorlu • Son gün: ${c.expiresAt}', style: const TextStyle(fontSize: 11)),
                                  trailing: IconButton(
                                    tooltip: 'Haritada Odakla',
                                    icon: const Icon(Icons.my_location, size: 19, color: kCampaignBlue),
                                    onPressed: () => _focusLatLng(c.lat, c.lng),
                                  ),
                                  onTap: () {
                                    _focusLatLng(c.lat, c.lng);
                                    _openCampaignDetail(c);
                                  },
                                ),
                              )),
                        ],
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

void _openAddGuideDialog({
  required BuildContext context,
  required String district,
  required LatLng gps,
  required List<GuidePlace> guide,
  required Future<void> Function() onSaved,
  String initialCategory = 'gezi',
}) {
  final nameCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final addrCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final hoursCtrl = TextEditingController();
  final urlCtrl = TextEditingController();
  var selCat = kGuideCategories.any((m) => m.key == initialCategory) ? initialCategory : 'gezi';
  var selDist = district == 'Tüm İstanbul' ? 'Arnavutköy' : district;
  if (!kDistrictCenters.containsKey(selDist)) selDist = 'Arnavutköy';
  var useExpiry = selCat == 'eczane';
  var selDate = DateTime.now().add(const Duration(days: 1));
  var featured = false;

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, setD) => AlertDialog(
        title: const Text('Yeni Rehber Noktası Ekle'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selCat,
                decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder(), isDense: true),
                items: kGuideCategories.map((m) => DropdownMenuItem(value: m.key, child: Text(m.label))).toList(),
                onChanged: (v) {
                  if (v != null) {
                    setD(() {
                      selCat = v;
                      if (v == 'eczane') useExpiry = true;
                    });
                  }
                },
              ),
              const SizedBox(height: 6),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Mekân / Eczane / AVM Adı *', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Kısa Açıklama', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: selDist,
                decoration: const InputDecoration(labelText: 'İlçe', border: OutlineInputBorder(), isDense: true),
                items: kDistricts.where((d) => d != 'Tüm İstanbul').map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (v) {
                  if (v != null) setD(() => selDist = v);
                },
              ),
              const SizedBox(height: 6),
              TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Adres (opsiyonel)', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Telefon (opsiyonel)', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              TextField(controller: hoursCtrl, decoration: const InputDecoration(labelText: 'Saatler (ör. 10:00–22:00)', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              TextField(controller: urlCtrl, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Web / Harita URL (opsiyonel)', border: OutlineInputBorder(), isDense: true)),
              CheckboxListTile(
                value: useExpiry,
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Bitiş tarihi ekle (eczane için önerilir)', style: TextStyle(fontSize: 12)),
                onChanged: (v) => setD(() => useExpiry = v ?? false),
              ),
              if (useExpiry)
                OutlinedButton.icon(
                  onPressed: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: ctx2,
                      initialDate: selDate,
                      firstDate: now,
                      lastDate: now.add(const Duration(days: 365)),
                    );
                    if (picked != null) setD(() => selDate = picked);
                  },
                  icon: const Icon(Icons.event, size: 16),
                  label: Text('Geçerlilik: ${fmtIsoDay(selDate)}'),
                ),
              CheckboxListTile(
                value: featured,
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Öne Çıkan olarak işaretle', style: TextStyle(fontSize: 12)),
                onChanged: (v) => setD(() => featured = v ?? false),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.length < 2) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ad alanı zorunludur.')));
                return;
              }
              final coords = kDistrictCenters[selDist] ?? [gps.latitude, gps.longitude];
              guide.insert(
                0,
                GuidePlace(
                  id: 'gp_${DateTime.now().millisecondsSinceEpoch}',
                  category: selCat,
                  name: name,
                  description: descCtrl.text.trim(),
                  district: selDist,
                  lat: coords[0],
                  lng: coords[1],
                  address: addrCtrl.text.trim().isEmpty ? null : addrCtrl.text.trim(),
                  phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                  hours: hoursCtrl.text.trim().isEmpty ? null : hoursCtrl.text.trim(),
                  url: urlCtrl.text.trim().isEmpty ? null : urlCtrl.text.trim(),
                  expiresAt: useExpiry ? fmtIsoDay(selDate) : null,
                  featured: featured,
                  adminApproved: true,
                ),
              );
              Navigator.pop(ctx);
              await onSaved();
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    ),
  );
}

void _openAddCampaignDialog({
  required BuildContext context,
  required String district,
  required LatLng gps,
  required List<CampaignItem> campaigns,
  required Future<void> Function() onSaved,
}) {
  final bizCtrl = TextEditingController();
  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final addrCtrl = TextEditingController();
  final urlCtrl = TextEditingController();
  var selDist = district == 'Tüm İstanbul' ? 'Arnavutköy' : district;
  if (!kDistrictCenters.containsKey(selDist)) selDist = 'Arnavutköy';
  var selDate = DateTime.now().add(const Duration(days: 30));

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, setD) => AlertDialog(
        title: const Text('Yeni Kampanya Ekle'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: bizCtrl, decoration: const InputDecoration(labelText: 'İşletme Adı *', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Fırsat Başlığı *', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Açıklama', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: selDist,
                decoration: const InputDecoration(labelText: 'İlçe', border: OutlineInputBorder(), isDense: true),
                items: kDistricts.where((d) => d != 'Tüm İstanbul').map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (v) {
                  if (v != null) setD(() => selDist = v);
                },
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: ctx2,
                    initialDate: selDate,
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 365)),
                  );
                  if (picked != null) setD(() => selDate = picked);
                },
                icon: const Icon(Icons.event, size: 16),
                label: Text('Bitiş Tarihi: ${fmtIsoDay(selDate)}'),
              ),
              const SizedBox(height: 6),
              TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Adres (opsiyonel)', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 6),
              TextField(controller: urlCtrl, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Bağlantı URL (opsiyonel)', border: OutlineInputBorder(), isDense: true)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () async {
              final biz = bizCtrl.text.trim();
              final title = titleCtrl.text.trim();
              if (biz.length < 2 || title.length < 3) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('İşletme adı ve fırsat başlığı zorunludur.')));
                return;
              }
              final coords = kDistrictCenters[selDist] ?? [gps.latitude, gps.longitude];
              campaigns.insert(
                0,
                CampaignItem(
                  id: 'cmp_${DateTime.now().millisecondsSinceEpoch}',
                  businessName: biz,
                  title: title,
                  description: descCtrl.text.trim(),
                  district: selDist,
                  expiresAt: fmtIsoDay(selDate),
                  lat: coords[0],
                  lng: coords[1],
                  address: addrCtrl.text.trim().isEmpty ? null : addrCtrl.text.trim(),
                  url: urlCtrl.text.trim().isEmpty ? null : urlCtrl.text.trim(),
                  adminApproved: true,
                ),
              );
              Navigator.pop(ctx);
              await onSaved();
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    ),
  );
}
