import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'core.dart';

class VoiceInputService {
  VoiceInputService._();
  static final VoiceInputService instance = VoiceInputService._();

  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;
  bool _available = false;
  bool _localeChecked = false;
  String? _trLocaleId;

  Object? _activeOwner;
  void Function(String status)? _activeOnStatus;
  void Function(SpeechRecognitionError error)? _activeOnError;

  bool get isListening => _speech.isListening;

  bool isOwnedBy(Object owner) => identical(_activeOwner, owner);

  String friendlyError(String code) {
    switch (code) {
      case 'error_permission':
        return 'Mikrofon izni kapalı. Telefon ayarlarından izin verin.';
      case 'error_no_match':
      case 'error_speech_timeout':
        return 'Ses anlaşılamadı. Mikrofona yaklaşıp tekrar deneyin.';
      case 'error_busy':
      case 'error_recognizer_busy':
        return 'Ses servisi şu an meşgul. Birkaç saniye sonra tekrar deneyin.';
      case 'error_network':
      case 'error_network_timeout':
        return 'Bağlantı sorunu oluştu. İnterneti kontrol edin veya Türkçe çevrimdışı ses paketini indirin.';
      case 'error_audio':
        return 'Mikrofon sesi alınamadı. Başka bir uygulama mikrofonu kullanıyor olabilir.';
      case 'error_too_many_requests':
        return 'Çok sık deneme yapıldı. Kısa süre bekleyip tekrar deneyin.';
      default:
        return 'Sesle yazma şu an kullanılamadı. Tekrar deneyin veya klavyeyle yazın.';
    }
  }

  Future<bool> _ensureInitialized() async {
    if (_initialized) return _available;
    try {
      _available = await _speech.initialize(
        onStatus: (status) {
          final cb = _activeOnStatus;
          if (cb != null) cb(status);
        },
        onError: (error) {
          final cb = _activeOnError;
          if (cb != null) cb(error);
        },
      );
      _initialized = true;
    } catch (_) {
      _available = false;
      _initialized = false;
    }
    return _available;
  }

  Future<String?> _resolveTurkishLocale() async {
    if (_localeChecked) return _trLocaleId;
    _localeChecked = true;
    try {
      final locales = await _speech.locales().timeout(const Duration(seconds: 2));
      for (final l in locales) {
        final norm = l.localeId.replaceAll('-', '_').toLowerCase();
        if (norm == 'tr_tr') {
          _trLocaleId = l.localeId;
          return _trLocaleId;
        }
      }
      for (final l in locales) {
        final norm = l.localeId.replaceAll('-', '_').toLowerCase();
        if (norm.startsWith('tr')) {
          _trLocaleId = l.localeId;
          return _trLocaleId;
        }
      }
    } catch (_) {}
    return _trLocaleId;
  }

  Future<String?> startListening({
    required Object owner,
    required void Function(SpeechRecognitionResult result) onResult,
    required void Function(String status) onStatus,
    required void Function(SpeechRecognitionError error) onError,
  }) async {
    if (_speech.isListening) {
      await _speech.stop();
    }
    _activeOwner = owner;
    _activeOnStatus = onStatus;
    _activeOnError = onError;

    final ready = await _ensureInitialized();
    if (!ready) {
      clearOwner(owner);
      return 'Ses tanıma kullanılamıyor. Mikrofon iznini ve cihazda Google ses hizmetinin açık olduğunu kontrol edin.';
    }

    final localeId = await _resolveTurkishLocale();
    if (!identical(_activeOwner, owner)) return null;

    try {
      await _speech.listen(
        onResult: (result) {
          if (identical(_activeOwner, owner)) onResult(result);
        },
        listenFor: const Duration(seconds: 55),
        pauseFor: const Duration(seconds: 5),
        localeId: localeId,
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          cancelOnError: false,
          partialResults: true,
        ),
      );
      return null;
    } catch (_) {
      clearOwner(owner);
      return 'Dinleme başlatılamadı. Tekrar deneyin veya klavyeyle yazın.';
    }
  }

  Future<void> stopFor(Object owner) async {
    if (!identical(_activeOwner, owner)) return;
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (_) {}
    clearOwner(owner);
  }

  Future<void> cancelFor(Object owner) async {
    if (!identical(_activeOwner, owner)) return;
    try {
      await _speech.cancel();
    } catch (_) {}
    clearOwner(owner);
  }

  void clearOwner(Object owner) {
    if (identical(_activeOwner, owner)) {
      _activeOwner = null;
      _activeOnStatus = null;
      _activeOnError = null;
    }
  }
}

