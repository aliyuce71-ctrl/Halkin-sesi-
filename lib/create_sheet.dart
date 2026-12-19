import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'core.dart';

class CreateSheet extends StatefulWidget {
  final String kind;
  final String userId;
  final String alias;
  final String district;
  final String? avatarPath;
  final String? privateContact;
  final bool isAdmin;
  final LatLng gps;
  final List<InstItem> institutions;
  final VoidCallback onAddInst;

  const CreateSheet({
    super.key,
    required this.kind,
    required this.userId,
    required this.alias,
    required this.district,
    required this.isAdmin,
    required this.gps,
    required this.institutions,
    required this.onAddInst,
    this.avatarPath,
    this.privateContact,
  });

  @override
  State<CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends State<CreateSheet> {
  final _desc = TextEditingController();
  final _picker = ImagePicker();
  final List<Offset> _blurs = [];
  String? _photo;
  String? _inst;
  late String _district;
  late String _cat;
  LatLng? _latLng;
  LatLng? _liveGps;
  double? _gpsAccuracy;
  bool _gpsLoading = false;
  bool _legalAccepted = false;
  bool _checkingImg = false;
  DateTime? _photoCapturedAt;
  AiImageCheckResult? _imgCheck;

  bool get _isReq => widget.kind == 'request';

  @override
  void initState() {
    super.initState();
    _district = widget.district == 'Tüm İstanbul' ? 'Arnavutköy' : widget.district;
    _latLng = widget.gps;
    _cat = _isReq ? 'Park & Yeşil Alan' : 'Altyapı';
    _refreshLiveGps();
  }

  @override
  void dispose() {
    _desc.dispose();
    super.dispose();
  }

  Future<void> _refreshLiveGps() async {
    setState(() => _gpsLoading = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) setState(() => _gpsLoading = false);
        return;
      }
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
        if (mounted) setState(() => _gpsLoading = false);
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final pt = LatLng(pos.latitude, pos.longitude);
      if (mounted) {
        setState(() {
          _liveGps = pt;
          _latLng = pt;
          _gpsAccuracy = pos.accuracy;
          _gpsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _gpsLoading = false);
    }
  }

  Future<void> _pickVerifiedCameraPhoto() async {
    final f = await _picker.pickImage(source: ImageSource.camera);
    if (f == null || !mounted) return;
    setState(() => _checkingImg = true);
    final res = await inspectImageAuthenticity(f.path);
    if (!mounted) return;
    if (res.blocked) {
      setState(() {
        _photo = null;
        _photoCapturedAt = null;
        _imgCheck = null;
        _blurs.clear();
        _checkingImg = false;
      });
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Görsel Kabul Edilmedi'),
          content: Text('Yapay zeka / sentetik içerik izi tespit edildi.\n\n• ${res.findings.join('\n• ')}'),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam'))],
        ),
      );
      return;
    }
    setState(() {
      _photo = f.path;
      _photoCapturedAt = DateTime.now();
      _imgCheck = res;
      _blurs.clear();
      _checkingImg = false;
    });
    if (_liveGps == null) _refreshLiveGps();
  }

  bool get _isGpsMatched {
    if (_liveGps == null || _latLng == null) return false;
    final meters = Geolocator.distanceBetween(
      _liveGps!.latitude,
      _liveGps!.longitude,
      _latLng!.latitude,
      _latLng!.longitude,
    );
    return meters <= 150;
  }

  String _defaultInst(String c) {
    if (c == 'Aydınlatma' || c == 'Aydınlatma Talebi') return electricFor(_district);
    if (c == 'Su / Kanalizasyon') return 'İSKİ';
    if (c == 'Doğalgaz') return 'İGDAŞ';
    if (c == 'Toplu Ulaşım') return 'İETT';
    return '$_district Belediyesi';
  }

  Widget _dd(String label, String value, List<String> items, ValueChanged<String?>? onChanged) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          isDense: true,
          value: value,
          items: items.map((x) => DropdownMenuItem(value: x, child: Text(x, overflow: TextOverflow.ellipsis))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dists = kDistricts.where((d) => d != 'Tüm İstanbul').toList();
    if (!dists.contains(_district)) _district = 'Arnavutköy';
    final cats = _isReq
        ? ['Park & Yeşil Alan', 'Yaya Geçidi / Trafik', 'Aydınlatma Talebi', 'Bank / Kaldırım', 'Toplu Ulaşım', 'Diğer İstek']
        : ['Altyapı', 'Aydınlatma', 'Su / Kanalizasyon', 'Doğalgaz', 'Toplu Ulaşım', 'Çevre / Çöp'];
    final names = widget.institutions.map((e) => e.name).toSet().toList();
    final activeInst = (_inst != null && names.contains(_inst)) ? _inst! : _defaultInst(_cat);
    if (!names.contains(activeInst)) names.insert(0, activeInst);
    final hasLiveCam = _photo != null && _photoCapturedAt != null;
    final matched = _isGpsMatched;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isReq ? 'Yeni Kamusal İstek (${widget.alias})' : 'Yeni Sorun Bildir (${widget.alias})',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _isReq ? kRequestTeal : kDeepForest),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: const Text(
                'Kaydınız yönetici kontrolü ve gizlilik incelemesinden sonra yayınlanır.',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF78350F)),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF34D399)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Anlık Kamera ve GPS Eşleşmesi (+10 ek puan)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kDeepForest),
                  ),
                  const Text(
                    'Yalnızca uygulama içi kameradan anlık çekim alınır. Yapay zeka izi taşıyan görseller kabul edilmez.',
                    style: TextStyle(fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 10,
                    children: [
                      Text(
                        hasLiveCam ? '✓ Anlık Kamera Çekildi' : '○ Kamera Bekliyor',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: hasLiveCam ? const Color(0xFF15803D) : Colors.orange.shade800,
                        ),
                      ),
                      Text(
                        _gpsLoading
                            ? 'GPS Alınıyor...'
                            : (matched
                                ? '✓ GPS Eşleşti${_gpsAccuracy != null ? ' (±${_gpsAccuracy!.round()} m)' : ''}'
                                : '○ GPS Eşleşmedi'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: matched ? const Color(0xFF15803D) : Colors.orange.shade800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _checkingImg ? null : _pickVerifiedCameraPhoto,
                    icon: const Icon(Icons.camera_alt),
                    label: Text(_checkingImg ? 'Taranıyor...' : (_photo == null ? (_isReq ? 'Fotoğraf (Ops.)' : 'Anlık Çek') : 'Yeniden Çek')),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _gpsLoading ? null : _refreshLiveGps,
                    icon: const Icon(Icons.my_location),
                    label: const Text('GPS Eşleştir'),
                  ),
                ),
              ],
            ),
            if (_photo != null) ...[
              const SizedBox(height: 6),
              const Text('Yüz/plaka gizlemek için fotoğrafa dokunun:', style: TextStyle(fontSize: 11, color: kDeepForest)),
              LayoutBuilder(
                builder: (_, c) {
                  final w = c.maxWidth;
                  const h = 150.0;
                  final maxX = (w - 70.0) > 0 ? w - 70.0 : 0.0;
                  return GestureDetector(
                    onTapDown: (d) => setState(
                      () => _blurs.add(Offset((d.localPosition.dx / w).clamp(0.0, 1.0), (d.localPosition.dy / h).clamp(0.0, 1.0))),
                    ),
                    child: Stack(
                      children: [
                        Image.file(File(_photo!), width: w, height: h, fit: BoxFit.cover),
                        ..._blurs.map(
                          (pt) => Positioned(
                            left: (pt.dx * w - 35.0).clamp(0.0, maxX),
                            top: (pt.dy * h - 20.0).clamp(0.0, h - 40.0),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                                child: Container(width: 70, height: 40, color: Colors.black12),
                              ),
                            ),
                          ),
                        ),
                        if (_blurs.isNotEmpty)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: FilledButton.tonal(
                              onPressed: () => setState(() => _blurs.clear()),
                              child: const Text('Sıfırla', style: TextStyle(fontSize: 11)),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              if (_imgCheck != null)
                Container(
                  margin: const EdgeInsets.only(top: 5),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _imgCheck!.suspicious ? const Color(0xFFFFFBEB) : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _imgCheck!.suspicious ? Colors.amber.shade700 : const Color(0xFF16A34A)),
                  ),
                  child: Text(
                    _imgCheck!.suspicious && _imgCheck!.findings.isNotEmpty
                        ? '${_imgCheck!.statusLabel}: ${_imgCheck!.findings.first}'
                        : _imgCheck!.statusLabel,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
            const SizedBox(height: 8),
            _dd(
              widget.isAdmin ? 'İlçe (Yönetici)' : 'İlçe (GPS Kilitli)',
              _district,
              dists,
              widget.isAdmin
                  ? (v) {
                      if (v != null) {
                        setState(() {
                          _district = v;
                          _inst = null;
                        });
                      }
                    }
                  : null,
            ),
            const SizedBox(height: 8),
            _dd(
              'Kategori',
              _cat,
              cats,
              (v) {
                if (v != null) {
                  setState(() {
                    _cat = v;
                    _inst = null;
                  });
                }
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _dd('Yetkili Kurum', activeInst, names, (v) => setState(() => _inst = v))),
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onAddInst();
                  },
                  icon: const Icon(Icons.add_business),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _desc,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: _isReq ? 'Kamusal talebinizi yazın' : 'Sorunu nesnel ifadelerle açıklayın',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: const Text(
                'Topluluk Kuralları\n'
                '• Yalnızca gerçek ve güncel sorun/istekleri paylaşın; yapay zeka ile üretilmiş, montajlanmış veya ekrandan çekilmiş görseller yasaktır.\n'
                '• Hakaret, iftira, reklam ve kişi hedef gösterme yasaktır.\n'
                '• Kişisel veriler gizlenir; yönetici kontrolünden sonra yayınlanır.\n'
                '• Acil durumlarda önce 112 / 186 / 187 hatlarını arayın.',
                style: TextStyle(fontSize: 11, height: 1.35),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: kDeepForest, width: 1.3),
              ),
              child: CheckboxListTile(
                value: _legalAccepted,
                activeColor: kDeepForest,
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                title: const Text(
                  'Topluluk Kurallarını okudum. Paylaştığım içeriğin doğruluğundan ve doğabilecek hukuki sorumluluktan bizzat sorumlu olduğumu, kaydın yönetici kontrolünden sonra yayınlanacağını kabul ediyorum.',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kDeepForest),
                ),
                onChanged: (v) => setState(() => _legalAccepted = v ?? false),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _legalAccepted
                  ? () {
                      if (_desc.text.trim().length < 5) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('En az 5 karakter açıklama girin.')),
                        );
                        return;
                      }
                      final now = DateTime.now();
                      final code = makeCode(now);
                      Navigator.pop(
                        context,
                        IssueItem(
                          id: now.millisecondsSinceEpoch.toString(),
                          code: code,
                          seal: makeSeal('$code|$_district|${_latLng?.latitude},${_latLng?.longitude}|${now.toIso8601String()}'),
                          reporterId: widget.userId,
                          district: _district,
                          category: _cat,
                          institution: activeInst,
                          description: _desc.text.trim(),
                          alias: widget.alias,
                          avatarPath: widget.avatarPath,
                          privateContact: widget.privateContact,
                          kind: widget.kind,
                          createdAt: now,
                          daysWaiting: 0,
                          status: 'pending_admin',
                          adminApproved: false,
                          confirms: 0,
                          imagePath: _photo,
                          blurZones: List.of(_blurs),
                          lat: _latLng?.latitude,
                          lng: _latLng?.longitude,
                          liveCamera: hasLiveCam,
                          gpsVerified: matched,
                          gpsAccuracy: _gpsAccuracy,
                          legalAccepted: true,
                          imageCheckStatus: _imgCheck?.statusLabel ?? 'Görsel Eklenmedi',
                          imageSuspicious: _imgCheck?.suspicious ?? false,
                          imageFindings: _imgCheck?.findings,
                        ),
                      );
                    }
                  : null,
              child: const Text('Mühürle ve Yönetici Kontrolüne Gönder'),
            ),
          ],
        ),
      ),
    );
  }
}
