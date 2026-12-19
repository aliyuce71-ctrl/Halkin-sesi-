import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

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

const Set<String> kStopWords = {
  'bir', 'var', 'yok', 'için', 'ile', 'çok', 'ama', 'veya', 'gibi',
  'olan', 'olarak', 'daha', 'kadar', 'sonra', 'önce', 'lütfen', 'bizi',
  'biz', 'tüm', 'her', 'gün', 'hafta', 'hala', 'hâlâ', 'nedeniyle',
};

String electricFor(String d) {
  if (d == 'Tüm İstanbul') return 'BEDAŞ / AYEDAŞ';
  return kAnatolian.contains(d) ? 'AYEDAŞ' : 'BEDAŞ';
}

String nearestDistrict(double lat, double lng) {
  var best = 'Arnavutköy';
  var minD = double.infinity;
  kDistrictCenters.forEach((name, coords) {
    final d = Geolocator.distanceBetween(lat, lng, coords[0], coords[1]);
    if (d < minD) {
      minD = d;
      best = name;
    }
  });
  return best;
}

String makeSeal(String raw) {
  var h = 0x811c9dc5;
  for (final b in utf8.encode('MG_TRUST::$raw')) {
    h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF;
  }
  return 'MG-OZET-${h.toRadixString(16).toUpperCase().padLeft(8, '0')}';
}

String makeCode(DateTime now) {
  return 'MG-34-${10000 + (now.millisecondsSinceEpoch % 90000)}';
}

String fmtDate(DateTime dt) {
  final day = dt.day.toString().padLeft(2, '0');
  final mon = dt.month.toString().padLeft(2, '0');
  final hr = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '$day.$mon.${dt.year} $hr:$min';
}

String fmtDay(DateTime dt) {
  final day = dt.day.toString().padLeft(2, '0');
  final mon = dt.month.toString().padLeft(2, '0');
  return '$day.$mon.${dt.year}';
}

String fmtIsoDay(DateTime dt) {
  final mon = dt.month.toString().padLeft(2, '0');
  final day = dt.day.toString().padLeft(2, '0');
  return '${dt.year}-$mon-$day';
}

DateTime? parseExpiry(String? raw) {
  if (raw == null) return null;
  final t = raw.trim();
  if (t.isEmpty) return null;
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(t)) {
    final p = t.split('-');
    final y = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    final d = int.tryParse(p[2]);
    if (y == null || m == null || d == null) return null;
    final dt = DateTime(y, m, d, 23, 59, 59);
    if (dt.year != y || dt.month != m || dt.day != d) return null;
    return dt;
  }
  return DateTime.tryParse(t);
}

double? parseCoord(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim().replaceAll(',', '.'));
  return null;
}

String rankTitle(int pts) {
  if (pts >= 100) return 'Altın Kent Denetçisi';
  if (pts >= 50) return 'Gümüş Gözlemci';
  return 'Bronz Vatandaş';
}

String normalizeTurkish(String s) {
  return s
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-zçğıöşü0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

Set<String> textTokens(String s) {
  final out = <String>{};
  final parts = normalizeTurkish(s).split(' ');
  for (final w in parts) {
    if (w.length < 3) continue;
    if (kStopWords.contains(w)) continue;
    out.add(w);
  }
  return out;
}

double jaccardSimilarity(String a, String b) {
  final ta = textTokens(a);
  final tb = textTokens(b);
  if (ta.isEmpty || tb.isEmpty) return 0.0;
  var hit = 0;
  for (final w in ta) {
    if (tb.contains(w)) hit++;
  }
  final union = ta.length + tb.length - hit;
  return union == 0 ? 0.0 : hit / union;
}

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
    (m) {
      final a = m.group(1);
      final b = m.group(2);
      if (kSafeWords.contains(a) || kSafeWords.contains(b) || kDistricts.contains(a)) {
        return m.group(0)!;
      }
      return '[İSİM GİZLENDİ]';
    },
  );
}

