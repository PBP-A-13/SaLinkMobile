import 'package:flutter/material.dart';
import 'package:salink_mobile/models/borrow_item.dart';
import 'package:salink_mobile/screens/auth/login_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/pinjam_utils.dart';
import 'package:salink_mobile/screens/saling_pinjam/saling_pinjam_detail_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/saling_pinjam_form_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/widgets/pinjam_item_card.dart';
import 'package:salink_mobile/services/saling_pinjam_service.dart';
import 'package:salink_mobile/theme/salink_colors.dart';

/// Halaman "Pinjaman Saya" (my_borrows.html di web): pengajuan masuk,
/// barang yang aku pinjam, dan barang saya.
class SalingPinjamMyBorrowsPage extends StatefulWidget {
  const SalingPinjamMyBorrowsPage({super.key});

  @override
  State<SalingPinjamMyBorrowsPage> createState() => _SalingPinjamMyBorrowsPageState();
}

class _SalingPinjamMyBorrowsPageState extends State<SalingPinjamMyBorrowsPage> {
  final SalingPinjamService _service = SalingPinjamService();
  final GlobalKey _incomingKey = GlobalKey();
  final GlobalKey _borrowedKey = GlobalKey();
  final GlobalKey _mineKey = GlobalKey();

  List<ActiveBorrowSlot> _asOwner = [];
  List<ActiveBorrowSlot> _asBorrower = [];
  List<BorrowItem> _myItems = [];
  bool _loading = true;
  bool _loggedIn = true;
  bool _changed = false;
  String? _busyId; // id pengajuan yang sedang diproses

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    final loggedIn = await _service.isLoggedIn();
    if (!loggedIn) {
      if (!mounted) return;
      setState(() {
        _loggedIn = false;
        _loading = false;
      });
      return;
    }
    try {
      final data = await _service.fetchMyBorrows();
      if (!mounted) return;
      setState(() {
        _loggedIn = true;
        _asOwner = (data['as_owner'] as List<ActiveBorrowSlot>?) ?? [];
        _asBorrower = (data['as_borrower'] as List<ActiveBorrowSlot>?) ?? [];
        _myItems = (data['my_items'] as List<BorrowItem>?) ?? [];
        _loading = false;
      });
    } on PinjamAuthException {
      if (!mounted) return;
      setState(() {
        _loggedIn = false;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showPinjamSnack(
        context,
        'Gagal memuat pinjaman: ${e.toString().replaceFirst('Exception: ', '')}',
        error: true,
      );
    }
  }

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  }

  Future<void> _run(String requestId, Future<Map<String, dynamic>> Function() action) async {
    setState(() => _busyId = requestId);
    final res = await action();
    if (!mounted) return;
    setState(() => _busyId = null);
    showPinjamSnack(
      context,
      res['message']?.toString() ?? (res['success'] == true ? 'Berhasil.' : 'Gagal.'),
      error: res['success'] != true,
    );
    _changed = true;
    _load(silent: true);
  }