class _VoiceDictationBar extends StatelessWidget {
  final bool listening;
  final bool starting;
  final String? message;
  final bool isError;
  final VoidCallback onToggle;

  const _VoiceDictationBar({
    required this.listening,
    required this.starting,
    required this.message,
    required this.isError,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = listening ? const Color(0xFFDC2626) : kDeepForest;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: activeBg,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                ),
                onPressed: starting ? null : onToggle,
                icon: Icon(listening ? Icons.stop_circle_outlined : Icons.mic, size: 20),
                label: Text(
                  starting
                      ? 'Mikrofon hazırlanıyor...'
                      : (listening ? 'Durdur (Dinleniyor...)' : 'Konuşarak Yaz'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
              ),
            ),
          ],
        ),
        if (listening)
          Container(
            margin: const EdgeInsets.only(top: 5),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFEF4444)),
            ),
            child: const Text(
              '● Dinleniyor... Konuşabilirsiniz. Ara verince otomatik durur, bitince metni kontrol edin.',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF991B1B)),
            ),
          )
        else if (message != null && message!.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 5),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isError ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isError ? const Color(0xFFF59E0B) : const Color(0xFF16A34A)),
            ),
            child: Text(
              message!,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isError ? const Color(0xFF78350F) : const Color(0xFF14532D),
              ),
            ),
          ),
        const Padding(
          padding: EdgeInsets.only(top: 3, bottom: 6),
          child: Text(
            'Ses kaydı saklanmaz; sadece metne çevrilir. T.C., telefon veya şifre gibi kişisel bilgileri sesle söylemeyin.',
            style: TextStyle(fontSize: 10.5, color: Colors.black54),
          ),
        ),
      ],
    );
  }
}

class CreateSheet extends StatefulWidget {
  final String kind;
  final String userId;
  final String alias;
  final String district;
  final String? avatarPath;
  final String? privateContact;
  final bool isAdmin;
  final bool isGuest;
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
    this.isGuest = false,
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