bool isValidEmail(String email) {
  final e = email.trim().toLowerCase();
  if (e.length > 80 || e.startsWith('.') || e.contains('..')) return false;
  if (!RegExp(r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,12}$').hasMatch(e)) {
    return false;
  }
  const badExts = ['.png', '.jpg', '.jpeg', '.gif', '.webp', '.svg', '.css', '.js', '.ico', '.pdf', '.woff'];
  const badParts = ['example.', 'sentry.', 'wixpress.', 'yourdomain', 'domain.com', 'email.com', 'schema.org', 'w3.org', 'noreply@', 'no-reply@', 'donotreply@'];
  return !badExts.any(e.endsWith) && !badParts.any(e.contains);
}

class AiImageCheckResult {
  final bool blocked;
  final bool suspicious;
  final bool hasCameraExif;
  final String statusLabel;
  final List<String> findings;

  const AiImageCheckResult({
    required this.blocked,
    required this.suspicious,
    required this.hasCameraExif,
    required this.statusLabel,
    required this.findings,
  });
}

Future<AiImageCheckResult> inspectImageAuthenticity(String path) async {
  final file = File(path);
  if (!await file.exists()) {
    return const AiImageCheckResult(
      blocked: true,
      suspicious: true,
      hasCameraExif: false,
      statusLabel: 'Dosya okunamadı',
      findings: ['Görsel dosyasına ulaşılamadı.'],
    );
  }
  final bytes = await file.readAsBytes();
  final findings = <String>[];
  final isJpeg = bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
  final isPng = bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47;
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
  return AiImageCheckResult(
    blocked: blocked,
    suspicious: suspicious,
    hasCameraExif: hasExif,
    statusLabel: label,
    findings: findings,
  );
}

class InstItem {
  final String name;
  final String area;
  final String rate;
  final String avg;
  InstItem(this.name, this.area, this.rate, this.avg);
}

class IssueItem {
  final String id;
  final String code;
  final String seal;
  final String reporterId;
  final String district;
  final String category;
  final String institution;
  final String description;
  final String alias;
  final String kind;
  final DateTime createdAt;
  final int daysWaiting;
  String status;
  bool adminApproved;
  bool pressNotified;
  int confirms;
  final String? imagePath;
  final String? imageUrl;
  final String? avatarPath;
  final String? privateContact;
  final List<Offset> blurZones;
  final double? lat;
  final double? lng;
  final double? gpsAccuracy;
  final bool liveCamera;
  final bool gpsVerified;
  final bool legalAccepted;
  final bool imageSuspicious;
  final String imageCheckStatus;
  final List<String> imageFindings;

  String? resolvedImagePath;
  String? resolvedImageUrl;
  DateTime? resolvedAt;
  bool resolvedPending;
  String? resolvedByAlias;
  bool resolvedGpsVerified;
  String resolvedImageCheckStatus;
  List<String> resolvedImageFindings;
  String? resolvedNote;
  int thanksCount;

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
    this.kind = 'issue',
    this.pressNotified = false,
    this.imagePath,
    this.imageUrl,
    this.avatarPath,
    this.privateContact,
    List<Offset>? blurZones,
    this.lat,
    this.lng,
    this.liveCamera = false,
    this.gpsVerified = false,
    this.legalAccepted = true,
    this.gpsAccuracy,
    this.imageCheckStatus = 'Görsel Eklenmedi',
    this.imageSuspicious = false,
    List<String>? imageFindings,
    this.resolvedImagePath,
    this.resolvedImageUrl,
    this.resolvedAt,
    this.resolvedPending = false,
    this.resolvedByAlias,
    this.resolvedGpsVerified = false,
    this.resolvedImageCheckStatus = '',
    List<String>? resolvedImageFindings,
    this.resolvedNote,
    this.thanksCount = 0,
  })  : blurZones = blurZones ?? [],
        imageFindings = imageFindings ?? [],
        resolvedImageFindings = resolvedImageFindings ?? [];
}

