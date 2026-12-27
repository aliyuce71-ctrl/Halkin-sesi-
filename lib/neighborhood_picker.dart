import 'package:flutter/material.dart';

/// Arnavutköy ilçesindeki mahallelerden bir seçim yapmak için kullanılan
/// basit bir dropdown. entertainment_page.dart içindeki "Mahalleni Seç"
/// bölümünde kullanılır.
const List<String> kArnavutkoyMahalleleri = [
  'Anadolu',
  'Arnavutköy Merkez',
  'Adnan Menderes',
  'Atatürk',
  'Baklalı',
  'Balaban',
  'Boğazköy İstiklal',
  'Bolluca',
  'Boyalık',
  'Çilingir',
  'Deliklikaya',
  'Deliyunus',
  'Dursunköy',
  'Durusu',
  'Hacımaşlı',
  'Haraççı',
  'Karaburun',
  'Ömerli',
  'Sazlıbosna',
  'Taşoluk',
  'Tayakadın',
  'Yassıören',
  'Yavuzselim',
  'Yeniköy',
];

class NeighborhoodPicker extends StatelessWidget {
  final String selectedNeighborhood;
  final ValueChanged<String> onChanged;

  const NeighborhoodPicker({
    super.key,
    required this.selectedNeighborhood,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final items = kArnavutkoyMahalleleri.contains(selectedNeighborhood)
        ? kArnavutkoyMahalleleri
        : [selectedNeighborhood, ...kArnavutkoyMahalleleri];

    return DropdownButtonFormField<String>(
      initialValue: selectedNeighborhood,
      decoration: const InputDecoration(
        labelText: 'Mahalle',
        border: OutlineInputBorder(),
        isDense: true,
      ),
      items: items
          .map((m) => DropdownMenuItem(value: m, child: Text(m)))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
