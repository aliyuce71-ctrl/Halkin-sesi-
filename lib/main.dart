import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

void main() {
  runApp(const HalkinSesiApp());
}

const List<String> kIstanbulDistricts = [
  'Adalar', 'Arnavutköy', 'Ataşehir', 'Avcılar', 'Bağcılar',
  'Bahçelievler', 'Bakırköy', 'Başakşehir', 'Bayrampaşa', 'Beşiktaş',
  'Beykoz', 'Beylikdüzü', 'Beyoğlu', 'Büyükçekmece', 'Çatalca',
  'Çekmeköy', 'Esenler', 'Esenyurt', 'Eyüpsultan', 'Fatih',
  'Gaziosmanpaşa', 'Güngören', 'Kadıköy', 'Kağıthane', 'Kartal',
  'Küçükçekmece', 'Maltepe', 'Pendik', 'Sancaktepe', 'Sarıyer',
  'Silivri', 'Sultanbeyli', 'Sultangazi', 'Şile', 'Şişli',
  'Tuzla', 'Ümraniye', 'Üsküdar', 'Zeytinburnu',
];

const Set<String> kAnatolianDistricts = {
  'Adalar', 'Ataşehir', 'Beykoz', 'Çekmeköy', 'Kadıköy',
  'Kartal', 'Maltepe', 'Pendik', 'Sancaktepe', 'Sultanbeyli',
  'Şile', 'Tuzla', 'Ümraniye', 'Üsküdar',
};

String electricProviderFor(String district) {
  return kAnatolianDistricts.contains(district) ? 'AYEDAŞ' : 'BEDAŞ';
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
        colorSchemeSeed: const Color(0xFF0F766E),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      home: const MainNavigationScreen(),
    );
  }
}

class IssueItem {
  final String id;
  final String trackingCode;
  final String district;
  final String category;
  final String institution;
  final String description;
  final String authorAlias;
  final bool isAnonymous;
  final int daysWaiting;
  String status;
  int confirmCount;
  bool pressNotified;
  final String? localImagePath;
  final double? latitude;
  final double? longitude;

  IssueItem({
    required this.id,
    required this.trackingCode,
    required this.district,
    required this.category,
    required this.institution,
    required this.description,
    required this.authorAlias,
    required this.isAnonymous,
    required this.daysWaiting,
    required this.status,
    required this.confirmCount,
    this.pressNotified = false,
    this.localImagePath,
    this.latitude,
    this.longitude,
  });
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedTab = 0;
  String _currentDistrict = 'Arnavutköy';
  LatLng _currentLatLng = const LatLng(41.1856, 28.7412);
  String _selectedFilter = 'Tümü';
  final Set<String> _hiddenIssueIds = {};
  final Set<String> _blockedAuthors = {};

