import 'package:flutter/material.dart';
import 'package:salink_mobile/models/borrow_item.dart';
import 'package:salink_mobile/screens/auth/login_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/pinjam_utils.dart';
import 'package:salink_mobile/screens/saling_pinjam/saling_pinjam_form_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/saling_pinjam_my_borrows_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/widgets/pinjam_request_sheet.dart';
import 'package:salink_mobile/services/saling_pinjam_service.dart';
import 'package:salink_mobile/theme/salink_colors.dart';

/// Detail barang (item_detail.html di web). Pop dengan `true` kalau ada perubahan data.
class SalingPinjamDetailPage extends StatefulWidget {
  final String itemId;

  const SalingPinjamDetailPage({super.key, required this.itemId});

  @override
  State<SalingPinjamDetailPage> createState() => _SalingPinjamDetailPageState();
}

class _SalingPinjamDetailPageState extends State<SalingPinjamDetailPage> {
  final SalingPinjamService _service = SalingPinjamService();

  BorrowItem? _item;
  bool _loading = true;
  bool _loggedIn = false;
  bool _changed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final loggedIn = await _service.isLoggedIn();
      final item = await _service.fetchItemDetail(widget.itemId);
      if (!mounted) return;
      setState(() {
        _item = item;
        _loggedIn = loggedIn;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Barang tidak bisa dimuat.';
        _loading = false;
      });
    }
  }

  Future<void> _edit() async {
    final res = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SalingPinjamFormPage(itemToEdit: _item),
      ),
    );
    if (res == true) {
      _changed = true;
      _load();
    }
  }

  Future<void> _delete() async {
    final item = _item!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SaLinkColors.creamLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Hapus barang ini?', style: anton(18)),
        content: Text(
          '"${item.name}" akan dihapus beserta pengajuan yang masih menunggu. '
          'Barang yang sedang dipinjam tidak bisa dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Batal',
              style: TextStyle(color: SaLinkColors.brown),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Color(0xFFB3261E)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final res = await _service.deleteItem(item.id);
    if (!mounted) return;
    showPinjamSnack(
      context,
      res['message']?.toString() ?? 'Barang dihapus.',
      error: res['success'] != true,
    );
    if (res['success'] == true) Navigator.pop(context, true);
  }

  Future<void> _request() async {
    final ok = await showPinjamRequestSheet(
      context,
      item: _item!,
      startDate: dateOnly(DateTime.now()),
    );
    if (ok) {
      _changed = true;
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SalingPinjamMyBorrowsPage()),
      );
    }
  }

  Future<void> _loginToRequest() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    if (!mounted) return;
    final loggedIn = await _service.isLoggedIn();
    if (mounted) setState(() => _loggedIn = loggedIn);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        backgroundColor: SaLinkColors.cream,
        appBar: AppBar(
          backgroundColor: SaLinkColors.brown,
          foregroundColor: SaLinkColors.yellow,
          title: Text(
            'SaLink - Pinjam',
            style: anton(22, color: SaLinkColors.yellow, spacing: 1.2),
          ),
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: SaLinkColors.orange),
              )
            : _error != null || _item == null
            ? Center(child: Text(_error ?? 'Barang tidak ditemukan.'))
            : _buildBody(_item!),
      ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: SaLinkColors.creamLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: anton(10, color: SaLinkColors.brown.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 3),
          Text(value, style: anton(14)),
        ],
      ),
    );
  }

  Widget _buildBody(BorrowItem item) {
    final canRequest = !item.isOwner && item.isAvailable;

    return RefreshIndicator(
      color: SaLinkColors.orange,
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context, _changed),
              child: Text(
                '← Kembali ke jadwal pinjam',
                style: anton(12, color: SaLinkColors.orange),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 240,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [
                  BoxShadow(color: SaLinkColors.orange, offset: Offset(0, 4)),
                ],
              ),
              child: PinjamImage(url: item.imageUrl, radius: 26, iconSize: 64),
            ),
            const SizedBox(height: 18),
            StatusPill.item(item.status),
            const SizedBox(height: 8),
            Text(item.name, style: anton(34, spacing: 0.3)),
            Text(
              'Dipinjamkan oleh ${item.ownerUsername}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: SaLinkColors.brown.withValues(alpha: 0.75),
              ),
            ),
            const SizedBox(height: 14),
            _infoTile('Lokasi pengambilan', item.pickupLocation),
            const SizedBox(height: 8),
            _infoTile('Kondisi', conditionLabel(item.condition)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _infoTile(
                    'Maksimal pinjam',
                    '${item.maxDurationDays} hari',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _infoTile(
                    'Uang jaminan',
                    depositLabel(item.depositFee),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _infoTile('Kategori', categoryLabel(item.category)),
            const SizedBox(height: 18),
            Text('Deskripsi', style: anton(22)),
            const SizedBox(height: 6),
            Text(
              item.description,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: SaLinkColors.brown,
              ),
            ),
            const SizedBox(height: 20),
            if (item.isOwner)
              _buildOwnerCard()
            else
              _buildBorrowerCard(item, canRequest),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: SaLinkColors.creamLight,
      borderRadius: BorderRadius.circular(22),
    ),
    child: child,
  );

  Widget _buildOwnerCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Kelola Barang', style: anton(20)),
          const SizedBox(height: 6),
          Text(
            'Ini barang kamu. Pengajuan yang masuk bisa kamu lihat di halaman Pinjaman Saya.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: SaLinkColors.brown.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              PinjamButton(label: 'Edit Barang', onPressed: _edit),
              PinjamButton(
                label: 'Lihat Pengajuan Masuk',
                outlined: true,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SalingPinjamMyBorrowsPage(),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 28, color: Color(0xFFE6D9B5)),
          GestureDetector(
            onTap: _delete,
            child: Text(
              'Hapus barang ini ▾',
              style: anton(12, color: const Color(0xFFB3261E)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBorrowerCard(BorrowItem item, bool canRequest) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ajukan Peminjaman', style: anton(20)),
          const SizedBox(height: 6),
          Text(
            !_loggedIn
                ? 'Login dulu untuk mengajukan peminjaman.'
                : (canRequest
                      ? 'Pilih tanggal pinjam dan kembali, lalu kirim ke pemilik.'
                      : 'Maaf, barang ini sedang tidak tersedia untuk dipinjam.'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: SaLinkColors.brown.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 14),
          PinjamButton(
            label: _loggedIn ? 'Ajukan Pinjam' : 'Login untuk Meminjam',
            onPressed: !_loggedIn
                ? _loginToRequest
                : (canRequest ? _request : null),
          ),
        ],
      ),
    );
  }
}
