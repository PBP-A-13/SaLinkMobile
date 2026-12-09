import 'package:flutter/material.dart';
import 'package:salink_mobile/models/borrow_item.dart';
import 'package:salink_mobile/screens/auth/login_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/pinjam_utils.dart';
import 'package:salink_mobile/screens/saling_pinjam/saling_pinjam_detail_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/saling_pinjam_form_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/saling_pinjam_my_borrows_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/widgets/pinjam_calendar_widget.dart';
import 'package:salink_mobile/screens/saling_pinjam/widgets/pinjam_item_card.dart';
import 'package:salink_mobile/screens/saling_pinjam/widgets/pinjam_request_sheet.dart';
import 'package:salink_mobile/services/saling_pinjam_service.dart';
import 'package:salink_mobile/theme/salink_colors.dart';
import 'package:salink_mobile/widgets/left_drawer.dart';

/// Halaman utama Pinjam, disamakan dengan item_list.html di web:
/// kalender jadwal, slot "Pinjaman Saya", "Barang bebas dipinjam", dan grid "Barang".
class SalingPinjamPage extends StatefulWidget {
  const SalingPinjamPage({super.key});

  @override
  State<SalingPinjamPage> createState() => _SalingPinjamPageState();
}

class _SalingPinjamPageState extends State<SalingPinjamPage> {
  final SalingPinjamService _service = SalingPinjamService();
  final TextEditingController _searchController = TextEditingController();

  late DateTime _today;
  late DateTime _selectedDate;
  late DateTime _month;

  String _selectedCategory = '';
  String _searchQuery = '';

  List<BorrowItem> _items = [];
  List<ActiveBorrowSlot> _asBorrower = [];
  bool _loggedIn = false;
  bool _loading = true;
  bool _loadFailed = false;

  static const List<Map<String, String>> _categories = [
    {'value': '', 'label': 'Semua Kategori'},
    {'value': 'ACADEMIC', 'label': 'Akademik & Formal'},
    {'value': 'TRAVEL', 'label': 'Travel & Koper'},
    {'value': 'ELECTRONICS', 'label': 'Elektronik & Aksesori'},
    {'value': 'TOOLS', 'label': 'Peralatan & Hobi'},
    {'value': 'OTHER', 'label': 'Lain-lain'},
  ];

  @override
  void initState() {
    super.initState();
    _today = dateOnly(DateTime.now());
    _selectedDate = _today;
    _month = DateTime(_today.year, _today.month, 1);
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);

    List<BorrowItem> items = [];
    bool failed = false;
    try {
      items = await _service.fetchItems(
        query: _searchQuery,
        category: _selectedCategory,
        selectedDate: _selectedDate,
      );
    } catch (_) {
      failed = true;
    }

    bool loggedIn = await _service.isLoggedIn();
    List<ActiveBorrowSlot> asBorrower = [];
    if (loggedIn) {
      try {
        final my = await _service.fetchMyBorrows();
        asBorrower = (my['as_borrower'] as List<ActiveBorrowSlot>?) ?? [];
      } on PinjamAuthException {
        loggedIn = false; // token kadaluarsa / ditolak server
      } catch (e) {
        // Error lain (server error, API belum deploy, dll) bukan berarti logout
        if (mounted) {
          showPinjamSnack(context, 'Pinjaman saya gagal dimuat: ${e.toString().replaceFirst('Exception: ', '')}', error: true);
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _items = items;
      _asBorrower = asBorrower;
      _loggedIn = loggedIn;
      _loadFailed = failed;
      _loading = false;
    });
  }

  // ---------- Turunan data (sama dengan logika item_list di web) ----------

  List<ActiveBorrowSlot> get _myActive {
    final list = _asBorrower.where((s) => kActiveStatuses.contains(s.status)).toList();
    list.sort((a, b) => a.startDate.compareTo(b.startDate));
    return list;
  }

  bool get _slotsFull => _myActive.length >= kMaxActiveBorrows;

  /// Barang yang bisa diajukan: bukan milik sendiri dan tidak sedang dipinjam / dinonaktifkan.
  List<BorrowItem> get _availableItems => _items
      .where((i) => i.availableOnSelectedDate == true)
      .toList();

  bool _alreadyRequested(BorrowItem item) => _myActive.any((s) => s.item.id == item.id);

