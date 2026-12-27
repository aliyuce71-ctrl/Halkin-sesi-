import 'package:flutter/material.dart';
import 'neighborhood_picker.dart';

class GameItem {
  final String emoji;
  final String title;
  final String description;
  final String badge;
  final Color accentColor;

  const GameItem({
    required this.emoji,
    required this.title,
    required this.description,
    required this.badge,
    required this.accentColor,
  });
}

class EntertainmentPage extends StatefulWidget {
  const EntertainmentPage({super.key});

  @override
  State<EntertainmentPage> createState() => _EntertainmentPageState();
}

class _EntertainmentPageState extends State<EntertainmentPage> {
  String _selectedNeighborhood = 'Anadolu';

  static const List<GameItem> games = [
    GameItem(
      emoji: '🎮',
      title: 'Arnavutköy Macerası',
      description: 'İlçenin simge noktalarında görevleri tamamla, puan topla.',
      badge: 'Macera',
      accentColor: Color(0xFF064E3B),
    ),
    GameItem(
      emoji: '🗺️',
      title: 'Mahalle Keşif Oyunu',
      description: 'Anadolu’dan Bolluca’ya mahalleleri keşfet ve rozet kazan.',
      badge: 'Keşif',
      accentColor: Color(0xFF0284C7),
    ),
    GameItem(
      emoji: '💎',
      title: 'Hazine Avı',
      description: 'Haritadaki ipuçlarını takip et, gizli ödülleri bul.',
      badge: 'Harita',
      accentColor: Color(0xFF0F766E),
    ),
    GameItem(
      emoji: '🧩',
      title: 'Gizemli Bulmaca',
      description: 'Zihin açan yerel bulmacaları çöz, bölümleri geç.',
      badge: 'Bulmaca',
      accentColor: Color(0xFF0369A1),
    ),
    GameItem(
      emoji: '🧠',
      title: 'Arnavutköy Bilgi Yarışması',
      description: 'Tarih, coğrafya ve kültür sorularıyla bilgini sına.',
      badge: 'Bilgi',
      accentColor: Color(0xFF047857),
    ),
    GameItem(
      emoji: '🏆',
      title: 'Mahalleler Ligi',
      description: 'Mahalleni temsil et, haftalık sıralamada zirveye çık.',
      badge: 'Lig',
      accentColor: Color(0xFFB45309),
    ),
    GameItem(
      emoji: '🏗️',
      title: 'Kendi Mahalleni Kur',
      description: 'Parklar, yollar ve sosyal alanlarla mahalleyi tasarla.',
      badge: 'Strateji',
      accentColor: Color(0xFF065F46),
    ),
    GameItem(
      emoji: '👥',
      title: 'Arkadaşlarla Takım Oyunu',
      description: 'Takımını kur, diğer gruplarla ortak görevlerde yarış.',
      badge: 'Takım',
      accentColor: Color(0xFF0284C7),
    ),
    GameItem(
      emoji: '🎁',
      title: 'Günlük Görevler ve Ödüller',
      description: 'Her gün yeni görevleri bitir, sürpriz ödülleri topla.',
      badge: 'Ödül',
      accentColor: Color(0xFFBE123C),
    ),
  ];

  void _openGameDialog(GameItem game) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Text(game.emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                game.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF064E3B),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Aktif Mahalle: $_selectedNeighborhood\n\n${game.description}\n\nKazandığın puanlar $_selectedNeighborhood Mahallesi adına Mahalleler Ligi’ne eklenecektir.',
          style: const TextStyle(fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF064E3B),
              foregroundColor: Colors.white,
            ),
            child: const Text('Başla'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECFDF5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF064E3B),
        foregroundColor: Colors.white,
        title: const Text('Eğlence'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth >= 900
              ? 3
              : (constraints.maxWidth >= 480 ? 2 : 1);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. ÜST BÖLÜM: MAHALLENİ SEÇ + MAHALLEMI EKLE
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFD1FAE5), width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Mahalleni Seç',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF064E3B),
                            ),
                          ),
                          const SizedBox(height: 10),
                          NeighborhoodPicker(
                            selectedNeighborhood: _selectedNeighborhood,
                            onChanged: (val) => setState(() => _selectedNeighborhood = val),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 2. ALT BÖLÜM: OYUNLAR VE ETKİNLİKLER
                    const Text(
                      'Oyunlar ve Etkinlikler',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF064E3B),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: crossAxisCount == 1 ? 3.2 : 1.45,
                      ),
                      itemCount: games.length,
                      itemBuilder: (context, index) {
                        final game = games[index];
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _openGameDialog(game),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFD1FAE5), width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF064E3B).withValues(alpha: 0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(game.emoji, style: const TextStyle(fontSize: 26)),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: game.accentColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        game.badge,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: game.accentColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      game.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF064E3B),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      game.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