  bool _listening = false;
  bool _voiceStarting = false;
  bool _voiceIsError = false;
  String? _voiceMsg;
  String _voiceBaseText = '';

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
    VoiceInputService.instance.cancelFor(this);
    _desc.dispose();
    super.dispose();
  }

  void _applySpokenText(String spoken, {required bool isFinal}) {
    final clean = spoken.trim();
    var combined = _voiceBaseText.isEmpty
        ? clean
        : (clean.isEmpty ? _voiceBaseText : '$_voiceBaseText $clean');
    final maxChars = _isReq ? 200 : null;
    if (maxChars != null && combined.length > maxChars) {
      combined = combined.substring(0, maxChars);
      _voiceMsg = '200 karakter sınırına ulaşıldı.';
      _voiceIsError = false;
    }
    _desc.value = TextEditingValue(
      text: combined,
      selection: TextSelection.collapsed(offset: combined.length),
    );
    if (isFinal) {
      _voiceBaseText = combined;
      if (clean.isNotEmpty && _voiceMsg == null) {
        _voiceMsg = 'Ses metne eklendi. Gerekirse elle düzenleyebilirsiniz.';
        _voiceIsError = false;
      }
    }
  }

  Future<void> _toggleVoice() async {
    final voice = VoiceInputService.instance;
    if (_listening) {
      await voice.stopFor(this);
      if (mounted) {
        setState(() {
          _listening = false;
          _voiceStarting = false;
        });
      }
      return;
    }
    setState(() {
      _voiceStarting = true;
      _voiceMsg = null;
      _voiceIsError = false;
      _voiceBaseText = _desc.text.trimRight();
    });
    final err = await voice.startListening(
      owner: this,
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _applySpokenText(result.recognizedWords, isFinal: result.finalResult);
        });
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'listening') {
          setState(() {
            _listening = true;
            _voiceStarting = false;
          });
        } else if (status == 'done' || status == 'notListening') {
          voice.clearOwner(this);
          setState(() {
            _listening = false;
            _voiceStarting = false;
          });
        }
      },
      onError: (error) {
        if (!mounted) return;
        voice.clearOwner(this);
        setState(() {
          _listening = false;
          _voiceStarting = false;
          _voiceIsError = true;
          _voiceMsg = voice.friendlyError(error.errorMsg);
        });
      },
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _listening = false;
        _voiceStarting = false;
        _voiceIsError = true;
        _voiceMsg = err;
      });
    } else if (voice.isOwnedBy(this)) {
      setState(() {
        _listening = true;
        _voiceStarting = false;
      });
    }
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
    if (_listening) {
      await VoiceInputService.instance.stopFor(this);
      if (mounted) setState(() => _listening = false);
    }
    final f = await _picker.pickImage(source: ImageSource.camera, maxWidth: 960, maxHeight: 960, imageQuality: 45);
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
              widget.isGuest
                  ? (_isReq ? 'Kamusal İstek Bildir (Misafir)' : 'Kamusal Sorun Bildir (Misafir)')
                  : (_isReq ? 'Yeni Kamusal İstek (${widget.alias})' : 'Yeni Sorun Bildir (${widget.alias})'),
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
              child: Text(
                widget.isGuest
                    ? (_isReq
                        ? 'Kayıt, kişisel bilgi, puan ve e-posta yoktur. Kamusal isteğinizi konuşarak veya yazarak iletin (en fazla 200 karakter); yönetici onayından sonra yayınlanır.'
                        : 'Kayıt, kişisel bilgi, puan ve e-posta yoktur. Yalnızca kamusal sorunları yazın/konuşun; yönetici onayından sonra yayınlanır.')
                    : (_isReq
                        ? 'Konuşarak veya yazarak iletebilirsiniz (en fazla 200 karakter). Yönetici kontrolünden sonra yayınlanır.'
                        : 'Tek anlık fotoğraf eklenir; açıklamayı konuşarak veya yazarak girebilirsiniz. Yönetici kontrolünden sonra yayınlanır.'),
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF78350F)),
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
                  Text(
                    widget.isGuest
                        ? 'Tek Anlık Fotoğraf ve GPS Eşleşmesi'
                        : 'Tek Anlık Fotoğraf ve GPS Eşleşmesi (+10 ek puan)',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kDeepForest),
                  ),
                  const Text(
                    'Kayıt başına en fazla 1 fotoğraf alınır (yeniden çekince eskisinin yerini alır). Yapay zeka izi taşıyan görseller kabul edilmez.',
                    style: TextStyle(fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 10,
                    children: [
                      Text(
                        hasLiveCam ? '✓ 1/1 Anlık Fotoğraf Hazır' : '○ 0/1 Fotoğraf Bekliyor',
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
                    label: Text(_checkingImg ? 'Taranıyor...' : (_photo == null ? (_isReq ? 'Fotoğraf (Ops.)' : 'Anlık Çek') : 'Değiştir (1/1)')),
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
                if (!widget.isGuest) ...[
                  const SizedBox(width: 6),
                  IconButton.filledTonal(
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onAddInst();
                    },
                    icon: const Icon(Icons.add_business),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            _VoiceDictationBar(
              listening: _listening,
              starting: _voiceStarting,
              message: _voiceMsg,
              isError: _voiceIsError,
              onToggle: _toggleVoice,
            ),
            TextField(
              controller: _desc,
              maxLines: 3,
              maxLength: _isReq ? 200 : null,
              inputFormatters: _isReq ? [LengthLimitingTextInputFormatter(200)] : null,
              decoration: InputDecoration(
                labelText: widget.isGuest
                    ? (_isReq ? 'Kamusal isteğinizi kişisel bilgi vermeden yazın (En fazla 200 karakter)' : 'Kamusal sorunu kişisel bilgi vermeden açıklayın')
                    : (_isReq ? 'Kamusal talebiniz (En fazla 200 karakter)' : 'Sorunu nesnel ifadelerle açıklayın'),
                helperText: _isReq ? 'Konuşarak yazdıktan sonra metni kısaltıp düzeltebilirsiniz.' : null,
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
              child: Text(
                widget.isGuest
                    ? 'Misafir Bildirim Kuralları\n'
                        '• Kayıt, kişisel bilgi (ad-soyad, telefon, T.C., plaka), puan ve e-posta yoktur.\n'
                        '• Yalnızca gerçek kamusal sorun ve istekleri paylaşın; yapay zeka, montaj veya ekran görüntüsü yasaktır.\n'
                        '• Hakaret, iftira, reklam ve özel mülk/kişi hedef gösterme yasaktır; yönetici onayından sonra yayınlanır.\n'
                        '• Acil durumlarda önce 112 / 186 / 187 hatlarını arayın.'
                    : 'Topluluk Kuralları\n'
                        '• Yalnızca gerçek ve güncel sorun/istekleri paylaşın; yapay zeka ile üretilmiş, montajlanmış veya ekrandan çekilmiş görseller yasaktır.\n'
                        '• Hakaret, iftira, reklam ve kişi hedef gösterme yasaktır.\n'
                        '• Kişisel veriler gizlenir; yönetici kontrolünden sonra yayınlanır.\n'
                        '• Acil durumlarda önce 112 / 186 / 187 hatlarını arayın.',
                style: const TextStyle(fontSize: 11, height: 1.35),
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
                title: Text(
                  widget.isGuest
                      ? 'Kişisel bilgi girmediğimi, yalnızca kamusal bir sorun veya istek paylaştığımı ve yönetici onayından sonra yayınlanacağını kabul ediyorum.'
                      : 'Topluluk Kurallarını okudum. Paylaştığım içeriğin doğruluğundan ve doğabilecek hukuki sorumluluktan bizzat sorumlu olduğumu, kaydın yönetici kontrolünden sonra yayınlanacağını kabul ediyorum.',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kDeepForest),
                ),
                onChanged: (v) => setState(() => _legalAccepted = v ?? false),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _legalAccepted
                  ? () async {
                      if (_listening) {
                        await VoiceInputService.instance.stopFor(this);
                        if (mounted) setState(() => _listening = false);
                      }
                      if (!mounted) return;
                      final cleaned = _desc.text.trim();
                      if (cleaned.length < 5) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('En az 5 karakter açıklama girin.')),
                        );
                        return;
                      }
                      if (_isReq && cleaned.length > 200) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('İstek açıklaması en fazla 200 karakter olabilir.')),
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
                          reporterId: widget.isGuest ? 'misafir' : widget.userId,
                          district: _district,
                          category: _cat,
                          institution: activeInst,
                          description: cleaned,
                          alias: widget.isGuest ? 'Misafir' : widget.alias,
                          avatarPath: widget.isGuest ? null : widget.avatarPath,
                          privateContact: widget.isGuest ? null : widget.privateContact,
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
              child: Text(widget.isGuest ? (_isReq ? 'Kamusal İstek Olarak Gönder (Onay Bekler)' : 'Kamusal Sorun Olarak Gönder (Onay Bekler)') : 'Kaydet ve Yönetici Kontrolüne Gönder'),
            ),
          ],
        ),
      ),
    );
  }
}

