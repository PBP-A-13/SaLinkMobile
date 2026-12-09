
import 'package:flutter/material.dart';
import 'package:salink_mobile/theme/salink_colors.dart';
import 'package:salink_mobile/widgets/left_drawer.dart';
import 'package:salink_mobile/screens/menu.dart';

class FAQPage extends StatelessWidget {
  const FAQPage({super.key});

  static const List<Map<String, String>> _faqs = [
    {
      'question': 'Apa itu platform SaLink?',
      'answer':
          'SaLink adalah platform terintegrasi mahasiswa Universitas Indonesia yang bertujuan mewujudkan gaya hidup kampus berkelanjutan (sustainable living). Di SaLink, mahasiswa dapat memperjualbelikan barang bekas (Saling Beli), meminjamkan alat belajar (Saling Pinjam), membagikan makanan berlebih (Saling Bagi), dan berbagi tumpangan motor/mobil di seputar kampus (Saling Tebeng).',
    },
    {
      'question': 'Bagaimana sistem pembayaran dan COD di Saling Beli?',
      'answer':
          'Pembayaran dilakukan secara langsung (direct transfer) ke rekening bank atau e-wallet penjual tanpa biaya admin platform. Pembeli mengunggah konfirmasi transfer di tracker, penjual memverifikasi dana masuk, lalu kedua pihak menyepakati jadwal temu COD di kampus untuk serah terima barang. Khusus barang hibah gratis (Rp0), tahapan pembayaran otomatis ditiadakan.',
    },
    {
      'question':
          'Apakah barang yang sudah terjual akan tetap muncul di katalog?',
      'answer':
          'Tidak. Barang yang status transaksinya telah selesai otomatis disembunyikan dari katalog utama agar etalase barang tetap segar dan hanya menampilkan barang yang masih tersedia bagi pembeli lain. Penjual juga memiliki kontrol penuh untuk mengedit detail atau menghapus barang dagangan miliknya kapan saja.',
    },
    {
      'question': 'Bagaimana aturan username akun SaLink?',
      'answer':
          'Setiap username di SaLink bersifat unik. Anda dapat mengganti username profil kapan pun di halaman Akun. Jika Anda mengubah username lama Anda atau menghapus akun, maka username lama tersebut otomatis dibebaskan dan dapat digunakan oleh pengguna lain.',
    },
  ];

  static const List<String> _terms = [
    'Pengguna dilarang memperjualbelikan atau membagikan barang ilegal, senjata tajam, zat terlarang, atau barang yang melanggar peraturan perundang-undangan RI dan tata tertib Universitas Indonesia.',
    'Setiap barang yang ditawarkan wajib mencantumkan deskripsi kondisi sebenarnya secara jujur dan transparan.',
    'Kedua belah pihak bertanggung jawab penuh atas kesepakatan janji temu COD dan kondisi fisik barang saat serah terima di kampus.',
    'Pengguna wajib menjaga etika komunikasi yang sopan dan saling menghargai sesama sivitas akademika UI.',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaLinkColors.cream,
      appBar: AppBar(
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.creamLight,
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
        elevation: 0,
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
                      side: const BorderSide(
                        color: SaLinkColors.brown,
                        width: 2,
                      ),
                      backgroundColor: SaLinkColors.creamLight,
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

                // HEADER FAQ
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
                        'PUSAT BANTUAN • SALINK',
                        style: TextStyle(
                          color: SaLinkColors.yellow,
                          fontFamily: 'Anton',
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text(
                            '❓',
                            style: TextStyle(fontSize: 30),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'FAQ & SYARAT KETENTUAN',
                              style: TextStyle(
                                fontFamily: 'Anton',
                                fontSize: 26,
                                color: SaLinkColors.creamLight,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Pertanyaan umum seputar layanan SaLink, tata cara penggunaan modul, dan kebijakan komunitas mahasiswa Universitas Indonesia.',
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

                // DAFTAR FAQ
                ..._faqs.map(
                  (faq) => _FAQItem(
                    question: faq['question']!,
                    answer: faq['answer']!,
                  ),
                ),

                const SizedBox(height: 8),

                // SYARAT DAN KETENTUAN
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: SaLinkColors.yellow,
                    borderRadius: BorderRadius.circular(18),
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
                      const Row(
                        children: [
                          Text('📜', style: TextStyle(fontSize: 21)),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'SYARAT & KETENTUAN KOMUNITAS SALINK',
                              style: TextStyle(
                                fontFamily: 'Anton',
                                fontSize: 19,
                                color: SaLinkColors.brown,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ...List.generate(
                        _terms.length,
                        (index) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${index + 1}.',
                                style: const TextStyle(
                                  color: SaLinkColors.brown,
                                  fontSize: 15,
                                  height: 1.6,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  _terms[index],
                                  style: const TextStyle(
                                    color: SaLinkColors.brown,
                                    fontSize: 15,
                                    height: 1.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FAQItem extends StatelessWidget {
  final String question;
  final String answer;

  const _FAQItem({
    required this.question,
    required this.answer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: SaLinkColors.orange.withValues(alpha: 0.12),
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 5,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            16,
            0,
            16,
            16,
          ),
          iconColor: SaLinkColors.brown,
          collapsedIconColor: SaLinkColors.brown,
          title: Text(
            question,
            style: const TextStyle(
              fontFamily: 'Anton',
              fontSize: 17,
              color: SaLinkColors.brown,
            ),
          ),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: SaLinkColors.creamLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                answer,
                style: const TextStyle(
                  color: SaLinkColors.orange,
                  fontSize: 15,
                  height: 1.7,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
