import 'package:flutter/material.dart';
import 'package:salink_mobile/models/makanan.dart';
import 'package:salink_mobile/services/saling_bagi_service.dart';
import 'package:salink_mobile/theme/salink_colors.dart';

class JanjiTemuPage extends StatefulWidget {
  const JanjiTemuPage({super.key});

  @override
  State<JanjiTemuPage> createState() => _JanjiTemuPageState();
}

class _JanjiTemuPageState extends State<JanjiTemuPage> {
  final _service = SalingBagiService();
  late Future<JanjiTemuList> _janjiFuture;
  String? _currentUsername;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  void _loadInitial() {
    _janjiFuture = _service.fetchJanjiTemu();
    _service.getCurrentUsername().then((name) {
      if (mounted) setState(() => _currentUsername = name);
    });
  }

  Future<void> _refresh() async {
    final future = _service.fetchJanjiTemu();
    setState(() => _janjiFuture = future);
    await future;
  }

  String _formatDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month/${dt.year}';
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute WIB';
  }

  Color _statusBgColor(String status) {
    switch (status) {
      case 'APPROVED':
        return Colors.green.shade100;
      case 'REJECTED':
        return Colors.red.shade100;
      case 'COMPLETED':
        return SaLinkColors.brown;
      default:
        return SaLinkColors.cream;
    }
  }

  Color _statusTextColor(String status) {
    switch (status) {
      case 'APPROVED':
        return Colors.green.shade900;
      case 'REJECTED':
        return Colors.red.shade900;
      case 'COMPLETED':
        return SaLinkColors.yellow;
      default:
        return SaLinkColors.brown;
    }
  }

  Future<void> _ubahStatus(JanjiTemu janji, String statusBaru) async {
    final res = await _service.updateStatusJanjiTemu(
      janjiId: janji.id,
      status: statusBaru,
      makananIdToClose: statusBaru == 'COMPLETED' ? janji.makananId : null,
    );
    if (!mounted) return;
    if (res['success'] == true) {
      final msg = statusBaru == 'APPROVED'
          ? 'Janji temu berhasil disetujui!'
          : statusBaru == 'REJECTED'
              ? 'Janji temu telah ditolak.'
              : 'Janji temu ditandai selesai!';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SaLinkColors.brown,
          content: Text(
            msg,
            style: const TextStyle(color: SaLinkColors.creamLight),
          ),
        ),
      );
      await _refresh();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(res['message'].toString()),
        ),
      );
    }
  }

  Future<void> _batalkanJanji(JanjiTemu janji) async {
    final res = await _service.deleteJanjiTemu(janji.id);
    if (!mounted) return;
    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: SaLinkColors.brown,
          content: Text(
            'Janji temu berhasil dibatalkan.',
            style: TextStyle(color: SaLinkColors.creamLight),
          ),
        ),
      );
      await _refresh();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(res['message'].toString()),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaLinkColors.cream,
      appBar: AppBar(
        title: const Text(
          'Janji Temu Saya',
          style: TextStyle(
            fontFamily: 'Anton',
            fontSize: 22,
            letterSpacing: 0.5,
          ),
        ),
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.yellow,
      ),
      body: RefreshIndicator(
        color: SaLinkColors.orange,
        onRefresh: _refresh,
        child: FutureBuilder<JanjiTemuList>(
          future: _janjiFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: SaLinkColors.orange),
              );
            }
            if (snapshot.hasError) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 48,
                    color: SaLinkColors.orange,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Gagal memuat janji temu:\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: SaLinkColors.brown),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: ElevatedButton(
                      onPressed: _refresh,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SaLinkColors.orange,
                        foregroundColor: SaLinkColors.creamLight,
                      ),
                      child: const Text('Coba Lagi'),
                    ),
                  ),
                ],
              );
            }

            final allItems = snapshot.data ?? [];
            final permintaanSaya = _currentUsername == null
                ? <JanjiTemu>[]
                : allItems
                    .where((j) => j.pengambil == _currentUsername)
                    .toList();
            final permintaanMasuk = _currentUsername == null
                ? allItems
                : allItems
                    .where((j) => j.pengambil != _currentUsername)
                    .toList();

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'YOUR PICKUP SCHEDULE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: SaLinkColors.orange,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Janji Temu Saya',
                  style: TextStyle(
                    fontFamily: 'Anton',
                    fontSize: 28,
                    color: SaLinkColors.brown,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Kelola permintaan pengambilan makanan dan jadwal pertemuanmu dengan mahasiswa lain.',
                  style: TextStyle(fontSize: 13, color: SaLinkColors.brown),
                ),
                const SizedBox(height: 24),

                // SECTION 1: SEBAGAI PEMBERI
                const Text(
                  'SEBAGAI PEMBERI',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: SaLinkColors.orange,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Permintaan Masuk',
                  style: TextStyle(
                    fontFamily: 'Anton',
                    fontSize: 22,
                    color: SaLinkColors.brown,
                  ),
                ),
                const Text(
                  'Mahasiswa yang ingin mengambil makananmu.',
                  style: TextStyle(fontSize: 12, color: SaLinkColors.brown),
                ),
                const SizedBox(height: 12),
                if (permintaanMasuk.isEmpty)
                  _buildEmptyBox(
                    icon: Icons.mark_email_unread_outlined,
                    title: 'Belum Ada Permintaan Masuk',
                    subtitle: 'Permintaan pengambilan makananmu akan muncul di sini.',
                  )
                else
                  ...permintaanMasuk.map(
                    (j) => _buildJanjiCard(j, asPemberi: true),
                  ),

                const SizedBox(height: 24),

                // SECTION 2: SEBAGAI PENGAMBIL
                const Text(
                  'SEBAGAI PENGAMBIL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: SaLinkColors.orange,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Permintaan Saya',
                  style: TextStyle(
                    fontFamily: 'Anton',
                    fontSize: 22,
                    color: SaLinkColors.brown,
                  ),
                ),
                const Text(
                  'Pantau janji temu makanan yang kamu ajukan.',
                  style: TextStyle(fontSize: 12, color: SaLinkColors.brown),
                ),
                const SizedBox(height: 12),
                if (permintaanSaya.isEmpty)
                  _buildEmptyBox(
                    icon: Icons.event_note_outlined,
                    title: 'Belum Ada Janji Temu',
                    subtitle: 'Janji temu yang kamu ajukan akan muncul di sini.',
                    showCariButton: true,
                  )
                else
                  ...permintaanSaya.map(
                    (j) => _buildJanjiCard(j, asPemberi: false),
                  ),
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyBox({
    required IconData icon,
    required String title,
    required String subtitle,
    bool showCariButton = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: SaLinkColors.creamLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SaLinkColors.brown, width: 1.5),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: SaLinkColors.orange),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: SaLinkColors.brown,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: SaLinkColors.brown),
          ),
          if (showCariButton) ...[
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: SaLinkColors.orange,
                foregroundColor: SaLinkColors.creamLight,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: SaLinkColors.brown, width: 2),
                ),
              ),
              child: const Text(
                'CARI MAKANAN →',
                style: TextStyle(fontFamily: 'Anton', letterSpacing: 0.5),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildJanjiCard(JanjiTemu janji, {required bool asPemberi}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SaLinkColors.creamLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SaLinkColors.brown, width: 2),
        boxShadow: const [
          BoxShadow(color: SaLinkColors.brown, offset: Offset(4, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            asPemberi ? 'MAKANAN' : 'PENGAMBILAN',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
              color: SaLinkColors.orange,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            janji.makananNama,
            style: const TextStyle(
              fontFamily: 'Anton',
              fontSize: 20,
              color: SaLinkColors.brown,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _statusBgColor(janji.status),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              janji.statusDisplay,
              style: TextStyle(
                color: _statusTextColor(janji.status),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Pengambil: ${janji.pengambil}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: SaLinkColors.brown,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tanggal: ${_formatDate(janji.waktuJanji)}',
            style: const TextStyle(fontSize: 13, color: SaLinkColors.brown),
          ),
          const SizedBox(height: 4),
          Text(
            'Jam: ${_formatTime(janji.waktuJanji)}',
            style: const TextStyle(fontSize: 13, color: SaLinkColors.brown),
          ),
          const SizedBox(height: 14),
          if (asPemberi && janji.status == 'PENDING')
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _ubahStatus(janji, 'APPROVED'),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text(
                      'SETUJUI',
                      style: TextStyle(fontFamily: 'Anton', letterSpacing: 0.5),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade800,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: const BorderSide(
                          color: SaLinkColors.brown,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _ubahStatus(janji, 'REJECTED'),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text(
                      'TOLAK',
                      style: TextStyle(fontFamily: 'Anton', letterSpacing: 0.5),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: SaLinkColors.cream,
                      foregroundColor: SaLinkColors.brown,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(
                        color: SaLinkColors.brown,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          if (asPemberi && janji.status == 'APPROVED')
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _ubahStatus(janji, 'COMPLETED'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SaLinkColors.brown,
                  foregroundColor: SaLinkColors.yellow,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  'TANDAI SELESAI',
                  style: TextStyle(fontFamily: 'Anton', letterSpacing: 0.5),
                ),
              ),
            ),
          if (!asPemberi && janji.status == 'PENDING')
            OutlinedButton.icon(
              onPressed: () => _batalkanJanji(janji),
              icon: const Icon(Icons.cancel_outlined, size: 18),
              label: const Text('Batalkan Permintaan'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade700,
                side: BorderSide(color: Colors.red.shade700),
              ),
            ),
        ],
      ),
    );
  }
}