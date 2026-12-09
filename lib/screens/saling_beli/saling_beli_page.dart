import 'package:flutter/material.dart';
import 'package:salink_mobile/models/item_listing.dart';
import 'package:salink_mobile/screens/auth/login_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_activity_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_chat_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_detail_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_form_page.dart';
import 'package:salink_mobile/screens/saling_beli/widgets/saling_beli_card.dart';
import 'package:salink_mobile/screens/saling_beli/widgets/filter_pill.dart';
import 'package:salink_mobile/screens/saling_beli/widgets/mini_item_card.dart';
import 'package:salink_mobile/services/auth_service.dart';
import 'package:salink_mobile/services/saling_beli_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:salink_mobile/widgets/left_drawer.dart';

class SalingBeliPage extends StatefulWidget {
  const SalingBeliPage({super.key});

  @override
  State<SalingBeliPage> createState() => _SalingBeliPageState();
}

class _SalingBeliPageState extends State<SalingBeliPage> {
  // Palet Warna SaLink (sesuai Figma & CSS Web SaLink)
  static const darkBrown = Color(0xFF4D2A00);
  static const primaryRust = Color(0xFFCC6F00);
  static const marigoldYellow = Color(0xFFF2A900);
  static const butterBg = Color(0xFFF9E6A8);
  static const creamInput = Color(0xFFFFF6DC);

  final TextEditingController _searchController = TextEditingController();
  final SalingBeliService _apiService = SalingBeliService();
  final AuthService _authService = AuthService();

  late Future<List<ItemListing>> _futureListings;
  Set<String> _savedItemIds = {};
  List<String> _recentItemIds = [];

  // State Filter & Urutan
  String _selectedSort = 'newest';
  String _selectedCategory = '';
  String _selectedCondition = '';
  String _searchQuery = '';
  int _displayLimit = 10;

  // Data kategori & kondisi sesuai models.py Django
  final List<Map<String, String>> _sortOptions = [
    {'value': 'newest', 'label': 'Terbaru'},
    {'value': 'oldest', 'label': 'Paling Lama'},
    {'value': 'name_asc', 'label': 'Nama A - Z'},
    {'value': 'name_desc', 'label': 'Nama Z - A'},
  ];

  final List<Map<String, String>> _categories = [
    {'value': '', 'label': 'Semua'},
    {'value': 'FURNITURE', 'label': 'Furnitur & Kos'},
    {'value': 'ELECTRONICS', 'label': 'Elektronik & Gadget'},
    {'value': 'BOOKS', 'label': 'Buku & Tulis'},
    {'value': 'CLOTHING', 'label': 'Pakaian'},
    {'value': 'KITCHEN', 'label': 'Dapur'},
    {'value': 'OTHER', 'label': 'Lain-lain'},
  ];

  final List<Map<String, String>> _conditions = [
    {'value': '', 'label': 'Semua'},
    {'value': 'BRAND_NEW', 'label': 'Baru'},
    {'value': 'LIKE_NEW', 'label': 'Seperti Baru'},
    {'value': 'GOOD', 'label': 'Layak Pakai'},
    {'value': 'FAIR', 'label': 'Ada Minus'},
  ];

  @override
  void initState() {
    super.initState();
    _loadListings();
    _loadLocalLists();
  }

  void _loadListings() {
    setState(() {
      _futureListings = _apiService.fetchListings();
    });
  }

