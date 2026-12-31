import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class LegalConfig {
  static const String currentNoticeVersion = '2026-12-v3';
  static const String prefsAcceptedKey = 'mavigoz_legal_accepted_v3';

  static const String providerTitle = 'maviGÖZ Yerel Katılım Platformu';
  static const String contactEmail = 'iletisim@mavigoz.org';
  static const String kvkkEmail = 'kvkk@mavigoz.org';
  static const String abuseEmail = 'bildirim@mavigoz.org';
  static const String privacyUrl =
      'https://aliyuce71-ctrl.github.io/Halkin-sesi-/privacy.html';
  static const String retentionPolicy =
      'Konum ve görsel verileri pilot süreci boyunca en fazla 180 gün; güvenlik kayıtları yasal sınırda saklanır.';
}

class LegalGate extends StatefulWidget {
  final Widget child;
  const LegalGate({super.key, required this.child});

  @override
  State<LegalGate> createState() => _LegalGateState();
}

class _LegalGateState extends State<LegalGate> {
  bool? _accepted;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(LegalConfig.prefsAcceptedKey);
    if (!mounted) return;
    setState(() => _accepted = saved == LegalConfig.currentNoticeVersion);
  }

  Future<void> _accept() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      LegalConfig.prefsAcceptedKey,
      LegalConfig.currentNoticeVersion,
    );
    if (!mounted) return;
    setState(() => _accepted = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_accepted == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_accepted == true) return widget.child;
    return LegalNoticeScreen(onAccept: _accept);
  }
}

class LegalNoticeScreen extends StatefulWidget {
  final VoidCallback? onAccept;
  const LegalNoticeScreen({super.key, this.onAccept});

  @override
  State<LegalNoticeScreen> createState() => _LegalNoticeScreenState();
}

class _LegalNoticeScreenState extends State<LegalNoticeScreen> {
  bool _checked = false;

