import 'package:flutter/material.dart';
import 'package:salink_mobile/models/item_listing.dart';
import 'package:salink_mobile/screens/auth/login_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_chat_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_form_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_theme.dart';
import 'package:salink_mobile/services/auth_service.dart';
import 'package:salink_mobile/services/saling_beli_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SalingBeliDetailPage extends StatefulWidget {
  final ItemListing initialItem;

  const SalingBeliDetailPage({super.key, required this.initialItem});

  @override
  State<SalingBeliDetailPage> createState() => _SalingBeliDetailPageState();
}

class _SalingBeliDetailPageState extends State<SalingBeliDetailPage> {
  static const darkBrown = Color(0xFF4D2A00);
  static const primaryRust = Color(0xFFCC6F00);
  static const marigoldYellow = Color(0xFFF2A900);
  static const butterBg = Color(0xFFF9E6A8);
  static const creamInput = Color(0xFFFFF6DC);

  final SalingBeliService _apiService = SalingBeliService();
  final AuthService _authService = AuthService();

  late ItemListing _item;
  bool _isLoading = false;
  bool _isLoggedIn = false;
  bool _userStatusReady = false;
  bool _isFavorite = false;
  int? _currentUserId;
  String? _currentUsername;

  @override
  void initState() {
    super.initState();
    _item = widget.initialItem;
    _checkCurrentUser();
    _refreshDetail();
    _loadFavorite();
  }

  Future<void> _checkCurrentUser() async {
    final token = await _authService.getToken();
    int? userId;
    String? username;
    try {
      if (token != null && token.isNotEmpty) {
        final profile = await _authService.getProfile();
        userId = int.tryParse(
          (profile['id'] ?? profile['user_id'])?.toString() ?? '',
        );
        username = profile['username']?.toString();
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isLoggedIn = token != null && token.isNotEmpty;
      _currentUserId = userId;
      _currentUsername = username;
      _userStatusReady = true;
    });
  }

  Future<bool> _refreshDetail() async {
    try {
      final updated = await _apiService.fetchListingDetail(_item.id);
      if (mounted) {
        setState(() {
          _item = updated;
        });
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  bool get _isOwner =>
      (_currentUserId != null &&
          _item.userId != null &&
          _currentUserId == _item.userId) ||
      (_currentUsername != null &&
          _item.sellerUsername != null &&
          _currentUsername!.toLowerCase() ==
              _item.sellerUsername!.toLowerCase());

  bool _isCurrentUser(int? userId, String username) {
    if (_currentUserId != null && userId != null) {
      return _currentUserId == userId;
    }
    return _currentUsername != null &&
        username.isNotEmpty &&
        _currentUsername!.toLowerCase() == username.toLowerCase();
  }

  bool get _canPurchase =>
      !_isOwner &&
      _item.status == 'AVAILABLE' &&
      (!_isLoggedIn ||
          _item.isFree ||
          (_item.payoutAccountNumber?.trim().isNotEmpty ?? false));

  Future<void> _loadFavorite() async {
    final preferences = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _isFavorite =
            preferences
                .getStringList('saling_beli_saved_item_ids')
                ?.contains(_item.id) ??
            false;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getStringList('saling_beli_saved_item_ids') ?? [];
    if (saved.contains(_item.id)) {
      saved.remove(_item.id);
    } else {
      saved.add(_item.id);
    }
    await preferences.setStringList('saling_beli_saved_item_ids', saved);
    if (!mounted) return;
    setState(() => _isFavorite = saved.contains(_item.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isFavorite
              ? 'Barang disimpan ke favorit.'
              : 'Barang dihapus dari favorit.',
        ),
      ),
    );
  }

  Future<void> _deleteItem() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: creamInput,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkBrown, width: 2),
        ),
        title: const Text(
          'HAPUS BARANG',
          style: TextStyle(fontFamily: 'Anton', color: darkBrown),
        ),
        content: Text(
          'Apakah kamu yakin ingin menghapus barang "${_item.title}" dari katalog?',
          style: const TextStyle(fontSize: 13, color: darkBrown),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'BATAL',
              style: TextStyle(color: darkBrown, fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('HAPUS', style: TextStyle(fontFamily: 'Anton')),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isLoading = true);
    try {
      final success = await _apiService.deleteListing(_item.id);
      if (!mounted) return;
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Barang berhasil dihapus!')),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menghapus barang.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final num priceNum = num.tryParse(_item.price) ?? 0;

    return Scaffold(
      backgroundColor: butterBg,
      appBar: AppBar(
        backgroundColor: darkBrown,
        foregroundColor: marigoldYellow,
        elevation: 0,
        title: const Text(
          'Detail Barang',
          style: TextStyle(
            fontFamily: 'Anton',
            fontSize: 22,
            color: marigoldYellow,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.star : Icons.star_border,
              color: marigoldYellow,
            ),
            tooltip: _isFavorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
            onPressed: _toggleFavorite,
          ),
          if (_isOwner) ...[
            IconButton(
              icon: const Icon(Icons.edit, color: marigoldYellow),
              tooltip: 'Edit Barang',
              onPressed: _isLoading || _item.status != 'AVAILABLE'
                  ? null
                  : () async {
                      final result = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              SalingBeliFormPage(itemToEdit: _item),
                        ),
                      );
                      if (result == true) {
                        _refreshDetail();
                      }
                    },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(0xFFFF8A80)),
              tooltip: 'Hapus Barang',
              onPressed: _isLoading ? null : _deleteItem,
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Gambar Utama
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                height: 280,
                decoration: BoxDecoration(
                  color: creamInput,
                  border: Border.all(color: darkBrown, width: 2),
                ),
                child:
                    _item.displayImage != null && _item.displayImage!.isNotEmpty
                    ? Image.network(
                        _item.displayImage!,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) =>
                            _buildImagePlaceholder(),
                      )
                    : _buildImagePlaceholder(),
              ),
            ),
            const SizedBox(height: 16),