  // ---------- Aksi ----------

  Future<void> _goLogin() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginPage()));
    if (mounted) _loadData();
  }

  Future<void> _openMyBorrows() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const SalingPinjamMyBorrowsPage()),
    );
    if (changed == true && mounted) _loadData(silent: true);
  }

  Future<void> _openDetail(BorrowItem item) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => SalingPinjamDetailPage(itemId: item.id)),
    );
    if (changed == true && mounted) _loadData(silent: true);
  }

  Future<void> _openForm() async {
    if (!_loggedIn) {
      showPinjamSnack(context, 'Login dulu untuk meminjamkan barang.', error: true);
      await _goLogin();
      return;
    }
    final res = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const SalingPinjamFormPage()),
    );
    if (res == true && mounted) _loadData(silent: true);
  }

  Future<void> _request(BorrowItem item) async {
    final ok = await showPinjamRequestSheet(context, item: item, startDate: _selectedDate);
    if (ok && mounted) _loadData(silent: true);
  }

  void _prevMonth() {
    final prev = DateTime(_month.year, _month.month - 1, 1);
    setState(() {
      _month = prev;
      _selectedDate = prev.isBefore(_today) ? _today : prev;
    });
    _loadData();
  }

  void _nextMonth() {
    final next = DateTime(_month.year, _month.month + 1, 1);
    setState(() {
      _month = next;
      _selectedDate = next;
    });
    _loadData();
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaLinkColors.cream,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.yellow,
        icon: const Icon(Icons.add),
        label: Text('PINJAMKAN BARANG', style: anton(13, color: SaLinkColors.yellow, spacing: 0.5)),
        onPressed: _openForm,
      ),
      appBar: AppBar(
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.yellow,
        elevation: 0,
        title: Text('SaLink - Pinjam', style: anton(22, color: SaLinkColors.yellow, spacing: 1.2)),
        actions: [
          IconButton(
            icon: const Icon(Icons.inventory_2_outlined),
            tooltip: 'Pinjaman Saya',
            onPressed: _openMyBorrows,
          ),
        ],
      ),
      drawer: const LeftDrawer(),
      body: RefreshIndicator(
        color: SaLinkColors.orange,
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSearch(),
              const SizedBox(height: 10),
              _buildCategoryChips(),
              const SizedBox(height: 18),

              // Tanggal hari ini + kalender
              Text(formatLabel(_today), style: anton(26, spacing: 0.3)),
              const SizedBox(height: 10),
              PinjamCalendarWidget(
                month: _month,
                selectedDate: _selectedDate,
                bookings: _myActive,
                onDateSelected: (d) {
                  setState(() => _selectedDate = d);
                  _loadData();
                },
                onPrevMonth: _month.isAfter(DateTime(_today.year, _today.month, 1)) ? _prevMonth : null,
                onNextMonth: _nextMonth,
              ),

              // Pinjaman Saya
              const SizedBox(height: 22),
              Text('Pinjaman Saya', style: anton(22)),
              const SizedBox(height: 10),
              _buildMySlots(),

              // Barang bebas dipinjam
              const SizedBox(height: 22),
              Text('Barang bebas dipinjam · ${formatLabel(_selectedDate)}', style: anton(18)),
              const SizedBox(height: 10),
              _buildAvailableList(),

              // Grid semua barang
              const SizedBox(height: 22),
              Text('Barang', style: anton(22)),
              const SizedBox(height: 10),
              _buildItemGrid(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return TextField(
      controller: _searchController,
      style: const TextStyle(fontSize: 13, color: SaLinkColors.brown),
      decoration: InputDecoration(
        hintText: 'Cari jas lab, kalkulator, carrier...',
        hintStyle: TextStyle(fontSize: 12, color: SaLinkColors.brown.withValues(alpha: 0.5)),
        prefixIcon: const Icon(Icons.search, size: 20, color: SaLinkColors.orange),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                  _loadData();
                },
              )
            : null,
        filled: true,
        fillColor: SaLinkColors.creamLight,
        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide.none,
        ),
      ),
      onSubmitted: (val) {
        setState(() => _searchQuery = val.trim());
        _loadData();
      },
    );
  }

  Widget _buildCategoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.map((cat) {
          final isSelected = _selectedCategory == cat['value'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedCategory = cat['value']!);
                _loadData();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected ? SaLinkColors.brown : SaLinkColors.creamLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  cat['label']!,
                  style: anton(11, color: isSelected ? SaLinkColors.yellow : SaLinkColors.brown),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Panel oranye "Pinjaman Saya" dengan 2 slot, seperti di web.
  Widget _buildMySlots() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SaLinkColors.orange,
        borderRadius: BorderRadius.circular(22),
      ),
      child: !_loggedIn
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Login untuk melihat pinjaman kamu.', style: anton(13, color: Colors.white)),
                const SizedBox(height: 14),
                PinjamButton(label: 'Login', dense: true, onPressed: _goLogin),
              ],
            )
          : _buildSlotList(),
    );
  }

  Widget _buildSlotList() {
    final active = _myActive;
    final shown = active.take(kMaxActiveBorrows).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${active.length} dari $kMaxActiveBorrows slot terpakai',
          style: anton(11, color: Colors.white.withValues(alpha: 0.9)),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < kMaxActiveBorrows; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: i < shown.length ? _slotCard(shown[i]) : _emptySlot(i + 1),
          ),
        const SizedBox(height: 2),
        Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: _openMyBorrows,
            child: Text('Lihat semua pinjaman →', style: anton(11, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _emptySlot(int n) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          'Slot $n kosong',
          textAlign: TextAlign.center,
          style: anton(11, color: Colors.white.withValues(alpha: 0.85)),
        ),
      );

  Widget _slotCard(ActiveBorrowSlot slot) {
    return GestureDetector(
      onTap: _openMyBorrows,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: SaLinkColors.creamLight,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            PinjamImage(url: slot.item.imageUrl, size: 48, radius: 12, iconSize: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(slot.item.name, style: anton(14), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                    '${formatDMY(slot.startDate)} - ${formatDMY(slot.endDate)}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: SaLinkColors.brown.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: 4),
                  StatusPill.request(slot.status),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailableList() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(28),
        child: Center(child: CircularProgressIndicator(color: SaLinkColors.orange)),
      );
    }
    if (_loadFailed) {
      return _emptyBox('Barang tidak bisa dimuat. Tarik layar ke bawah untuk coba lagi.');
    }
    final available = _availableItems;
    if (available.isEmpty) {
      return _emptyBox('Tidak ada barang yang bebas dipinjam di tanggal ini.');
    }
    return Column(children: available.map(_availableRow).toList());
  }

  Widget _emptyBox(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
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

  Widget _availableRow(BorrowItem item) {
    final requested = _alreadyRequested(item);

    String buttonLabel;
    VoidCallback? onPressed;
    if (!_loggedIn) {
      buttonLabel = 'Login untuk Meminjam';
      onPressed = _goLogin;
    } else if (requested) {
      buttonLabel = 'Sudah diajukan';
      onPressed = null;
    } else if (_slotsFull) {
      buttonLabel = 'Slot penuh';
      onPressed = null;
    } else {
      buttonLabel = 'Pinjam';
      onPressed = () => _request(item);
    }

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
          GestureDetector(
            onTap: () => _openDetail(item),
            behavior: HitTestBehavior.opaque,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PinjamImage(url: item.imageUrl, size: 74, radius: 14, iconSize: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name.toUpperCase(), style: anton(17)),
                      const SizedBox(height: 2),
                      Text(
                        item.pickupLocation,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: SaLinkColors.orange,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: SaLinkColors.brown,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Maks ${item.maxDurationDays} hari · '
                        '${depositLabel(item.depositFee) == 'Tanpa jaminan' ? 'tanpa jaminan' : 'jaminan ${depositLabel(item.depositFee)}'}'
                        ' · milik ${item.ownerUsername}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: SaLinkColors.brown.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: PinjamButton(label: buttonLabel, dense: true, onPressed: onPressed),
          ),
        ],
      ),
    );
  }

  Widget _buildItemGrid() {
    if (_loading) return const SizedBox.shrink();
    if (_items.isEmpty) {
      return _emptyBox('Belum ada barang pinjaman.');
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.82,
        crossAxisSpacing: 10,
        mainAxisSpacing: 12,
      ),
      itemCount: _items.length,
      itemBuilder: (_, i) {
        final item = _items[i];
        return PinjamItemCard(item: item, onTap: () => _openDetail(item));
      },
    );
  }
}