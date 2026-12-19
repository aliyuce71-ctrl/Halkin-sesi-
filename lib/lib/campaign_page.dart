import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'core.dart';

class CampaignMapPage extends StatefulWidget {
  final String district;
  final LatLng gps;
  final bool isAdmin;
  final List<CampaignItem> campaigns;
  final Future<void> Function() onSave;

  const CampaignMapPage({
    super.key,
    required this.district,
    required this.gps,
    required this.isAdmin,
    required this.campaigns,
    required this.onSave,
  });

  @override
  State<CampaignMapPage> createState() => _CampaignMapPageState();
}

class _CampaignMapPageState extends State<CampaignMapPage> {
  bool _showList = false;

  List<CampaignItem> get _liveCampaigns {
    return widget.campaigns
        .where((c) => c.isLive && (widget.district == 'Tüm İstanbul' || c.district == widget.district))
        .toList();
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
            Wrap(
              spacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'İşletme Fırsatı / Sponsorlu',
                    style: TextStyle(fontSize: 11, color: kCampaignBlue, fontWeight: FontWeight.bold),
                  ),
                ),
                if (c.isExpired)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.red.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Süresi Doldu / Pasif',
                      style: TextStyle(fontSize: 11, color: Colors.red, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(c.businessName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kDeepForest)),
            Text(c.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kCampaignBlue)),
            const SizedBox(height: 6),
            Text(c.description, style: const TextStyle(fontSize: 13)),
            if (c.address != null && c.address!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Adres: ${c.address}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ),
            const SizedBox(height: 6),
            Text(
              'Son Geçerlilik: ${c.expiryDate != null ? fmtDay(c.expiryDate!) : 'Belirtilmemiş'} • ${c.district}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kDeepForest),
            ),
            if (widget.isAdmin) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        setState(() => widget.campaigns.removeWhere((x) => x.id == c.id));
                        await widget.onSave();
                      },
                      child: const Text('Sil', style: TextStyle(color: Colors.red)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openAdminCampaignForm(existing: c);
                      },
                      child: const Text('Düzenle / Süre Uzat'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openAdminCampaignForm({CampaignItem? existing}) {
    final dists = kDistricts.where((d) => d != 'Tüm İstanbul').toList();
    final bCtrl = TextEditingController(text: existing?.businessName ?? '');
    final tCtrl = TextEditingController(text: existing?.title ?? '');
    final dCtrl = TextEditingController(text: existing?.description ?? '');
    final eCtrl = TextEditingController(
      text: existing?.expiresAt ?? fmtIsoDay(DateTime.now().add(const Duration(days: 30))),
    );
    final aCtrl = TextEditingController(text: existing?.address ?? '');
    final latCtrl = TextEditingController(text: (existing?.lat ?? widget.gps.latitude).toStringAsFixed(5));
    final lngCtrl = TextEditingController(text: (existing?.lng ?? widget.gps.longitude).toStringAsFixed(5));
    var dist = existing?.district ?? (widget.district == 'Tüm İstanbul' ? 'Arnavutköy' : widget.district);
    if (!dists.contains(dist)) dist = 'Arnavutköy';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'Kampanya Ekle' : 'Kampanyayı Düzenle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: bCtrl,
                  decoration: const InputDecoration(labelText: 'İşletme Adı *', border: OutlineInputBorder(), isDense: true),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: tCtrl,
                  decoration: const InputDecoration(labelText: 'Fırsat Başlığı *', border: OutlineInputBorder(), isDense: true),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: dCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Açıklama', border: OutlineInputBorder(), isDense: true),
                ),
                const SizedBox(height: 6),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'İlçe',
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      isDense: true,
                      value: dist,
                      items: dists.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(),
                      onChanged: (v) {
                        if (v != null) setDlg(() => dist = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: eCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Bitiş Tarihi * (YYYY-AA-GG)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: aCtrl,
                  decoration: const InputDecoration(labelText: 'Adres', border: OutlineInputBorder(), isDense: true),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: latCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Enlem', border: OutlineInputBorder(), isDense: true),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: TextField(
                        controller: lngCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Boylam', border: OutlineInputBorder(), isDense: true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
            FilledButton(
              onPressed: () async {
                final exp = parseExpiry(eCtrl.text.trim());
                if (bCtrl.text.trim().isEmpty ||
                    tCtrl.text.trim().isEmpty ||
                    exp == null ||
                    exp.isBefore(DateTime.now())) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('İşletme, başlık ve bugünden ileri geçerli tarih zorunludur.')),
                  );
                  return;
                }
                final lat = parseCoord(latCtrl.text) ?? widget.gps.latitude;
                final lng = parseCoord(lngCtrl.text) ?? widget.gps.longitude;
                if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Geçerli enlem/boylam değerleri girin.')),
                  );
                  return;
                }
                final item = CampaignItem(
                  id: existing?.id ?? 'cmp_${DateTime.now().millisecondsSinceEpoch}',
                  businessName: bCtrl.text.trim(),
                  title: tCtrl.text.trim(),
                  description: dCtrl.text.trim(),
                  district: dist,
                  expiresAt: eCtrl.text.trim(),
                  lat: lat,
                  lng: lng,
                  address: aCtrl.text.trim(),
                  adminApproved: true,
                );
                setState(() {
                  if (existing != null) {
                    final i = widget.campaigns.indexWhere((x) => x.id == existing.id);
                    if (i >= 0) widget.campaigns[i] = item;
                  } else {
                    widget.campaigns.add(item);
                  }
                });
                await widget.onSave();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final live = _liveCampaigns;
    final center = live.isNotEmpty ? LatLng(live.first.lat, live.first.lng) : widget.gps;
    final allAdmin = widget.campaigns
        .where((c) => widget.district == 'Tüm İstanbul' || c.district == widget.district)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Keşfet • ${widget.district}'),
        actions: [
          if (widget.isAdmin)
            IconButton(
              icon: Icon(_showList ? Icons.map : Icons.list_alt),
              tooltip: 'Tüm Kampanyalar',
              onPressed: () => setState(() => _showList = !_showList),
            ),
          if (widget.isAdmin)
            IconButton(
              icon: const Icon(Icons.add_business),
              tooltip: 'Kampanya Ekle',
              onPressed: () => _openAdminCampaignForm(),
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFFE0F2FE),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: const Text(
              'Yerel işletme fırsat kampanyaları • Süresi dolan kampanyalar yayınlanmaz.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: kRequestTeal),
            ),
          ),
          Expanded(
            child: _showList && widget.isAdmin
                ? ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: allAdmin.length,
                    itemBuilder: (_, i) {
                      final c = allAdmin[i];
                      return Card(
                        child: ListTile(
                          leading: Icon(Icons.local_offer, color: c.isExpired ? Colors.grey : kCampaignBlue),
                          title: Text(c.businessName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${c.title}\nBitiş: ${c.expiresAt} ${c.isExpired ? '(Süresi Doldu / Pasif)' : '(Yayında)'}'),
                          isThreeLine: true,
                          onTap: () => _openCampaignDetail(c),
                        ),
                      );
                    },
                  )
                : Stack(
                    children: [
                      FlutterMap(
                        key: ValueKey('cmp_${widget.district}_${live.length}'),
                        options: MapOptions(
                          initialCenter: center,
                          initialZoom: widget.district == 'Tüm İstanbul' ? 10.0 : 13.5,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'org.mavigoz.app',
                          ),
                          MarkerLayer(
                            markers: live
                                .map((c) => Marker(
                                      point: LatLng(c.lat, c.lng),
                                      width: 42,
                                      height: 42,
                                      child: GestureDetector(
                                        onTap: () => _openCampaignDetail(c),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: kCampaignBlue,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white, width: 3),
                                            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 5)],
                                          ),
                                          child: const Icon(Icons.local_offer, color: Colors.white, size: 19),
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                      if (live.isEmpty)
                        const Center(
                          child: Card(
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: Text('Bu bölgede güncel aktif kampanya yok.'),
                            ),
                          ),
                        ),
                      Positioned(
                        bottom: 12,
                        left: 12,
                        right: 12,
                        child: Card(
                          color: const Color(0xE6FFFFFF),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              '${live.length} aktif kampanya • Sorunlar için alt menüdeki Harita sekmesini kullanın.',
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
      ),
    );
  }
}