  final List<IssueItem> _issues = [
    IssueItem(
      id: '1',
      trackingCode: 'HS-34-10482',
      district: 'Arnavutköy',
      category: 'Altyapı',
      institution: 'Arnavutköy Belediyesi',
      description: 'Ana cadde üzerindeki derin çukur yağmurda su doluyor, araçlar hasar görüyor.',
      authorAlias: 'Gizli Bildirimci #4821',
      isAnonymous: true,
      daysWaiting: 6,
      status: 'open',
      confirmCount: 5,
      pressNotified: true,
      latitude: 41.1856,
      longitude: 28.7412,
    ),
    IssueItem(
      id: '2',
      trackingCode: 'HS-34-10519',
      district: 'Kadıköy',
      category: 'Aydınlatma',
      institution: 'AYEDAŞ',
      description: 'Okul yolu üzerindeki 4 sokak lambası 2 haftadır yanmıyor.',
      authorAlias: 'Gizli Bildirimci #9104',
      isAnonymous: true,
      daysWaiting: 2,
      status: 'in_progress',
      confirmCount: 4,
      latitude: 40.9909,
      longitude: 29.0293,
    ),
    IssueItem(
      id: '3',
      trackingCode: 'HS-34-10603',
      district: 'Arnavutköy',
      category: 'Su / Kanalizasyon',
      institution: 'İSKİ',
      description: 'Park girişindeki rögar kapağı kırık, çocuklar için tehlike oluşturuyor.',
      authorAlias: 'Misafir #3310',
      isAnonymous: true,
      daysWaiting: 0,
      status: 'pending_community',
      confirmCount: 2,
      latitude: 41.1890,
      longitude: 28.7380,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _detectLocation();
  }

  Future<void> _detectLocation() async {
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _currentLatLng = LatLng(pos.latitude, pos.longitude);
        });
      }
    } catch (_) {}
  }

  void _openDistrictPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (_, scrollController) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'İstanbul İlçesi Seçin (39 İlçe)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: kIstanbulDistricts.length,
                itemBuilder: (_, idx) {
                  final d = kIstanbulDistricts[idx];
                  final selected = d == _currentDistrict;
                  return ListTile(
                    title: Text(d, style: TextStyle(fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
                    trailing: selected ? const Icon(Icons.check, color: Colors.teal) : null,
                    onTap: () {
                      setState(() => _currentDistrict = d);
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

  List<IssueItem> get _visibleIssues {
    return _issues.where((item) {
      if (_hiddenIssueIds.contains(item.id)) return false;
      if (_blockedAuthors.contains(item.authorAlias)) return false;
      if (_selectedFilter == 'Seçili İlçe' && item.district != _currentDistrict) return false;
      if (_selectedFilter == 'İlgisiz' && item.status != 'open') return false;
      if (_selectedFilter == 'İşlemde' && item.status != 'in_progress') return false;
      if (_selectedFilter == 'Onay Bekleyen' && item.status != 'pending_community') return false;
      return true;
    }).toList();
  }

  void _confirmIssue(IssueItem item) {
    setState(() {
      item.confirmCount += 1;
      if (item.status == 'pending_community' && item.confirmCount >= 3) {
        item.status = 'open';
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('3 vatandaş onayı tamamlandı! Sorun kuruma iletildi.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Doğrulama eklendi (${item.confirmCount}/3).')),
        );
      }
    });
  }

  void _showModerationMenu(IssueItem item) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.flag_outlined, color: Colors.orange),
              title: const Text('İçeriği Raporla ve Gizle'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _hiddenIssueIds.add(item.id));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Raporunuz alındı ve içerik gizlendi.')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.block, color: Colors.red),
              title: const Text('Bu Kullanıcıyı Engelle', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _blockedAuthors.add(item.authorAlias));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Kullanıcı engellendi.')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openCreateIssueSheet() async {
    final newIssue = await showModalBottomSheet<IssueItem>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => CreateIssueSheet(
        initialDistrict: _currentDistrict,
        initialLatLng: _currentLatLng,
      ),
    );
    if (newIssue != null) {
      setState(() => _issues.insert(0, newIssue));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bildiriminiz kaydedildi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildFeedPage(),
      _buildInstitutionsPage(),
      _buildAccountPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          onTap: _openDistrictPicker,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Halkın Sesi', style: TextStyle(fontWeight: FontWeight.bold)),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'İstanbul / $_currentDistrict',
                    style: const TextStyle(fontSize: 12, color: Colors.teal, fontWeight: FontWeight.w600),
                  ),
                  const Icon(Icons.arrow_drop_down, size: 18, color: Colors.teal),
                ],
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            tooltip: 'GPS Yenile',
            onPressed: _detectLocation,
          ),
        ],
      ),
      body: pages[_selectedTab],
      floatingActionButton: _selectedTab == 0
          ? FloatingActionButton.extended(
              onPressed: _openCreateIssueSheet,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Belgele'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (i) => setState(() => _selectedTab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.feed_outlined), label: 'Akış'),
          NavigationDestination(icon: Icon(Icons.account_balance_outlined), label: 'Kurumlar'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Hesap'),
        ],
      ),
    );
  }

  Widget _buildFeedPage() {
    final filters = ['Tümü', 'Seçili İlçe', 'İlgisiz', 'İşlemde', 'Onay Bekleyen'];
    final items = _visibleIssues;

    return Column(
      children: [
        Container(
          width: double.infinity,
          color: const Color(0xFFCCFBF1),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: const Text(
            'Bağımsızlık, şeffaflık ve doğruluk temel ilkemizdir.',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF115E59)),
          ),
        ),
        SizedBox(
          height: 50,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final f = filters[idx];
              return ChoiceChip(
                label: Text(f),
                selected: _selectedFilter == f,
                onSelected: (_) => setState(() => _selectedFilter = f),
              );
            },
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(child: Text('Bu filtrede kayıt bulunmuyor.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 80),
                  itemCount: items.length,
                  itemBuilder: (_, idx) => _buildIssueCard(items[idx]),
                ),
        ),
      ],
    );
  }

  Widget _buildIssueCard(IssueItem item) {
    Color badgeColor = Colors.grey;
    String badgeText = 'Doğrulama Bekliyor (${item.confirmCount}/3)';

    if (item.status == 'open') {
      badgeColor = Colors.red.shade700;
      badgeText = item.pressNotified
          ? 'İLGİSİZ • ${item.daysWaiting} Gün • Basına İletildi'
          : 'Kuruma İletildi • ${item.daysWaiting} Gündür Yanıt Yok';
    } else if (item.status == 'in_progress') {
      badgeColor = Colors.orange.shade800;
      badgeText = 'İşlemde • Kurum Yanıtladı';
    } else if (item.status == 'resolved') {
      badgeColor = Colors.green.shade700;
      badgeText = 'Çözümlendi';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: badgeColor,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    badgeText,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                Text(item.trackingCode, style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
          if (item.localImagePath != null)
            Image.file(File(item.localImagePath!), height: 180, width: double.infinity, fit: BoxFit.cover),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Chip(
                      label: Text(item.institution, style: const TextStyle(fontSize: 11)),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(width: 6),
                    Text(item.category, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.more_vert, size: 20),
                      onPressed: () => _showModerationMenu(item),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(item.description, style: const TextStyle(fontSize: 14)),
                if (item.latitude != null && item.longitude != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 14, color: Colors.teal),
                      const SizedBox(width: 4),
                      Text(
                        'Konum: ${item.latitude!.toStringAsFixed(4)}, ${item.longitude!.toStringAsFixed(4)}',
                        style: TextStyle(fontSize: 11, color: Colors.teal.shade700),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${item.authorAlias} • ${item.district}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _confirmIssue(item),
                      icon: const Icon(Icons.verified_outlined, size: 16),
                      label: Text('Doğrula (${item.confirmCount})'),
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

  Widget _buildInstitutionsPage() {
    final institutions = [
      {'name': '$_currentDistrict Belediyesi', 'rate': '%68', 'avg': '2.4 İş Günü'},
      {'name': '${electricProviderFor(_currentDistrict)} (Elektrik)', 'rate': '%74', 'avg': '1.8 İş Günü'},
      {'name': 'İSKİ (Su / Kanalizasyon)', 'rate': '%81', 'avg': '1.2 İş Günü'},
      {'name': 'İBB Altyapı', 'rate': '%62', 'avg': '3.1 İş Günü'},
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: institutions.length,
      itemBuilder: (_, idx) {
        final inst = institutions[idx];
        return Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.account_balance)),
            title: Text(inst['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Ortalama Yanıt: ${inst['avg']}'),
            trailing: Chip(
              label: Text('Çözüm ${inst['rate']}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAccountPage() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const ListTile(
          leading: Icon(Icons.shield_outlined, color: Colors.teal),
          title: Text('Gizli Kimlik Koruması Aktif'),
          subtitle: Text('Bildirimlerinizde kimliğiniz kurumlara ve diğer kullanıcılara gösterilmez.'),
        ),
        const Divider(),
        const ListTile(
          leading: Icon(Icons.newspaper_outlined, color: Colors.indigo),
          title: Text('3 İş Günü Yerel Basın Kuralı'),
          subtitle: Text('3 vatandaşın doğruladığı sorun 3 iş günü yanıtlanmazsa yerel basına bilgi notu düşer.'),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.delete_forever, color: Colors.red),
          title: const Text('Hesabımı Kalıcı Olarak Sil', style: TextStyle(color: Colors.red)),
          subtitle: const Text('KVKK kapsamında kişisel verilerinizi silin'),
          onTap: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Hesabı Sil'),
                content: const Text('Kişisel verileriniz kalıcı olarak silinecektir. Onaylıyor musunuz?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Hesap silme talebiniz işleme alındı.')),
                      );
                    },
                    child: const Text('Sil'),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class CreateIssueSheet extends StatefulWidget {
  final String initialDistrict;
  final LatLng initialLatLng;
  const CreateIssueSheet({
    super.key,
    required this.init   super.key,
    required this.initialDistrict,
    required this.initialLatLng,
  });

  @override
  State<CreateIssueSheet> createState() => _CreateIssueSheetState();
}

class _CreateIssueSheetState extends State<CreateIssueSheet> {
  final _descController = TextEditingController();
  final _picker = ImagePicker();
  String? _photoPath;
  late String _district;
  LatLng? _selectedLatLng;
  String _category = 'Altyapı';
  bool _isAnonymous = true;
  bool _isEmergency = false;

  @override
  void initState() {
    super.initState();
    _district = widget.initialDistrict;
    _selectedLatLng = widget.initialLatLng;
  }

  String _institutionForCategory(String cat) {
    if (cat == 'Aydınlatma') return electricProviderFor(_district);
    if (cat == 'Su / Kanalizasyon') return 'İSKİ';
    return '$_district Belediyesi';
  }

  Future<void> _takePhoto() async {
    final XFile? file = await _picker.pickImage(source: ImageSource.camera, imageQuality: 75);
    if (file != null && mounted) {
      setState(() => _photoPath = file.path);
    }
  }

  Future<void> _pickOnMap() async {
    final picked = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => MapLocationPickerScreen(
          initialLocation: _selectedLatLng ?? widget.initialLatLng,
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _selectedLatLng = picked);
    }
  }

  void _checkEmergency(String text) {
    final lower = text.toLowerCase();
    final alert = lower.contains('gaz') || lower.contains('yangın') || lower.contains('elektrik');
    if (alert != _isEmergency) setState(() => _isEmergency = alert);
  }

  @override
  Widget build(BuildContext context) {
    final categories = ['Altyapı', 'Aydınlatma', 'Su / Kanalizasyon', 'Çevre / Çöp'];

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Yeni Sorun Belgele', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (_isEmergency)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 12),
                color: Colors.red.shade100,
                child: const Text(
                  'ACİL DURUM: Can güvenliği riski varsa beklemeden 112 / 187 / 186 acil hatlarını arayın!',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _takePhoto,
                    icon: const Icon(Icons.camera_alt),
                    label: Text(_photoPath == null ? 'Fotoğraf Çek' : 'Fotoğraf Tamam'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickOnMap,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Haritadan Seç'),
                  ),
                ),
              ],
            ),
            if (_selectedLatLng != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Seçili Konum: ${_selectedLatLng!.latitude.toStringAsFixed(4)}, ${_selectedLatLng!.longitude.toStringAsFixed(4)}',
                  style: TextStyle(fontSize: 11, color: Colors.teal.shade700),
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _district,
              decoration: const InputDecoration(labelText: 'İlçe (İstanbul)', border: OutlineInputBorder()),
              items: kIstanbulDistricts
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) => setState(() => _district = v!),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
              items: categories
                  .map((k) => DropdownMenuItem(value: k, child: Text('$k (${_institutionForCategory(k)})')))
                  .toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descController,
              maxLines: 3,
              onChanged: _checkEmergency,
              decoration: const InputDecoration(
                labelText: 'Sorunu kısaca açıklayın',
                border: OutlineInputBorder(),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Gizli Bildirimci Modu'),
              subtitle: const Text('Kimliğim gizli kalsın'),
              value: _isAnonymous,
              onChanged: (v) => setState(() => _isAnonymous = v),
            ),
            FilledButton(
              onPressed: () {
                if (_descController.text.trim().length < 5) return;
                Navigator.pop(
                  context,
                  IssueItem(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    trackingCode: 'HS-34-${DateTime.now().millisecond + 10000}',
                    district: _district,
                    category: _category,
                    institution: _institutionForCategory(_category),
                    description: _descController.text.trim(),
                    authorAlias: _isAnonymous ? 'Gizli Bildirimci' : 'Vatandaş',
                    isAnonymous: _isAnonymous,
                    daysWaiting: 0,
                    status: 'pending_community',
                    confirmCount: 0,
                    localImagePath: _photoPath,
                    latitude: _selectedLatLng?.latitude,
                    longitude: _selectedLatLng?.longitude,
                  ),
                );
              },
              child: const Text('Bildirimi Gönder'),
            ),
          ],
        ),
      ),
    );
  }
}

class MapLocationPickerScreen extends StatefulWidget {
  final LatLng initialLocation;
  const MapLocationPickerScreen({super.key, required this.initialLocation});

  @override
  State<MapLocationPickerScreen> createState() => _MapLocationPickerScreenState();
}

class _MapLocationPickerScreenState extends State<MapLocationPickerScreen> {
  late LatLng _picked;

  @override
  void initState() {
    super.initState();
    _picked = widget.initialLocation;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Haritadan Konum Seç'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _picked),
            child: const Text('ONAYLA', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _picked,
              initialZoom: 14,
              onTap: (_, point) => setState(() => _picked = point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'org.halkinsesi.halkin_sesi',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _picked,
                    width: 44,
                    height: 44,
                    child: const Icon(Icons.location_pin, color: Colors.red, size: 44),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            bottom: 20,
            left: 16,
            right: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Sorunun olduğu noktaya dokunun', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('${_picked.latitude.toStringAsFixed(5)}, ${_picked.longitude.toStringAsFixed(5)}'),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(context, _picked),
                        child: const Text('Bu Konumu Kullan'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