class ResolutionSubmission {
  final String imagePath;
  final bool gpsVerified;
  final String imageCheckStatus;
  final List<String> imageFindings;
  final String note;

  const ResolutionSubmission({
    required this.imagePath,
    required this.gpsVerified,
    required this.imageCheckStatus,
    required this.imageFindings,
    required this.note,
  });
}

class ResolutionSheet extends StatefulWidget {
  final IssueItem item;
  final bool isAdmin;

  const ResolutionSheet({super.key, required this.item, required this.isAdmin});

  @override
  State<ResolutionSheet> createState() => _ResolutionSheetState();
}

class _ResolutionSheetState extends State<ResolutionSheet> {
  final _noteCtrl = TextEditingController();
  final _picker = ImagePicker();
  String? _photo;
  AiImageCheckResult? _imgCheck;
  bool _checking = false;
  bool _gpsLoading = false;
  bool _gpsMatched = false;

  bool _listening = false;
  bool _voiceStarting = false;
  bool _voiceIsError = false;
  String? _voiceMsg;
  String _voiceBaseText = '';

  @override
  void initState() {
    super.initState();
    _checkGps();
  }

  @override
  void dispose() {
    VoiceInputService.instance.cancelFor(this);
    _noteCtrl.dispose();
    super.dispose();
  }