  void _showPrivacyPolicyDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gizlilik Politikası'),
        content: const SingleChildScrollView(
          child: Text(
            '1. Veri Sorumlusu ve Kapsam\n'
            'maviGÖZ halkın sesi, bağımsız bir vatandaş bildirim ve yerel katılım platformudur. '
            'Resmi bir devlet kurumu uygulaması değildir ve herhangi bir kamu kurumunu temsil etmez.\n\n'
            '2. Toplanan Veriler ve Kullanım Amaçları\n'
            '• Misafir Modu: Ad, soyad, telefon, e-posta veya profil bilgisi toplanmaz.\n'
            '• Kayıtlı Kullanıcı Modu: Kendi rızanızla girdiğiniz ad-soyad, telefon, e-posta (isteğe bağlı), '
            'nick ve profil fotoğrafı cihaz hafızasında tutulur. Kamuya açık akışta yalnızca nick görünür.\n'
            '• Konum (GPS): Yalnızca ilçe/bölge tespiti ve bildirim konumunu doğrulamak için kullanılır.\n'
            '• Kamera / Galeri: Yalnızca sorun bildirimi veya çözüm fotoğrafı eklemeniz durumunda erişilir.\n'
            '• Teknik Kayıtlar: Harita karoları ve barındırma isteklerinde IP/teknik veri işlenebilir.\n\n'
            '3. Kişisel Verilerin Korunması\n'
            'Açık metinlerde yer alan T.C. kimlik numarası, telefon numarası, e-posta ve plaka gibi '
            'kişisel veriler otomatik olarak maskelenir.\n\n'
            '4. Verilerin Saklanması ve Silinmesi\n'
            '${LegalConfig.retentionPolicy} '
            'Kayıtlı kullanıcılar "Hesap → Hesabımı Kalıcı Olarak Sil" seçeneğiyle tüm profil verilerini '
            'cihazdan kalıcı olarak silebilir.\n\n'
            '5. Reklam ve Üçüncü Taraf Paylaşımı\n'
            'Uygulamada reklam veya oturum kaydı SDK’sı bulunmamaktadır. Kişisel verileriniz izniniz dışında '
            'üçüncü taraflarla paylaşılmaz.\n\n'
            '6. İletişim ve KVKK Hakları\n'
            '6698 sayılı KVKK kapsamındaki taleplerinizi ${LegalConfig.kvkkEmail} adresine iletebilirsiniz.',
            style: TextStyle(fontSize: 12.5, height: 1.4),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  Future<void> _openMail(String email, String subject) async {
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': subject},
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aydınlatma ve Yasal Bilgiler')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _InfoCard(
            title: 'KVKK m.10 Aydınlatma Metni',
            text:
                'Toplanan veriler: konum (izinle), kamera/fotoğraf, yerel tercihler ve gönderilen içerikler. '
                'Amaç: yerel sorun bildirimi, Sorun Haritası ve hizmet takibi. '
                'Saklama: ${LegalConfig.retentionPolicy} '
                'Başvuru: ${LegalConfig.kvkkEmail}.',
          ),
          const _InfoCard(
            title: 'KVKK m.9 / m.12 Harici Kaynaklar',
            text:
                'Harita karoları ve barındırma isteklerinde IP/teknik veri yurt dışına çıkabilir. '
                'Reklam veya oturum kaydı SDK’sı yoktur.',
          ),
          const _InfoCard(
            title: '5651 Yer Sağlayıcı & 5846 Telif Kaldırma',
            text:
                'Yer sağlayıcı iletişim: ${LegalConfig.contactEmail}. '
                'Telif ve hukuka aykırılık bildirimleri ${LegalConfig.abuseEmail} üzerinden incelenir.',
          ),
          const _InfoCard(
            title: '6502 ve 6563 Kapsam Beyanı',
            text:
                'Bu sürümde ücretli abonelik, otomatik yenileme veya tanıtım e-postası gönderimi bulunmamaktadır.',
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _showPrivacyPolicyDialog,
                icon: const Icon(Icons.privacy_tip_outlined),
                label: const Text('Gizlilik Politikası'),
              ),
              OutlinedButton.icon(
                onPressed: () => _openMail(
                  LegalConfig.abuseEmail,
                  'maviGÖZ 5651/5846 Bildirim',
                ),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('İçerik / Telif Bildir'),
              ),
            ],
          ),
          if (widget.onAccept != null) ...[
            const SizedBox(height: 16),
            CheckboxListTile(
              value: _checked,
              onChanged: (v) => setState(() => _checked = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(
                'Aydınlatma metnini, yurt dışı aktarım notunu ve kaldırma kanallarını okudum.',
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _checked ? widget.onAccept : null,
              child: const Text('Onayla ve Devam Et'),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final String text;
  const _InfoCard({required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(text),
          ],
        ),
      ),
    );
  }
}

class ContentModerationSheet extends StatefulWidget {
  final String targetId;
  const ContentModerationSheet({super.key, required this.targetId});

  @override
  State<ContentModerationSheet> createState() => _ContentModerationSheetState();
}

class _ContentModerationSheetState extends State<ContentModerationSheet> {
  String _reason = '5846 Telif Hakkı İhlali';
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final uri = Uri(
      scheme: 'mailto',
      path: LegalConfig.abuseEmail,
      queryParameters: {
        'subject': 'Kaldırma Talebi [${widget.targetId}] - $_reason',
        'body':
            'İçerik ID: ${widget.targetId}\nGerekçe: $_reason\nDetay: ${_note.text}',
      },
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('İçerik Şikâyeti / Telif Kaldırma'),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _reason,
            items: const [
              DropdownMenuItem(
                value: '5846 Telif Hakkı İhlali',
                child: Text('5846 Telif Hakkı İhlali'),
              ),
              DropdownMenuItem(
                value: '5651 Hukuka Aykırı İçerik',
                child: Text('5651 Hukuka Aykırı İçerik'),
              ),
              DropdownMenuItem(
                value: 'KVKK Kişisel Veri İhlali',
                child: Text('KVKK Kişisel Veri İhlali'),
              ),
            ],
            onChanged: (v) => setState(() => _reason = v ?? _reason),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _note,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Hak sahipliği / açıklama',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _submit,
            child: const Text('Bildirim Gönder'),
          ),
        ],
      ),
    );
  }
}