            // Card Info Utama
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: creamInput,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: darkBrown, width: 2),
                boxShadow: const [
                  BoxShadow(color: darkBrown, offset: Offset(4, 4)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title & Price
                  Text(
                    _item.title.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Anton',
                      fontSize: 22,
                      color: darkBrown,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_item.isFree)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: darkBrown,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '🎁 GRATIS (HIBAH)',
                        style: TextStyle(
                          fontFamily: 'Anton',
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                    )
                  else
                    Text(
                      formatRupiah(priceNum),
                      style: const TextStyle(
                        fontFamily: 'Anton',
                        fontSize: 24,
                        color: primaryRust,
                      ),
                    ),
                  const SizedBox(height: 14),
                  const Divider(color: darkBrown, thickness: 1.5),
                  const SizedBox(height: 10),

                  // Detail Metadata
                  _buildMetaRow('KATEGORI', _item.category),
                  _buildMetaRow('KONDISI', _item.condition),
                  _buildMetaRow('LOKASI COD', _item.pickupLocation),
                  _buildMetaRow('STATUS', _item.status),

                  const SizedBox(height: 14),
                  const Text(
                    'DESKRIPSI BARANG',
                    style: TextStyle(
                      fontFamily: 'Anton',
                      fontSize: 14,
                      color: primaryRust,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _item.description.isNotEmpty
                        ? _item.description
                        : 'Tidak ada deskripsi.',
                    style: const TextStyle(
                      fontSize: 14,
                      color: darkBrown,
                      height: 1.5,
                    ),
                  ),
                  if (_userStatusReady &&
                      _isLoggedIn &&
                      !_isOwner &&
                      !_item.isFree &&
                      (_item.payoutAccountNumber?.isNotEmpty ?? false)) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: darkBrown),
                      ),
                      child: Text(
                        'Rekening penjual: ${_item.payoutMethod ?? ''} · '
                        '${_item.payoutAccountNumber} · '
                        'a.n. ${_item.payoutAccountName?.isNotEmpty == true ? _item.payoutAccountName : (_item.sellerUsername ?? 'Penjual')}',
                        style: const TextStyle(color: darkBrown, fontSize: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (_isOwner && _item.status == 'RESERVED') ...[
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: creamInput,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: darkBrown, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'BARANG SEDANG DIPESAN (RESERVED)',
                      style: TextStyle(
                        fontFamily: 'Anton',
                        fontSize: 14,
                        color: primaryRust,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Konfirmasi pesanan atau perbarui tahap COD dengan pembeli.',
                      style: TextStyle(fontSize: 12, color: darkBrown),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2F5A12),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: _item.orders.isNotEmpty
                          ? () => _showOrderTrackerSheet(_item.orders.first)
                          : null,
                      icon: const Icon(Icons.verified_outlined),
                      label: const Text(
                        'KONFIRMASI / KELOLA COD',
                        style: TextStyle(fontFamily: 'Anton', fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // Tombol Aksi Beli, Nego, & Chat
            if (_userStatusReady && !_isOwner && _canPurchase) ...[
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2F5A12),
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: _isLoading ? null : _handleBuyNow,
                        icon: const Icon(Icons.shopping_cart_checkout),
                        label: Text(
                          _item.isFree ? 'KLAIM GRATIS' : 'BELI SEKARANG',
                          style: const TextStyle(
                            fontFamily: 'Anton',
                            fontSize: 14,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!_item.isFree) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: darkBrown, width: 2),
                            backgroundColor: creamInput,
                            foregroundColor: darkBrown,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          onPressed: _isLoading ? null : _showOfferDialog,
                          icon: const Icon(Icons.local_offer_outlined),
                          label: const Text(
                            'TAWAR HARGA',
                            style: TextStyle(
                              fontFamily: 'Anton',
                              fontSize: 14,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
            ],
            if (_userStatusReady &&
                _isLoggedIn &&
                !_isOwner &&
                !_item.isFree &&
                !_canPurchase)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  _item.status != 'AVAILABLE'
                      ? 'Barang ini sedang tidak tersedia untuk dibeli.'
                      : 'Penjual belum menambahkan rekening pembayaran.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF9C2F21),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryRust,
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: !_userStatusReady
                          ? null
                          : () {
                              if (!_isLoggedIn) {
                                _redirectToLogin(
                                  'Silakan login terlebih dahulu untuk menghubungi penjual.',
                                );
                                return;
                              }
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      SalingBeliChatPage(item: _item),
                                ),
                              );
                            },
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: const Text(
                        'HUBUNGI PENJUAL',
                        style: TextStyle(
                          fontFamily: 'Anton',
                          fontSize: 14,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_userStatusReady && _item.offers.isNotEmpty) ...[
              const SizedBox(height: 24),
              _buildOfferSection(),
            ],
            if (_userStatusReady && _item.orders.isNotEmpty) ...[
              const SizedBox(height: 24),
              _buildOrderSection(),
            ],
          ],
        ),
      ),
    );
  }

  void _redirectToLogin(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF9C2F21),
      ),
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    ).then((_) => _checkCurrentUser());
  }

  Future<void> _handleBuyNow() async {
    if (!_isLoggedIn) {
      _redirectToLogin('Silakan login terlebih dahulu untuk membeli barang.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final res = await _apiService.createOrder(_item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? 'Pesanan diproses.'),
          backgroundColor: res['success'] == true
              ? const Color(0xFF2F5A12)
              : const Color(0xFF9C2F21),
        ),
      );
      if (res['success'] == true) {
        final orderId = res['data']?['order_id']?.toString();
        final refreshed = await _refreshDetail();
        if (orderId != null && orderId.isNotEmpty && mounted) {
          final order = _findOrder(orderId);
          if (order != null) {
            _showOrderTrackerSheet(order);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  refreshed
                      ? 'Pesanan dibuat, tetapi belum muncul di detail. Muat ulang halaman untuk membuka tracker.'
                      : 'Pesanan dibuat, tetapi detail gagal dimuat. Coba muat ulang untuk membuka tracker.',
                ),
                backgroundColor: const Color(0xFF9C2F21),
              ),
            );
          }
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Pesanan berhasil dibuat, tetapi ID pesanan tidak diterima. Buka Pesanan & Chat Saya untuk melanjutkan.',
              ),
              backgroundColor: Color(0xFF9C2F21),
            ),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memproses pesanan: $e'),
          backgroundColor: const Color(0xFF9C2F21),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  ItemOrder? _findOrder(String orderId) {
    for (final order in _item.orders) {
      if (order.id == orderId) return order;
    }
    return null;
  }

  void _showOrderTrackerSheet(ItemOrder initialOrder) {
    var order = initialOrder;
    var isUpdating = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isBuyer = _isCurrentUser(order.buyerId, order.buyerUsername);
          final isSeller = _isCurrentUser(order.sellerId, order.sellerUsername);
          String? guidance;
          if (order.stage == 'MENUNGGU_TRANSFER') {
            guidance = isBuyer
                ? 'Transfer dilakukan langsung melalui bank/e-wallet ke rekening penjual. '
                      'Setelah dana benar-benar terkirim, konfirmasi di bawah dan isi nomor referensi.'
                : 'Menunggu pembeli mentransfer dana. Jangan konfirmasi sebelum uang benar-benar masuk.';
          } else if (order.stage == 'BUKTI_DIUNGGAH') {
            guidance = isSeller
                ? 'Periksa mutasi rekening terlebih dahulu. Konfirmasi dana hanya jika pembayaran sudah masuk.'
                : 'Catatan transfer sudah dikirim. Tunggu penjual memeriksa dana masuk.';
          } else if (order.stage == 'DIKONFIRMASI') {
            guidance = 'Dana sudah dikonfirmasi. Sepakati waktu dan titik temu COD, lalu atur jadwal di bawah.';
          } else if (order.stage == 'JANJI_TEMU_COD') {
            guidance = 'Temui lawan transaksi sesuai jadwal. Setelah barang diserahterima, kedua pihak konfirmasi selesai.';
          }
          final actions = <(String, String, String)>[];

          if (order.stage == 'MENUNGGU_TRANSFER') {
            if (_item.isFree) {
              actions.add(('JANJI_TEMU_COD', 'Atur Waktu Janji Temu', 'time'));
            } else if (isBuyer) {
              actions.add((
                'BUKTI_DIUNGGAH',
                'Konfirmasi Sudah Transfer',
                'note',
              ));
            }
            actions.add(('BATAL', 'Batalkan Pesanan', 'cancel'));
          } else if (order.stage == 'BUKTI_DIUNGGAH' && isSeller) {
            actions.add((
              'DIKONFIRMASI',
              'Konfirmasi Dana Masuk',
              'confirm_funds',
            ));
          } else if (order.stage == 'DIKONFIRMASI') {
            actions.add(('JANJI_TEMU_COD', 'Atur Jadwal COD', 'time'));
          } else if (order.stage == 'JANJI_TEMU_COD') {
            if (isBuyer && !order.buyerConfirmed) {
              actions.add(('SELESAI', 'Konfirmasi Barang Diterima', ''));
            }
            if (isSeller && !order.sellerConfirmed) {
              actions.add(('SELESAI', 'Konfirmasi Serah Terima', ''));
            }
          }

          return SafeArea(
            child: Container(
              decoration: const BoxDecoration(
                color: creamInput,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: darkBrown, width: 3)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'TRACKER TRANSAKSI COD 2-ARAH',
                      style: TextStyle(
                        fontFamily: 'Anton',
                        fontSize: 18,
                        color: darkBrown,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Order ID: ${order.id}\nStatus: ${order.stageDisplay}\n'
                      'Pembeli: @${order.buyerUsername} · Penjual: @${order.sellerUsername}\n'
                      'Harga sepakat: ${formatRupiah(num.tryParse(order.agreedPrice) ?? 0)}',
                      style: const TextStyle(fontSize: 12, color: darkBrown),
                    ),
                    if (guidance != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0C2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: darkBrown),
                        ),
                        child: Text(
                          guidance,
                          style: const TextStyle(
                            color: darkBrown,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                    if (order.stage == 'MENUNGGU_TRANSFER' &&
                        isBuyer &&
                        !_item.isFree) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Rekening tujuan: ${_item.payoutMethod ?? 'Metode belum dicantumkan'}\n'
                        'Nomor rekening: ${_item.payoutAccountNumber ?? 'Belum dicantumkan'}'
                        '${(_item.payoutAccountName ?? '').trim().isEmpty ? '' : '\nAtas nama: ${_item.payoutAccountName}'}',
                        style: const TextStyle(
                          color: darkBrown,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (order.paymentProofNote.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Bukti transfer: ${order.paymentProofNote}',
                        style: const TextStyle(color: darkBrown),
                      ),
                    ],
                    if (order.codMeetingTime.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Jadwal COD: ${order.codMeetingTime}',
                        style: const TextStyle(color: darkBrown),
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (actions.isEmpty)
                      Text(
                        !isBuyer && !isSeller
                            ? 'Akun yang sedang login tidak dikenali sebagai pembeli atau penjual pesanan ini. Muat ulang profil atau login ulang.'
                            : order.stage == 'JANJI_TEMU_COD' &&
                                  (order.buyerConfirmed ||
                                      order.sellerConfirmed)
                            ? 'Konfirmasi kamu tersimpan. Menunggu pihak lain.'
                            : 'Belum ada tindakan yang perlu dilakukan.',
                        style: const TextStyle(color: darkBrown, fontSize: 12),
                      ),
                    for (final action in actions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: action.$1 == 'BATAL'
                                ? const Color(0xFF9C2F21)
                                : primaryRust,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          onPressed: isUpdating
                              ? null
                              : () async {
                                  String? value;
                                  if (action.$3 == 'note') {
                                    value = await _promptOrderValue(
                                      ctx,
                                      'Nomor referensi transfer / catatan',
                                    );
                                  } else if (action.$3 == 'time') {
                                    value = await _promptOrderValue(
                                      ctx,
                                      'Waktu pertemuan COD',
                                    );
                                  } else if (action.$3 == 'cancel') {
                                    final confirmed = await showDialog<bool>(
                                      context: ctx,
                                      builder: (dialogContext) => AlertDialog(
                                        title: const Text('Batalkan pesanan?'),
                                        content: const Text(
                                          'Pesanan akan dibatalkan dan barang dilepas kembali.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(
                                              dialogContext,
                                              false,
                                            ),
                                            child: const Text('KEMBALI'),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pop(
                                              dialogContext,
                                              true,
                                            ),
                                            child: const Text('BATALKAN'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed != true) return;
                                  } else if (action.$3 == 'confirm_funds') {
                                    final confirmed = await showDialog<bool>(
                                      context: ctx,
                                      builder: (dialogContext) => AlertDialog(
                                        title: const Text(
                                          'Konfirmasi dana masuk?',
                                        ),
                                        content: const Text(
                                          'Pastikan dana benar-benar sudah masuk ke rekening. Jangan konfirmasi hanya berdasarkan bukti atau catatan transfer.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(
                                              dialogContext,
                                              false,
                                            ),
                                            child: const Text('PERIKSA LAGI'),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pop(
                                              dialogContext,
                                              true,
                                            ),
                                            child: const Text(
                                              'DANA SUDAH MASUK',
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed != true) return;
                                  }
                                  if ((action.$3 == 'note' ||
                                          action.$3 == 'time') &&
                                      (value == null || value.trim().isEmpty)) {
                                    return;
                                  }

                                  setModalState(() => isUpdating = true);
                                  try {
                                    final res = await _apiService
                                        .updateOrderStage(
                                          order.id,
                                          action.$1,
                                          note: action.$3 == 'note'
                                              ? value!
                                              : '',
                                          codMeetingTime: action.$3 == 'time'
                                              ? value!
                                              : '',
                                        );
                                    if (!mounted || !ctx.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          res['message'] ??
                                              'Status diperbarui.',
                                        ),
                                        backgroundColor: res['success'] == true
                                            ? const Color(0xFF2F5A12)
                                            : const Color(0xFF9C2F21),
                                      ),
                                    );
                                    if (res['success'] == true) {
                                      await _refreshDetail();
                                      final updatedOrder = _findOrder(order.id);
                                      if (updatedOrder != null && ctx.mounted) {
                                        setModalState(
                                          () => order = updatedOrder,
                                        );
                                      }
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Gagal memperbarui status: $e',
                                              ),
                                            ),
                                          );
                                    }
                                  } finally {
                                    if (ctx.mounted) {
                                      setModalState(() => isUpdating = false);
                                    }
                                  }
                                },
                          child: Text(
                            action.$2,
                            style: const TextStyle(
                              fontFamily: 'Anton',
                              fontSize: 12,
                            ),
                          ),
                        ),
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

  Future<String?> _promptOrderValue(BuildContext context, String label) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: TextField(
          controller: controller,
          maxLength: label.contains('COD') ? 150 : 255,
          decoration: InputDecoration(hintText: label),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('BATAL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('SIMPAN'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Widget _buildOfferSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: creamInput,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: darkBrown, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PENAWARAN HARGA',
            style: TextStyle(
              fontFamily: 'Anton',
              fontSize: 16,
              color: darkBrown,
            ),
          ),
          const SizedBox(height: 8),
          for (final offer in _item.offers) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                '@${offer.buyerUsername} · ${formatRupiah(num.tryParse(offer.offeredPrice) ?? 0)}',
              ),
              subtitle: Text(
                '${offer.status}${offer.note.isEmpty ? '' : ' · ${offer.note}'}',
              ),
              trailing: _isOwner && offer.status == 'PENDING'
                  ? Wrap(
                      children: [
                        IconButton(
                          tooltip: 'Terima',
                          onPressed: _isLoading
                              ? null
                              : () => _respondToOffer(offer, 'accept'),
                          icon: const Icon(
                            Icons.check_circle,
                            color: Color(0xFF2F5A12),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tolak',
                          onPressed: _isLoading
                              ? null
                              : () => _respondToOffer(offer, 'reject'),
                          icon: const Icon(
                            Icons.cancel,
                            color: Color(0xFF9C2F21),
                          ),
                        ),
                      ],
                    )
                  : null,
            ),
            const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  Widget _buildOrderSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: creamInput,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: darkBrown, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'STATUS & TRACKER TRANSAKSI',
            style: TextStyle(
              fontFamily: 'Anton',
              fontSize: 16,
              color: darkBrown,
            ),
          ),
          const SizedBox(height: 8),
          for (final order in _item.orders)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(order.stageDisplay),
              subtitle: Text(
                'Order ${order.id.substring(0, order.id.length < 8 ? order.id.length : 8)} · '
                '${formatRupiah(num.tryParse(order.agreedPrice) ?? 0)}',
              ),
              trailing: TextButton(
                onPressed: () => _showOrderTrackerSheet(order),
                child: const Text('LANJUTKAN'),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _respondToOffer(ItemOffer offer, String action) async {
    setState(() => _isLoading = true);
    try {
      final res = await _apiService.respondToOffer(offer.id, action);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? 'Penawaran diperbarui.'),
          backgroundColor: res['success'] == true
              ? const Color(0xFF2F5A12)
              : const Color(0xFF9C2F21),
        ),
      );
      if (res['success'] == true) {
        final orderId = res['data']?['order_id']?.toString();
        await _refreshDetail();
        if (orderId != null && mounted) {
          final order = _findOrder(orderId);
          if (order != null) _showOrderTrackerSheet(order);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal merespons penawaran: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showOfferDialog() async {
    if (!_isLoggedIn) {
      _redirectToLogin('Silakan login terlebih dahulu untuk menawar harga.');
      return;
    }

    final priceController = TextEditingController();
    final msgController = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: creamInput,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: darkBrown, width: 2),
        ),
        title: const Text(
          'TAWAR HARGA (NEGO)',
          style: TextStyle(fontFamily: 'Anton', color: darkBrown),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Harga Penawaran (Rp)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: msgController,
              decoration: const InputDecoration(
                labelText: 'Pesan untuk Penjual (Opsional)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('BATAL', style: TextStyle(color: darkBrown)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryRust,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'KIRIM TAWARAN',
              style: TextStyle(fontFamily: 'Anton'),
            ),
          ),
        ],
      ),
    );

    if (submitted != true || !mounted) {
      priceController.dispose();
      msgController.dispose();
      return;
    }
    final offerPrice = int.tryParse(priceController.text.trim());
    final itemPrice = int.tryParse(_item.price);
    if (offerPrice == null ||
        offerPrice < 1000 ||
        offerPrice <= 0 ||
        itemPrice == null ||
        offerPrice >= itemPrice) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Masukkan tawaran minimal Rp1.000 dan di bawah harga barang.',
          ),
          backgroundColor: Color(0xFF9C2F21),
        ),
      );
      priceController.dispose();
      msgController.dispose();
      return;
    }

    setState(() => _isLoading = true);
    try {
      final res = await _apiService.makeOffer(
        _item.id,
        offerPrice,
        message: msgController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? 'Penawaran dikirim.'),
          backgroundColor: res['success'] == true
              ? const Color(0xFF2F5A12)
              : const Color(0xFF9C2F21),
        ),
      );
      if (res['success'] == true) await _refreshDetail();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengirim tawaran: $e'),
            backgroundColor: const Color(0xFF9C2F21),
          ),
        );
      }
    } finally {
      priceController.dispose();
      msgController.dispose();
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildMetaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Anton',
                fontSize: 12,
                color: Color(0xFF8C5A1F),
                letterSpacing: 0.3,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(fontWeight: FontWeight.bold, color: darkBrown),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: darkBrown,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_bag_outlined, color: primaryRust, size: 48),
          SizedBox(height: 8),
          Text(
            'FOTO TIDAK TERSEDIA',
            style: TextStyle(
              fontFamily: 'Anton',
              fontSize: 12,
              color: darkBrown,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