  void _applySpokenNote(String spoken, {required bool isFinal}) {
    final clean = spoken.trim();
    var combined = _voiceBaseText.isEmpty
        ? clean
        : (clean.isEmpty ? _voiceBaseText : '$_voiceBaseText $clean');
    if (combined.length > 200) {
      combined = combined.substring(0, 200);
      _voiceMsg = '200 karakter sınırına ulaşıldı.';
      _voiceIsError = false;
    }
    _noteCtrl.value = TextEditingValue(
      text: combined,
      selection: TextSelection.collapsed(offset: combined.length),
    );
    if (isFinal) {
      _voiceBaseText = combined;
      if (clean.isNotEmpty && _voiceMsg == null) {
        _voiceMsg = 'Ses çözüm notuna eklendi.';
        _voiceIsError = false;
      }
    }
  }

  Future<void> _toggleVoice() async {
    final voice = VoiceInputService.instance;
    if (_listening) {
      await voice.stopFor(this);
      if (mounted) {
        setState(() {
          _listening = false;
          _voiceStarting = false;
        });
      }
      return;
    }
    setState(() {
      _voiceStarting = true;
      _voiceMsg = null;
      _voiceIsError = false;
      _voiceBaseText = _noteCtrl.text.trimRight();
    });
    final err = await voice.startListening(
      owner: this,
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _applySpokenNote(result.recognizedWords, isFinal: result.finalResult);
        });
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'listening') {
          setState(() {
            _listening = true;
            _voiceStarting = false;
          });
        } else if (status == 'done' || status == 'notListening') {
          voice.clearOwner(this);
          setState(() {
            _listening = false;
            _voiceStarting = false;
          });
        }
      },
      onError: (error) {
        if (!mounted) return;
        voice.clearOwner(this);
        setState(() {
          _listening = false;
          _voiceStarting = false;
          _voiceIsError = true;
          _voiceMsg = voice.friendlyError(error.errorMsg);
        });
      },
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _listening = false;
        _voiceStarting = false;
        _voiceIsError = true;
        _voiceMsg = err;
      });
    } else if (voice.isOwnedBy(this)) {
      setState(() {
        _listening = true;
        _voiceStarting = false;
      });
    }
  }

  Future<void> _checkGps() async {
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
      var matched = true;
      if (widget.item.lat != null && widget.item.lng != null) {
        final d = Geolocator.distanceBetween(
          pos.latitude,
          pos.longitude,
          widget.item.lat!,
          widget.item.lng!,
        );
        matched = d <= 150;
      }
      if (mounted) {
        setState(() {
          _gpsMatched = matched;
          _gpsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _gpsLoading = false);
    }
  }

  Future<void> _captureAfterPhoto() async {
    if (_listening) {
      await VoiceInputService.instance.stopFor(this);
      if (mounted) setState(() => _listening = false);
    }
    final f = await _picker.pickImage(source: ImageSource.camera, maxWidth: 960, maxHeight: 960, imageQuality: 45);
    if (f == null || !mounted) return;
    setState(() => _checking = true);
    final res = await inspectImageAuthenticity(f.path);
    if (!mounted) return;
    if (res.blocked) {
      setState(() {
        _photo = null;
        _imgCheck = null;
        _checking = false;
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
      _imgCheck = res;
      _checking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Çözüldü Bildir • ${widget.item.code}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kDeepForest),
            ),
            const SizedBox(height: 6),
            Text(
              widget.isAdmin
                  ? 'Yönetici olarak tek bir çözüm sonrası fotoğrafı ekleyip kaydı doğrudan kapatabilirsiniz.'
                  : 'Çözüm sonrası tek anlık fotoğraf yönetici onayından sonra Önce/Sonra olarak yayınlanır ve Topluluk Teşekkür Rozeti açılır.',
              style: const TextStyle(fontSize: 11.5, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: [
                Text(
                  _photo != null ? '✓ 1/1 Sonrası Fotoğraf Hazır' : '○ Fotoğraf Zorunlu',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _photo != null ? const Color(0xFF15803D) : Colors.orange.shade800),
                ),
                Text(
                  _gpsLoading ? 'GPS Kontrol...' : (_gpsMatched ? '✓ Konum Doğrulandı' : '○ Konum 150 m Dışında'),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _gpsMatched ? const Color(0xFF15803D) : Colors.orange.shade800),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _checking ? null : _captureAfterPhoto,
                    icon: const Icon(Icons.camera_alt),
                    label: Text(_checking ? 'Taranıyor...' : (_photo == null ? 'Sonrası Çek' : 'Yeniden Çek')),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _gpsLoading ? null : _checkGps,
                    icon: const Icon(Icons.my_location),
                    label: const Text('GPS Kontrol'),
                  ),
                ),
              ],
            ),
            if (_photo != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(File(_photo!), height: 150, width: double.infinity, fit: BoxFit.cover),
              ),
              if (_imgCheck != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _imgCheck!.statusLabel,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _imgCheck!.suspicious ? Colors.orange.shade900 : kDeepForest),
                  ),
                ),
            ],
            const SizedBox(height: 8),
            _VoiceDictationBar(
              listening: _listening,
              starting: _voiceStarting,
              message: _voiceMsg,
              isError: _voiceIsError,
              onToggle: _toggleVoice,
            ),
            TextField(
              controller: _noteCtrl,
              maxLines: 2,
              maxLength: 200,
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
              decoration: const InputDecoration(
                labelText: 'Kısa çözüm notu (opsiyonel)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _photo == null
                  ? null
                  : () async {
                      if (_listening) {
                        await VoiceInputService.instance.stopFor(this);
                        if (mounted) setState(() => _listening = false);
                      }
                      if (!mounted) return;
                      Navigator.pop(
                        context,
                        ResolutionSubmission(
                          imagePath: _photo!,
                          gpsVerified: _gpsMatched,
                          imageCheckStatus: _imgCheck?.statusLabel ?? 'Kontrol Edildi',
                          imageFindings: _imgCheck?.findings ?? const [],
                          note: _noteCtrl.text.trim(),
                        ),
                      );
                    },
              icon: const Icon(Icons.verified),
              label: Text(widget.isAdmin ? 'Kaydet ve Çözüldü Olarak Kapat' : 'Yönetici Onayına Gönder'),
            ),
          ],
        ),
      ),
    );
  }
}