class DuplicateMatch {
  final IssueItem item;
  final double? distanceMeters;
  final double textScore;
  final String reason;

  const DuplicateMatch({
    required this.item,
    required this.distanceMeters,
    required this.textScore,
    required this.reason,
  });
}

DuplicateMatch? findLikelyDuplicate({
  required IssueItem candidate,
  required List<IssueItem> existing,
}) {
  DuplicateMatch? best;
  double bestRank = -1;

  for (final e in existing) {
    if (e.status == 'resolved') continue;
    if (e.kind != candidate.kind) continue;

    double? distMeters;
    if (candidate.lat != null && candidate.lng != null && e.lat != null && e.lng != null) {
      distMeters = Geolocator.distanceBetween(
        candidate.lat!,
        candidate.lng!,
        e.lat!,
        e.lng!,
      );
    }

    final sameDist = e.district == candidate.district;
    final sameCat = e.category == candidate.category;
    final sim = jaccardSimilarity(candidate.description, e.description);
    final exactText = normalizeTurkish(candidate.description) == normalizeTurkish(e.description);

    String? reason;
    double rank = -1;
    if (sameCat && distMeters != null && distMeters <= 100) {
      reason = 'Bu noktaya yaklaşık ${distMeters.round()} m mesafede aynı kategoride açık kayıt var.';
      rank = 2.0 + (100 - distMeters) / 100.0;
    } else if (sameDist && sameCat && (exactText || sim >= 0.45)) {
      final pct = exactText ? 100 : (sim * 100).round();
      reason = 'Aynı ilçe ve kategoride benzer bir kayıt bulundu (%$pct kelime örtüşmesi).';
      rank = 1.0 + sim;
    }

    if (reason != null && rank > bestRank) {
      bestRank = rank;
      best = DuplicateMatch(
        item: e,
        distanceMeters: distMeters,
        textScore: sim,
        reason: reason,
      );
    }
  }
  return best;
}

class CampaignItem {
  final String id;
  final String businessName;
  final String title;
  final String description;
  final String district;
  final String expiresAt;
  final double lat;
  final double lng;
  final String? address;
  final String? url;
  bool adminApproved;

  CampaignItem({
    required this.id,
    required this.businessName,
    required this.title,
    required this.description,
    required this.district,
    required this.expiresAt,
    required this.lat,
    required this.lng,
    this.address,
    this.url,
    this.adminApproved = true,
  });

  DateTime? get expiryDate => parseExpiry(expiresAt);

  bool get isExpired {
    final exp = expiryDate;
    return exp == null || exp.isBefore(DateTime.now());
  }

  bool get isLive => adminApproved && !isExpired;

  Map<String, dynamic> toJson() => {
        'id': id,
        'businessName': businessName,
        'title': title,
        'description': description,
        'district': district,
        'expiresAt': expiresAt,
        'lat': lat,
        'lng': lng,
        'address': address,
        'url': url,
        'adminApproved': adminApproved,
      };

  factory CampaignItem.fromMap(Map m) => CampaignItem(
        id: m['id']?.toString() ?? 'cmp_${DateTime.now().millisecondsSinceEpoch}',
        businessName: m['businessName']?.toString().trim() ?? '',
        title: m['title']?.toString().trim() ?? '',
        description: m['description']?.toString().trim() ?? '',
        district: m['district']?.toString().trim() ?? 'Arnavutköy',
        expiresAt: m['expiresAt']?.toString().trim() ?? '',
        lat: parseCoord(m['lat']) ?? 41.1856,
        lng: parseCoord(m['lng']) ?? 28.7412,
        address: m['address']?.toString().trim(),
        url: m['url']?.toString().trim(),
        adminApproved: m['adminApproved'] != false,
      );
}