  Future<void> _deleteItem(BorrowItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SaLinkColors.creamLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Hapus barang ini?', style: anton(18)),
        content: Text('"${item.name}" akan dihapus dari daftar Barang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: SaLinkColors.brown)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Color(0xFFB3261E))),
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
    _changed = true;
    _load(silent: true);
  }

  Future<void> _openForm({BorrowItem? item}) async {
    final res = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => SalingPinjamFormPage(itemToEdit: item)),
    );
    if (res == true) {
      _changed = true;
      _load(silent: true);
    }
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
          title: Text('SaLink - Pinjam', style: anton(22, color: SaLinkColors.yellow, spacing: 1.2)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: SaLinkColors.orange))
            : !_loggedIn
                ? _buildLoginPrompt()
                : RefreshIndicator(
                    color: SaLinkColors.orange,
                    onRefresh: _load,
                    child: _buildBody(),
                  ),
      ),
    );
  }

  Widget _buildLoginPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Login untuk melihat pinjamanmu.', style: anton(18), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            PinjamButton(
              label: 'Login',
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginPage()));
                if (mounted) _load();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, int count, GlobalKey key) {
    return GestureDetector(
      onTap: () => _scrollTo(key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: SaLinkColors.creamLight,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: anton(11)),
            const SizedBox(width: 6),
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: SaLinkColors.brown, shape: BoxShape.circle),
              child: Text('$count', style: anton(10, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, GlobalKey key, {Widget? trailing}) {
    return Padding(
      key: key,
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(text, style: anton(22)),
          ?trailing,
        ],
      ),
    );
  }

  Widget _empty(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: SaLinkColors.creamLight,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: SaLinkColors.brown.withValues(alpha: 0.7),
          ),
        ),
      );

  Widget _buildBody() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context, _changed),
          child: Text('← Kembali ke jadwal pinjam', style: anton(12, color: SaLinkColors.orange)),
        ),
        const SizedBox(height: 10),
        Text('Pinjaman Saya', style: anton(34, spacing: 0.5)),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip('Pengajuan masuk', _asOwner.length, _incomingKey),
              const SizedBox(width: 8),
              _chip('Barang yang aku pinjam', _asBorrower.length, _borrowedKey),
              const SizedBox(width: 8),
              _chip('Barang saya', _myItems.length, _mineKey),
            ],
          ),
        ),

        // ---- Pengajuan masuk (aku sebagai pemilik)
        _sectionTitle('Pengajuan Masuk', _incomingKey),
        if (_asOwner.isEmpty)
          _empty('Belum ada pengajuan masuk untuk barangmu.')
        else
          ..._asOwner.map((s) => _requestRow(s, asOwner: true)),

        // ---- Barang yang aku pinjam (aku sebagai peminjam)
        _sectionTitle('Barang yang Aku Pinjam', _borrowedKey),
        if (_asBorrower.isEmpty)
          _empty('Kamu belum meminjam barang apa pun.')
        else
          ..._asBorrower.map((s) => _requestRow(s, asOwner: false)),

        // ---- Barang saya
        _sectionTitle(
          'Barang Saya',
          _mineKey,
          trailing: GestureDetector(
            onTap: () => _openForm(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: SaLinkColors.yellow,
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [BoxShadow(color: SaLinkColors.brown, offset: Offset(0, 3))],
              ),
              child: Text('+ Pinjamkan Barang', style: anton(11)),
            ),
          ),
        ),
        if (_myItems.isEmpty)
          _empty('Kamu belum meminjamkan barang apa pun.')
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.78,
              crossAxisSpacing: 10,
              mainAxisSpacing: 12,
            ),
            itemCount: _myItems.length,
            itemBuilder: (_, i) {
              final item = _myItems[i];
              return PinjamItemCard(
                item: item,
                showLocation: false,
                onTap: () async {
                  final changed = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(builder: (_) => SalingPinjamDetailPage(itemId: item.id)),
                  );
                  if (changed == true) {
                    _changed = true;
                    _load(silent: true);
                  }
                },
                onEdit: () => _openForm(item: item),
                onDelete: () => _deleteItem(item),
              );
            },
          ),
      ],
    );
  }

  /// Satu baris pengajuan. [asOwner] = true untuk "Pengajuan Masuk", false untuk "Barang yang Aku Pinjam".
  Widget _requestRow(ActiveBorrowSlot slot, {required bool asOwner}) {
    final busy = _busyId == slot.id;
    final subtitle = asOwner
        ? 'Dari ${slot.borrowerUsername} · ${formatDMY(slot.startDate)} - ${formatDMY(slot.endDate)}'
        : 'Milik ${slot.item.ownerUsername} · ${formatDMY(slot.startDate)} - ${formatDMY(slot.endDate)}';

    final actions = <Widget>[];

    if (asOwner && slot.status == 'PENDING') {
      actions.add(PinjamButton(
        label: 'Tolak',
        outlined: true,
        dense: true,
        onPressed: busy ? null : () => _run(slot.id, () => _service.updateRequestStatus(slot.id, 'REJECTED')),
      ));
      actions.add(PinjamButton(
        label: 'Setujui',
        dense: true,
        onPressed: busy ? null : () => _run(slot.id, () => _service.updateRequestStatus(slot.id, 'APPROVED')),
      ));
    }

    if (slot.canConfirmHandover) {
      actions.add(PinjamButton(
        label: asOwner ? 'Sudah diserahkan' : 'Sudah diterima',
        dense: true,
        onPressed: busy ? null : () => _run(slot.id, () => _service.confirmHandover(slot.id)),
      ));
    }

    if (slot.canConfirmReturn) {
      actions.add(PinjamButton(
        label: asOwner ? 'Sudah dikembalikan' : 'Sudah kukembalikan',
        dense: true,
        onPressed: busy ? null : () => _run(slot.id, () => _service.confirmReturn(slot.id)),
      ));
    }

    if (!asOwner && slot.canCancel) {
      actions.add(PinjamButton(
        label: 'Batalkan',
        outlined: true,
        dense: true,
        onPressed: busy ? null : () => _run(slot.id, () => _service.cancelRequest(slot.id)),
      ));
    }

    final progress = slot.handoverStatusDisplay.isNotEmpty
        ? slot.handoverStatusDisplay
        : slot.returnStatusDisplay;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SaLinkColors.creamLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PinjamImage(url: slot.item.imageUrl, size: 54, radius: 12, iconSize: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(slot.item.name, style: anton(16)),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: SaLinkColors.brown.withValues(alpha: 0.75),
                      ),
                    ),
                    if (slot.notes.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text('“${slot.notes.trim()}”', style: anton(11, spacing: 0)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: StatusPill.request(slot.status)),
          if (progress.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              progress,
              style: const TextStyle(
                fontSize: 10,
                fontStyle: FontStyle.italic,
                color: SaLinkColors.orange,
              ),
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}