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

  String _formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year}, $hour:$minute WIB';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'APPROVED':
        return Colors.green.shade700;
      case 'REJECTED':
        return Colors.red.shade700;
      case 'COMPLETED':
        return SaLinkColors.brown;
      default:
        return SaLinkColors.orange;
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SaLinkColors.brown,
          content: Text(
            'Status janji temu diubah menjadi $statusBaru.',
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
          style: TextStyle(fontWeight: FontWeight.bold),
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

            final items = snapshot.data ?? [];
            if (items.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 48),
                  Icon(
                    Icons.handshake_outlined,
                    size: 56,
                    color: SaLinkColors.orange,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Belum Ada Janji Temu',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: SaLinkColors.brown,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Pastikan kamu sudah login dan ajukan janji temu pada makanan yang tersedia.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: SaLinkColors.brown),
                  ),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) => _buildJanjiCard(items[index]),
            );
          },
        ),
      ),
    );
  }

  Widget _buildJanjiCard(JanjiTemu janji) {
    final isPengambil =
        _currentUsername != null && janji.pengambil == _currentUsername;
    final canActAsPemberi = _currentUsername == null || !isPengambil;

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
          Row(
            children: [
              Expanded(
                child: Text(
                  janji.makananNama,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: SaLinkColors.brown,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _statusColor(janji.status),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  janji.statusDisplay,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Pengambil: @${janji.pengambil}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: SaLinkColors.brown,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Waktu Janji: ${_formatDateTime(janji.waktuJanji)}',
            style: const TextStyle(fontSize: 13, color: SaLinkColors.brown),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (janji.status == 'PENDING' && canActAsPemberi) ...[
                ElevatedButton(
                  onPressed: () => _ubahStatus(janji, 'APPROVED'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Setujui'),
                ),
                OutlinedButton(
                  onPressed: () => _ubahStatus(janji, 'REJECTED'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                    side: BorderSide(color: Colors.red.shade700),
                  ),
                  child: const Text('Tolak'),
                ),
              ],
              if (janji.status == 'APPROVED' && canActAsPemberi)
                ElevatedButton(
                  onPressed: () => _ubahStatus(janji, 'COMPLETED'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SaLinkColors.brown,
                    foregroundColor: SaLinkColors.yellow,
                  ),
                  child: const Text('Tandai Selesai'),
                ),
              if (janji.status == 'PENDING' && isPengambil)
                OutlinedButton(
                  onPressed: () => _batalkanJanji(janji),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                    side: BorderSide(color: Colors.red.shade700),
                  ),
                  child: const Text('Batalkan'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}