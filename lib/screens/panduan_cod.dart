import 'package:flutter/material.dart';
import 'package:salink_mobile/theme/salink_colors.dart';
import 'package:salink_mobile/widgets/left_drawer.dart';
import 'package:salink_mobile/screens/menu.dart';

class PanduanKeamananCodPage extends StatelessWidget {
  const PanduanKeamananCodPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaLinkColors.cream,
      appBar: AppBar(
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.creamLight,
        elevation: 0,
        title: const Text(
          'SaLink',
          style: TextStyle(
            fontFamily: 'Anton',
            fontSize: 28,
            color: SaLinkColors.yellow,
          ),
        ),
        iconTheme: const IconThemeData(
          color: SaLinkColors.creamLight,
        ),
      ),
      drawer: const LeftDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 24,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // KEMBALI KE BERANDA
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MyHomePage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: const Text('Kembali ke Beranda'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SaLinkColors.brown,
                      backgroundColor: SaLinkColors.creamLight,
                      side: const BorderSide(
                        color: SaLinkColors.brown,
                        width: 2,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // HEADER
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: SaLinkColors.brown,
                    borderRadius: BorderRadius.circular(22),
                    border: const Border(
                      right: BorderSide(
                        color: SaLinkColors.yellow,
                        width: 5,
                      ),
                      bottom: BorderSide(
                        color: SaLinkColors.yellow,
                        width: 5,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SAFETY GUIDELINES • SALINK',
                        style: TextStyle(
                          color: SaLinkColors.yellow,
                          fontFamily: 'Anton',
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '🛡️',
                            style: TextStyle(fontSize: 30),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'PANDUAN KEAMANAN COD KAMPUS UI',
                              style: TextStyle(
                                fontFamily: 'Anton',
                                fontSize: 25,
                                color: SaLinkColors.creamLight,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'SaLink mengedepankan keamanan dan kenyamanan antar mahasiswa. Ikuti panduan praktis berikut saat bertemu langsung (Cash on Delivery / serah terima barang) di lingkungan kampus Universitas Indonesia.',
                        style: TextStyle(
                          color: SaLinkColors.creamLight,
                          fontSize: 15,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // PANDUAN 1
                _GuideCard(
                  icon: '📍',
                  title: '1. PILIH TITIK TEMU RAMAI & TERANG DI KAMPUS',
                  children: [
                    const Text(
                      'Selalu sepakati lokasi pertemuan di area publik yang ramai dan diawasi oleh petugas keamanan / CCTV kampus UI. Rekomendasi titik temu resmi SaLink:',
                      style: _bodyStyle,
                    ),
                    const SizedBox(height: 10),
                    _bullet(
                      'Perpustakaan Pusat UI (The Crystal of Knowledge): Area lobi utama atau dekat Starbucks/jembatan teksas.',
                      boldText: 'Perpustakaan Pusat UI (The Crystal of Knowledge)',
                    ),
                    _bullet(
                      'Stasiun UI / Stasiun Pondok Cina: Area pintu keluar utama atau minimarket stasiun.',
                      boldText: 'Stasiun UI / Stasiun Pondok Cina',
                    ),
                    _bullet(
                      'Kantin & Lobi Fakultas Masing-Masing: Contohnya Kantin Dallas (FIK), Kantin Takor (FT), atau Lobi Gedung Baru Fasilkom.',
                      boldText: 'Kantin & Lobi Fakultas Masing-Masing',
                    ),
                    _bullet(
                      'Pusgiwa UI: Area lobi dan selasar depan.',
                      boldText: 'Pusgiwa UI',
                    ),
                  ],
                ),

                // PANDUAN 2
                _GuideCard(
                  icon: '⏰',
                  title: '2. ATUR WAKTU DI JAM AKTIF KAMPUS',
                  children: [
                    _richText([
                      const TextSpan(
                        text:
                            'Hindari membuat janji COD larut malam di tempat sepi. Waktu yang disarankan adalah ',
                      ),
                      const TextSpan(
                        text: 'pukul 08.00 s.d. 18.00 WIB',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const TextSpan(
                        text:
                            ' saat aktivitas perkuliahan masih ramai dan bus kuning (Bikun) masih beroperasi optimal.',
                      ),
                    ]),
                  ],
                ),

                // PANDUAN 3
                _GuideCard(
                  icon: '🔍',
                  title: '3. CEK KONDISI FISIK BARANG DI TEMPAT',
                  children: const [
                    Text(
                      'Bagi pembeli atau peminjam, luangkan waktu 3-5 menit untuk memeriksa kelengkapan dan kondisi fisik barang (fungsi alat elektronik, kelengkapan halaman buku, kebersihan pakaian) sebelum mengonfirmasi transaksi selesai di tracker.',
                      style: _bodyStyle,
                    ),
                  ],
                ),

                // PANDUAN 4
                _GuideCard(
                  icon: '💬',
                  title: '4. GUNAKAN FITUR CHAT RESMI SALINK',
                  children: const [
                    Text(
                      'Gunakan fitur percakapan terintegrasi di web SaLink untuk menyepakati harga nego, nomor rekening, dan jam janji temu agar rekam jejak transaksi tercatat dengan aman jika terjadi kendala.',
                      style: _bodyStyle,
                    ),
                  ],
                ),

                // PANDUAN 5
                _GuideCard(
                  icon: '🚨',
                  title: '5. KONTAK BANTUAN & KEAMANAN KAMPUS UI (PLK UI)',
                  children: [
                    _richText([
                      const TextSpan(
                        text:
                            'Jika Anda merasa curiga, merasa tidak aman, atau mengalami insiden di lingkungan kampus UI, segera dekati pos Satpam terdekat atau hubungi ',
                      ),
                      const TextSpan(
                        text: 'Pusat Pengamanan Lingkungan Kampus (PLK UI)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const TextSpan(text: ' di nomor '),
                      const TextSpan(
                        text: '(021) 7867222 ext. 100/101',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const TextSpan(text: ' atau Emergency 112.'),
                    ]),
                  ],
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const TextStyle _bodyStyle = TextStyle(
    color: SaLinkColors.brown,
    fontSize: 15,
    height: 1.7,
  );

  static Widget _bullet(String text, {required String boldText}) {
    final start = text.indexOf(boldText);
    final end = start + boldText.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  ', style: _bodyStyle),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: _bodyStyle,
                children: [
                  TextSpan(text: text.substring(0, start)),
                  TextSpan(
                    text: boldText,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: text.substring(end)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _richText(List<TextSpan> spans) {
    return RichText(
      text: TextSpan(
        style: _bodyStyle,
        children: spans,
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final String icon;
  final String title;
  final List<Widget> children;

  const _GuideCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: SaLinkColors.yellow,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: SaLinkColors.brown,
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: SaLinkColors.brown,
            offset: Offset(4, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                icon,
                style: const TextStyle(fontSize: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Anton',
                    fontSize: 18,
                    color: SaLinkColors.brown,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}
