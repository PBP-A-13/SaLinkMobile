import 'package:flutter/material.dart';
import 'package:salink_mobile/theme/salink_colors.dart';
import 'package:salink_mobile/widgets/left_drawer.dart';

import 'package:salink_mobile/screens/saling_beli/saling_beli_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_detail_page.dart';
import 'package:salink_mobile/screens/saling_beli/widgets/saling_beli_card.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_page.dart';
import 'package:salink_mobile/screens/saling_bagi/saling_bagi_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/saling_pinjam_page.dart';

import 'package:salink_mobile/models/item_listing.dart';
import 'package:salink_mobile/services/saling_beli_service.dart';
import 'package:salink_mobile/screens/panduan_cod.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final SalingBeliService _salingBeliService = SalingBeliService();

  late Future<List<ItemListing>> _catalogFuture;

  @override
  void initState() {
    super.initState();
    _catalogFuture = _salingBeliService.fetchListings();
  }

  void _navigateTo(BuildContext context, Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => page),
    );
  }

  Future<void> _openItemDetail(ItemListing item) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => SalingBeliDetailPage(
          initialItem: item,
        ),
      ),
    );

    // Refresh katalog jika barang dihapus dari halaman detail.
    if (result == true && mounted) {
      setState(() {
        _catalogFuture = _salingBeliService.fetchListings();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaLinkColors.orange,

      appBar: AppBar(
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.yellow,
        elevation: 0,
        title: const Text(
          'SaLink',
          style: TextStyle(
            fontFamily: 'Anton',
            fontSize: 28,
            color: SaLinkColors.yellow,
            letterSpacing: 0.5,
          ),
        ),
      ),

      drawer: const LeftDrawer(),

      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;

          final isMobile = screenWidth <= 680;
          final isTablet = screenWidth > 680 && screenWidth <= 960;

          final crossAxisCount = isMobile ? 1 : (isTablet ? 2 : 4);
          final horizontalPadding = isMobile ? 20.0 : 24.0;
          final heroHeight = isMobile ? 350.0 : 420.0;

          final titleSize = (screenWidth * 0.43).clamp(
            100.0,
            380.0,
          );

          return SingleChildScrollView(
            child: Column(
              children: [
                // HERO SECTION
                SizedBox(
                  height: heroHeight - 65,
                  width: double.infinity,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.bottomCenter,
                    children: [
                      Positioned(
                        left: horizontalPadding,
                        right: horizontalPadding,
                        bottom: -65,
                        child: SizedBox(
                          width: double.infinity,
                          height: heroHeight * 0.85,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.bottomCenter,
                            child: Text(
                              'SaLink',
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: 'Anton',
                                fontSize: titleSize,
                                height: 1.1,
                                color: const Color(0xFFFFF6DC),
                                letterSpacing: -2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // MAIN CONTENT PANEL
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: SaLinkColors.cream,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(70),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 15,
                        offset: Offset(0, -5),
                      ),
                    ],
                  ),

                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    isMobile ? 32 : 44,
                    horizontalPadding,
                    60,
                  ),

                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 1080,
                      ),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // =================================
                          // LAYANAN MAHASISWA
                          // =================================

                          const Text(
                            'LAYANAN MAHASISWA',
                            style: TextStyle(
                              fontFamily: 'Anton',
                              fontSize: 28,
                              color: SaLinkColors.brown,
                              letterSpacing: 0.3,
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'Temukan semua kemudahan aktivitas kampus '
                            'dalam satu genggaman',
                            style: TextStyle(
                              fontSize: 15,
                              color: SaLinkColors.orange,
                              height: 1.5,
                            ),
                          ),

                          const SizedBox(height: 28),

                          // SERVICE CARDS
                          GridView.count(
                            crossAxisCount: crossAxisCount,
                            shrinkWrap: true,
                            physics:
                                const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: 20,
                            mainAxisSpacing: 20,
                            mainAxisExtent: 285,

                            children: [
                              _ServiceCard(
                                emoji: '🛒',
                                title: 'SALING BELI',
                                description:
                                    'Prelove barang kos, buku kuliah, '
                                    'dan peralatan elektronik murah '
                                    'atau hibah gratis sesama mahasiswa UI.',
                                buttonText: 'JELAJAHI BELI',
                                onTap: () => _navigateTo(
                                  context,
                                  const SalingBeliPage(),
                                ),
                              ),

                              _ServiceCard(
                                emoji: '🛵',
                                title: 'SALING NEBENG',
                                description:
                                    'Cari atau tawarkan tebengan hemat '
                                    '& ramah lingkungan di sekeliling '
                                    'area kampus Depok & Salemba.',
                                buttonText: 'CARI TEBENGAN',
                                onTap: () => _navigateTo(
                                  context,
                                  const SalingTebengPage(),
                                ),
                              ),

                              _ServiceCard(
                                emoji: '🍱',
                                title: 'SALING BAGI',
                                description:
                                    'Berbagi makanan berlebih atau '
                                    'peroleh hidangan berkah dari '
                                    'kantin dan sesama rekan mahasiswa.',
                                buttonText: 'LIHAT MAKANAN',
                                onTap: () => _navigateTo(
                                  context,
                                  const SalingBagiPage(),
                                ),
                              ),

                              _ServiceCard(
                                emoji: '🤝',
                                title: 'SALING PINJAM',
                                description:
                                    'Pinjam jas lab, kalkulator saintifik, '
                                    'toga, perkakas, hingga proyektor '
                                    'untuk kegiatan akademik.',
                                buttonText: 'PINJAM BARANG',
                                onTap: () => _navigateTo(
                                  context,
                                  const SalingPinjamPage(),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 50),

                          // =================================
                          // KATALOG SALING BELI
                          // =================================

                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            crossAxisAlignment:
                                CrossAxisAlignment.center,
                            children: [
                              const Expanded(
                                child: Text(
                                  'KATALOG SALING BELI',
                                  style: TextStyle(
                                    fontFamily: 'Anton',
                                    fontSize: 26,
                                    color: SaLinkColors.brown,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),

                              TextButton(
                                onPressed: () => _navigateTo(
                                  context,
                                  const SalingBeliPage(),
                                ),
                                child: const Text(
                                  'LIHAT SEMUA →',
                                  style: TextStyle(
                                    fontFamily: 'Anton',
                                    fontSize: 12,
                                    color: SaLinkColors.orange,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'Temukan barang preloved dan kebutuhan '
                            'mahasiswa dari sesama warga UI.',
                            style: TextStyle(
                              fontSize: 14,
                              color: SaLinkColors.orange,
                              height: 1.5,
                            ),
                          ),

                          const SizedBox(height: 20),

                          // CATALOG DATA FROM API
                          FutureBuilder<List<ItemListing>>(
                            future: _catalogFuture,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(30),
                                    child: CircularProgressIndicator(
                                      color: SaLinkColors.orange,
                                    ),
                                  ),
                                );
                              }

                              if (snapshot.hasError) {
                                return Center(
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.wifi_off,
                                        size: 40,
                                        color: SaLinkColors.orange,
                                      ),
                                      const SizedBox(height: 10),
                                      const Text(
                                        'Gagal memuat katalog barang.',
                                        style: TextStyle(
                                          color: SaLinkColors.brown,
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          setState(() {
                                            _catalogFuture =
                                                _salingBeliService
                                                    .fetchListings();
                                          });
                                        },
                                        child: const Text('Coba Lagi'),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              // Ambil maksimal 4 barang teratas.
                              final items =
                                  (snapshot.data ?? []).take(4).toList();

                              if (items.isEmpty) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Text(
                                      'Belum ada barang yang tersedia.',
                                      style: TextStyle(
                                        color: SaLinkColors.brown,
                                      ),
                                    ),
                                  ),
                                );
                              }

                              final catalogColumns = isMobile
                                  ? 2
                                  : (isTablet ? 3 : 4);

                              final contentWidth =
                                  (screenWidth -
                                          horizontalPadding * 2)
                                      .clamp(280.0, 1080.0);

                              final itemWidth =
                                  (contentWidth -
                                      (catalogColumns - 1) * 12) /
                                  catalogColumns;

                              return GridView.builder(
                                shrinkWrap: true,
                                physics:
                                    const NeverScrollableScrollPhysics(),
                                itemCount: items.length,

                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: catalogColumns,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 16,
                                  mainAxisExtent:
                                      itemWidth * 0.88 + 135,
                                ),

                                itemBuilder: (context, index) {
                                  final item = items[index];

                                  return SalingBeliCard(
                                    item: item,
                                    onTap: () => _openItemDetail(item),
                                    onChatTap: () =>
                                        _openItemDetail(item),
                                  );
                                },
                              );
                            },
                          ),

                          // BANNER PANDUAN KEAMANAN COD
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(top: 28, bottom: 24),
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: SaLinkColors.brown,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      '🤝',
                                      style: TextStyle(fontSize: 30),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'TRANSAKSI LANGSUNG ANTAR PENGGUNA',
                                        style: TextStyle(
                                          fontFamily: 'Anton',
                                          fontSize: 24,
                                          color: SaLinkColors.yellow,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Atur pembayaran langsung dengan penjual dan bertemu di titik COD kampus. Periksa rekening tujuan, konfirmasi dana setelah benar-benar masuk, dan selesaikan transaksi setelah barang diterima.',
                                  style: TextStyle(
                                    color: SaLinkColors.creamLight,
                                    fontSize: 15,
                                    height: 1.6,
                                  ),
                                ),
                                const SizedBox(height: 22),
                                TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const PanduanKeamananCodPage(),
                                      ),
                                    );
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: SaLinkColors.creamLight,
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Pelajari Selengkapnya',
                                        style: TextStyle(
                                          fontFamily: 'Anton',
                                          fontSize: 16,
                                          color: SaLinkColors.creamLight,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Icon(
                                        Icons.arrow_forward,
                                        color: SaLinkColors.creamLight,
                                        size: 18,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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
        },
      ),
    );
  }
}

// =============================================
// SERVICE CARD WIDGET
// =============================================

class _ServiceCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String description;
  final String buttonText;
  final VoidCallback onTap;

  const _ServiceCard({
    required this.emoji,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SaLinkColors.yellow,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),

        child: Padding(
          padding: const EdgeInsets.all(8),

          child: Column(
            children: [
              // ICON AREA
              SizedBox(
                height: 90,
                width: double.infinity,
                child: Center(
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 40),
                  ),
                ),
              ),

              // CARD CONTENT
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                    14,
                    14,
                    14,
                    12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF6DC),
                    borderRadius: BorderRadius.circular(14),
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Anton',
                          fontSize: 19,
                          color: SaLinkColors.brown,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Expanded(
                        child: Text(
                          description,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: SaLinkColors.orange,
                          ),
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      // ACTION BUTTON
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: SaLinkColors.brown,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              buttonText,
                              style: const TextStyle(
                                fontFamily: 'Anton',
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.arrow_forward,
                              size: 13,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