  Future<void> _loadLocalLists() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _savedItemIds =
          preferences.getStringList('saling_beli_saved_item_ids')?.toSet() ??
          {};
      _recentItemIds =
          preferences.getStringList('saling_beli_recent_item_ids') ?? [];
    });
  }

  Future<void> _recordRecentlyViewed(ItemListing item) async {
    final preferences = await SharedPreferences.getInstance();
    final recent =
        preferences.getStringList('saling_beli_recent_item_ids') ?? [];
    recent.remove(item.id);
    recent.insert(0, item.id);
    await preferences.setStringList(
      'saling_beli_recent_item_ids',
      recent.take(5).toList(),
    );
    if (!mounted) return;
    setState(() => _recentItemIds = recent.take(5).toList());
  }

  Future<void> _openDetail(ItemListing item) async {
    await _recordRecentlyViewed(item);
    if (!mounted) return;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SalingBeliDetailPage(initialItem: item),
      ),
    );
    if (!mounted) return;
    _loadListings();
    _loadLocalLists();
  }

  Future<void> _openActivity() async {
    var token = await _authService.getToken();
    if (!mounted) return;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Login untuk membuka riwayat pesanan dan chat.'),
        ),
      );
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      if (!mounted) return;
      token = await _authService.getToken();
      if (!mounted || token == null || token.isEmpty) return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SalingBeliActivityPage()),
    );
    if (mounted) _loadListings();
  }

  Future<void> _openSellForm() async {
    final token = await _authService.getToken();
    if (!mounted) return;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan login untuk menjual atau menghibahkan barang.',
          ),
        ),
      );
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      if (!mounted) return;
      final loggedInToken = await _authService.getToken();
      if (!mounted || loggedInToken == null || loggedInToken.isEmpty) return;
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const SalingBeliFormPage()),
    );
    if (!mounted) return;
    if (result == true) _loadListings();
  }

  Future<void> _openChat(ItemListing item) async {
    final token = await _authService.getToken();
    if (!mounted) return;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan login untuk menghubungi penjual.'),
        ),
      );
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      if (!mounted) return;
      final loggedInToken = await _authService.getToken();
      if (!mounted || loggedInToken == null || loggedInToken.isEmpty) return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SalingBeliChatPage(item: item)),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ItemListing> _applyFilterAndSort(List<ItemListing> rawItems) {
    return rawItems.where((item) {
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchTitle = item.title.toLowerCase().contains(query);
        final matchDesc = item.description.toLowerCase().contains(query);
        final matchLoc = item.pickupLocation.toLowerCase().contains(query);
        if (!matchTitle && !matchDesc && !matchLoc) return false;
      }
      if (_selectedCategory.isNotEmpty && item.category != _selectedCategory) {
        return false;
      }
      if (_selectedCondition.isNotEmpty &&
          item.condition != _selectedCondition) {
        return false;
      }
      return true;
    }).toList()..sort((a, b) {
      if (_selectedSort == 'newest') {
        return b.createdAt.compareTo(a.createdAt);
      } else if (_selectedSort == 'oldest') {
        return a.createdAt.compareTo(b.createdAt);
      } else if (_selectedSort == 'name_asc') {
        return a.title.compareTo(b.title);
      } else if (_selectedSort == 'name_desc') {
        return b.title.compareTo(a.title);
      }
      return 0;
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedSort = 'newest';
      _selectedCategory = '';
      _selectedCondition = '';
      _searchQuery = '';
      _searchController.clear();
    });
  }

  bool get _hasActiveFilter =>
      _searchQuery.isNotEmpty ||
      _selectedCategory.isNotEmpty ||
      _selectedCondition.isNotEmpty ||
      _selectedSort != 'newest';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: butterBg,
      appBar: AppBar(
        backgroundColor: darkBrown,
        foregroundColor: marigoldYellow,
        elevation: 0,
        title: const Text(
          'SaLink - Beli',
          style: TextStyle(
            fontFamily: 'Anton',
            fontSize: 24,
            color: marigoldYellow,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long, color: marigoldYellow),
            onPressed: _openActivity,
            tooltip: 'Riwayat pesanan & chat',
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: marigoldYellow),
            onPressed: _loadListings,
            tooltip: 'Segarkan Katalog',
          ),
        ],
      ),
      drawer: const LeftDrawer(),
      body: FutureBuilder<List<ItemListing>>(
        future: _futureListings,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: darkBrown),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Katalog gagal dimuat. Periksa koneksi lalu coba lagi.',
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _loadListings,
                      child: const Text('COBA LAGI'),
                    ),
                  ],
                ),
              ),
            );
          }

          final allItems = snapshot.data ?? const <ItemListing>[];
          final availableItems = allItems
              .where((item) => item.status == 'AVAILABLE')
              .toList();
          final items = _applyFilterAndSort(availableItems);
          final savedItems = allItems
              .where((item) => _savedItemIds.contains(item.id))
              .toList();
          final itemsById = {for (final item in allItems) item.id: item};
          final recentlyViewed = _recentItemIds
              .map((id) => itemsById[id])
              .whereType<ItemListing>()
              .toList();

          return RefreshIndicator(
            color: primaryRust,
            onRefresh: () async => _loadListings(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Search & CTA Jual Bar ──────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: creamInput,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: darkBrown, width: 1.5),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search,
                                color: darkBrown,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  decoration: const InputDecoration(
                                    hintText: 'Cari Barang Prelove UI...',
                                    hintStyle: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF8C5A1F),
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: darkBrown,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  onChanged: (val) {
                                    setState(() => _searchQuery = val.trim());
                                  },
                                ),
                              ),
                              if (_searchQuery.isNotEmpty)
                                GestureDetector(
                                  onTap: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                  child: const Icon(
                                    Icons.clear,
                                    size: 18,
                                    color: darkBrown,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryRust,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: _openSellForm,
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text(
                          'JUAL',
                          style: TextStyle(
                            fontFamily: 'Anton',
                            fontSize: 12,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: creamInput,
                      foregroundColor: darkBrown,
                      side: const BorderSide(color: darkBrown, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _openActivity,
                    icon: const Icon(Icons.receipt_long),
                    label: const Text(
                      'PESANAN & CHAT SAYA',
                      style: TextStyle(fontFamily: 'Anton', letterSpacing: 0.4),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Filter Bar (Pills & Sorting) ────────────────────────
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: creamInput,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: darkBrown.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFilterRow(
                          label: 'URUTKAN',
                          children: _sortOptions.map((opt) {
                            return FilterPill(
                              label: opt['label']!,
                              isActive: _selectedSort == opt['value'],
                              onTap: () =>
                                  setState(() => _selectedSort = opt['value']!),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),

                        _buildFilterRow(
                          label: 'KATEGORI',
                          children: _categories.map((cat) {
                            return FilterPill(
                              label: cat['label']!,
                              isActive: _selectedCategory == cat['value'],
                              onTap: () => setState(
                                () => _selectedCategory = cat['value']!,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),

                        _buildFilterRow(
                          label: 'KONDISI',
                          children: [
                            ..._conditions.map((cond) {
                              return FilterPill(
                                label: cond['label']!,
                                isActive: _selectedCondition == cond['value'],
                                onTap: () => setState(
                                  () => _selectedCondition = cond['value']!,
                                ),
                              );
                            }),
                            if (_hasActiveFilter)
                              InkWell(
                                onTap: _resetFilters,
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD32F2F),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'RESET FILTER',
                                    style: TextStyle(
                                      fontFamily: 'Anton',
                                      fontSize: 11,
                                      color: Colors.white,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Header Hasil & Jumlah Barang ────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'KATALOG BARANG (${items.length})',
                        style: const TextStyle(
                          fontFamily: 'Anton',
                          fontSize: 16,
                          color: darkBrown,
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (_hasActiveFilter)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            foregroundColor: primaryRust,
                          ),
                          onPressed: _resetFilters,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text(
                            'Reset',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // ── Grid Katalog Barang ─────────────────────────────────
                  if (items.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: creamInput,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: darkBrown.withValues(alpha: 0.2),
                        ),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.search_off, size: 48, color: darkBrown),
                          SizedBox(height: 8),
                          Text(
                            'TIDAK ADA BARANG DITEMUKAN',
                            style: TextStyle(
                              fontFamily: 'Anton',
                              fontSize: 16,
                              color: darkBrown,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Coba ubah kata kunci atau reset filter pencarian kamu.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: primaryRust),
                          ),
                        ],
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.58,
                          ),
                      itemCount: items.length > _displayLimit
                          ? _displayLimit
                          : items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return SalingBeliCard(
                          item: item,
                          onTap: () async {
                            await _openDetail(item);
                          },
                          onChatTap: () => _openChat(item),
                        );
                      },
                    ),

                  if (items.length > _displayLimit) ...[
                    const SizedBox(height: 14),
                    Center(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: darkBrown, width: 2),
                          backgroundColor: creamInput,
                          foregroundColor: darkBrown,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            _displayLimit += 10;
                          });
                        },
                        icon: const Icon(Icons.expand_more),
                        label: Text(
                          'MUAT LEBIH BANYAK (${items.length - _displayLimit} lagi)',
                          style: const TextStyle(
                            fontFamily: 'Anton',
                            fontSize: 13,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ],

                  // ── Section Barang Tersimpan (Saved Items) ──────────────
                  if (savedItems.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const Divider(color: darkBrown, thickness: 2),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text(
                          '★ BARANG TERSIMPAN',
                          style: TextStyle(
                            fontFamily: 'Anton',
                            fontSize: 15,
                            color: darkBrown,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: darkBrown,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Gratis & Favorit',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 68,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: savedItems.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(width: 10),
                        itemBuilder: (context, idx) {
                          return MiniItemCard(
                            item: savedItems[idx],
                            onTap: () => _openDetail(savedItems[idx]),
                          );
                        },
                      ),
                    ),
                  ],

                  // ── Section Terakhir Dilihat ────────────────────────────
                  if (recentlyViewed.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Divider(color: darkBrown, thickness: 2),
                    const SizedBox(height: 12),
                    const Text(
                      '🕒 TERAKHIR ANDA LIHAT',
                      style: TextStyle(
                        fontFamily: 'Anton',
                        fontSize: 15,
                        color: darkBrown,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 68,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: recentlyViewed.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(width: 10),
                        itemBuilder: (context, idx) {
                          return MiniItemCard(
                            item: recentlyViewed[idx],
                            onTap: () => _openDetail(recentlyViewed[idx]),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterRow({
    required String label,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Anton',
            fontSize: 11,
            color: primaryRust,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: children
                .map(
                  (child) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: child,
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}
