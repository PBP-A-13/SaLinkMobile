import 'package:flutter/material.dart';
import 'package:salink_mobile/models/makanan.dart';
import 'package:salink_mobile/screens/saling_bagi/janji_temu_page.dart';
import 'package:salink_mobile/screens/saling_bagi/tambah_makanan_page.dart';
import 'package:salink_mobile/services/saling_bagi_service.dart';
import 'package:salink_mobile/theme/salink_colors.dart';
import 'package:salink_mobile/widgets/left_drawer.dart';

class SalingBagiPage extends StatefulWidget {
  const SalingBagiPage({super.key});

  @override
  State<SalingBagiPage> createState() => _SalingBagiPageState();
}

class _SalingBagiPageState extends State<SalingBagiPage> {
  final TextEditingController _searchController = TextEditingController();
  final SalingBagiService _service = SalingBagiService();

  MakananList _makananList = [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _currentUsername;

  String _selectedLokasi = 'semua';
  String _selectedSort = 'terbaru';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final makanan = await _service.fetchMakanan();
      final username = await _service.getCurrentUsername();
      if (!mounted) return;
      setState(() {
        _makananList = makanan;
        _currentUsername = username;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  MakananList get _filteredMakanan {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = _makananList.where((makanan) {
      final matchQuery =
          query.isEmpty ||
          makanan.namaMakanan.toLowerCase().contains(query) ||
          makanan.deskripsi.toLowerCase().contains(query);
      final matchLokasi =
          _selectedLokasi == 'semua' ||
          makanan.lokasiPengambilan == _selectedLokasi;
      return matchQuery && matchLokasi && makanan.isAvailable;
    }).toList();

    if (_selectedSort == 'porsi') {
      filtered.sort((a, b) => b.porsi.compareTo(a.porsi));
    } else if (_selectedSort == 'segera_habis') {
      filtered.sort(
        (a, b) => a.batasLayakKonsumsi.compareTo(b.batasLayakKonsumsi),
      );
    } else {
      filtered.sort((a, b) => b.id.compareTo(a.id));
    }
    return filtered;
  }

  String _formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year}, $hour:$minute WIB';
  }

  Future<bool> _ensureLoggedIn() async {
    final loggedIn = await _service.isLoggedIn();
    if (!loggedIn && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: const Text(
            'Kamu harus login terlebih dahulu melalui menu Login.',
          ),
        ),
      );
    }
    return loggedIn;
  }

  Future<void> _openJanjiTemu() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const JanjiTemuPage()),
    );
    if (mounted) _loadData();
  }

  Future<void> _openTambahOrEditMakanan({Makanan? existing}) async {
    if (!await _ensureLoggedIn()) return;
    if (!mounted) return;

    final result = await Navigator.push<Makanan>(
      context,
      MaterialPageRoute(
        builder: (context) => TambahMakananPage(existingMakanan: existing),
      ),
    );

    if (result != null && mounted) {
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SaLinkColors.brown,
          content: Text(
            existing == null
                ? '"${result.namaMakanan}" berhasil dibagikan!'
                : '"${result.namaMakanan}" berhasil diperbarui!',
            style: const TextStyle(color: SaLinkColors.creamLight),
          ),
        ),
      );
    }
  }

  Future<void> _ajukanJanjiTemu(Makanan makanan) async {
    if (!await _ensureLoggedIn()) return;
    if (!mounted) return;

    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: makanan.batasLayakKonsumsi.isAfter(now)
          ? makanan.batasLayakKonsumsi
          : now.add(const Duration(days: 7)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (pickedTime == null || !mounted) return;

    final waktuJanji = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    final res = await _service.createJanjiTemu(
      makananId: makanan.id,
      waktuJanji: waktuJanji,
    );
    if (!mounted) return;

    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: SaLinkColors.brown,
          content: Text(
            'Permintaan janji temu berhasil dikirim! Tunggu persetujuan pemberi makanan.',
            style: TextStyle(color: SaLinkColors.creamLight),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(res['message'].toString()),
        ),
      );
    }
  }

  Future<void> _hapusMakanan(Makanan makanan) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: SaLinkColors.creamLight,
        title: const Text(
          'Hapus Makanan?',
          style: TextStyle(
            color: SaLinkColors.brown,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Yakin ingin menghapus "${makanan.namaMakanan}" dari daftar?',
          style: const TextStyle(color: SaLinkColors.brown),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final res = await _service.deleteMakanan(makanan.id);
    if (!mounted) return;

    if (res['success'] == true) {
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SaLinkColors.brown,
          content: Text(
            '"${makanan.namaMakanan}" berhasil dihapus.',
            style: const TextStyle(color: SaLinkColors.creamLight),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text(res['message'].toString()),
        ),
      );
    }
  }

  void _showDetailAndJanjiSheet(Makanan makanan) {
    final isOwner =
        _currentUsername != null && makanan.pemberi == _currentUsername;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SaLinkColors.creamLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: SaLinkColors.brown, width: 2),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (makanan.fotoUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    makanan.fotoUrl!,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      makanan.namaMakanan,
                      style: const TextStyle(
                        fontFamily: 'Anton',
                        fontSize: 22,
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
                      color: SaLinkColors.yellow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: SaLinkColors.brown, width: 1.5),
                    ),
                    child: Text(
                      '${makanan.porsi} Porsi',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: SaLinkColors.brown,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                makanan.deskripsi,
                style: const TextStyle(color: SaLinkColors.brown, height: 1.4),
              ),
              const SizedBox(height: 14),
              _buildInfoRow(Icons.location_on_outlined, makanan.namaLokasi),
              const SizedBox(height: 6),
              _buildInfoRow(
                Icons.access_time,
                'Batas konsumsi: ${_formatDateTime(makanan.batasLayakKonsumsi)}',
              ),
              const SizedBox(height: 6),
              _buildInfoRow(
                Icons.person_outline,
                'Dibagikan oleh ${makanan.pemberi}',
              ),
              const SizedBox(height: 20),
              if (isOwner)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _openTambahOrEditMakanan(existing: makanan);
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('EDIT'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SaLinkColors.brown,
                          side: const BorderSide(
                            color: SaLinkColors.brown,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _hapusMakanan(makanan);
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('HAPUS'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                )
              else
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _ajukanJanjiTemu(makanan);
                  },
                  icon: const Icon(Icons.handshake_outlined),
                  label: const Text(
                    'AJUKAN JANJI TEMU →',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SaLinkColors.orange,
                    foregroundColor: SaLinkColors.creamLight,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: const BorderSide(
                        color: SaLinkColors.brown,
                        width: 2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: SaLinkColors.orange),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              color: SaLinkColors.brown,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedList = _filteredMakanan;

    return Scaffold(
      backgroundColor: SaLinkColors.cream,
      drawer: const LeftDrawer(),
      appBar: AppBar(
        title: const Text(
          'SaLink - Bagi',
          style: TextStyle(
            fontFamily: 'Anton',
            fontSize: 24,
            letterSpacing: 0.5,
          ),
        ),
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.yellow,
        actions: [
          IconButton(
            tooltip: 'Janji Temu Saya',
            icon: const Icon(Icons.handshake_outlined),
            onPressed: _openJanjiTemu,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: SaLinkColors.orange,
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // HERO CARD
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: SaLinkColors.creamLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: SaLinkColors.brown, width: 2),
                  boxShadow: const [
                    BoxShadow(color: SaLinkColors.brown, offset: Offset(4, 4)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SHARE FOOD, SHARE KINDNESS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: SaLinkColors.orange,
                      ),
                    ),
                    const SizedBox(height: 6),
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontFamily: 'Anton',
                          fontSize: 28,
                          letterSpacing: 0.5,
                          color: SaLinkColors.brown,
                        ),
                        children: [
                          TextSpan(text: 'Saling Bagi '),
                          TextSpan(
                            text: 'Makanan.',
                            style: TextStyle(color: SaLinkColors.orange),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Punya makanan berlebih? Jangan dibuang! Bagikan kepada sesama mahasiswa UI dan bantu mengurangi food waste di lingkungan kampus.',
                      style: TextStyle(
                        fontSize: 13,
                        color: SaLinkColors.brown,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _openTambahOrEditMakanan(),
                          icon: const Icon(Icons.add),
                          label: const Text(
                            'BAGIKAN MAKANAN',
                            style: TextStyle(
                              fontFamily: 'Anton',
                              letterSpacing: 0.5,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SaLinkColors.orange,
                            foregroundColor: SaLinkColors.creamLight,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                              side: const BorderSide(
                                color: SaLinkColors.brown,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _openJanjiTemu,
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: const Text(
                            'JANJI TEMU SAYA',
                            style: TextStyle(
                              fontFamily: 'Anton',
                              letterSpacing: 0.5,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: SaLinkColors.creamLight,
                            foregroundColor: SaLinkColors.brown,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            side: const BorderSide(
                              color: SaLinkColors.brown,
                              width: 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FOOD SHARING COMMUNITY',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                            color: SaLinkColors.orange,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Temukan Makanan',
                          style: TextStyle(
                            fontFamily: 'Anton',
                            fontSize: 24,
                            letterSpacing: 0.5,
                            color: SaLinkColors.brown,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: SaLinkColors.brown,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${displayedList.length} TERSEDIA',
                      style: const TextStyle(
                        color: SaLinkColors.yellow,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: SaLinkColors.creamLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SaLinkColors.brown, width: 2),
                  boxShadow: const [
                    BoxShadow(color: SaLinkColors.brown, offset: Offset(3, 3)),
                  ],
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Cari nama makanan atau deskripsi...',
                        prefixIcon: const Icon(
                          Icons.search,
                          color: SaLinkColors.brown,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: SaLinkColors.brown,
                            width: 1.5,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: SaLinkColors.orange,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: SaLinkColors.brown,
                                width: 1.5,
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedLokasi,
                                isExpanded: true,
                                dropdownColor: SaLinkColors.creamLight,
                                style: const TextStyle(
                                  color: SaLinkColors.brown,
                                  fontSize: 13,
                                ),
                                items: [
                                  const DropdownMenuItem<String>(
                                    value: 'semua',
                                    child: Text('Semua Lokasi'),
                                  ),
                                  ...Makanan.lokasiChoices.entries.map(
                                    (e) => DropdownMenuItem<String>(
                                      value: e.key,
                                      child: Text(
                                        e.value,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() => _selectedLokasi = value);
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: SaLinkColors.brown,
                                width: 1.5,
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedSort,
                                isExpanded: true,
                                dropdownColor: SaLinkColors.creamLight,
                                style: const TextStyle(
                                  color: SaLinkColors.brown,
                                  fontSize: 13,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'terbaru',
                                    child: Text('Terbaru'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'porsi',
                                    child: Text('Porsi Terbanyak'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'segera_habis',
                                    child: Text('Segera Kedaluwarsa'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() => _selectedSort = value);
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: SaLinkColors.orange,
                    ),
                  ),
                )
              else if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: SaLinkColors.creamLight,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: SaLinkColors.brown, width: 2),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.wifi_off,
                        size: 44,
                        color: SaLinkColors.orange,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: SaLinkColors.brown),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadData,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SaLinkColors.orange,
                          foregroundColor: SaLinkColors.creamLight,
                        ),
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                )
              else if (displayedList.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 36,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: SaLinkColors.creamLight,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: SaLinkColors.brown, width: 2),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.fastfood_outlined,
                        size: 56,
                        color: SaLinkColors.orange,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Belum Ada Makanan Dibagikan',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Anton',
                          fontSize: 20,
                          color: SaLinkColors.brown,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Jadilah orang pertama yang berbagi makanan dan sebarkan kebaikan di lingkungan kampus!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: SaLinkColors.brown,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...displayedList.map(_buildMakananCard),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: SaLinkColors.brown,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SMALL ACTS, BIG IMPACT',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                              color: SaLinkColors.yellow,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Satu Makanan, Banyak Kebaikan.',
                            style: TextStyle(
                              fontFamily: 'Anton',
                              fontSize: 20,
                              color: SaLinkColors.creamLight,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Kurangi makanan terbuang dan bangun budaya saling berbagi.',
                            style: TextStyle(
                              fontSize: 12,
                              color: SaLinkColors.cream,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12),
                    Icon(Icons.favorite, color: SaLinkColors.yellow, size: 36),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMakananCard(Makanan makanan) {
    final isOwner =
        _currentUsername != null && makanan.pemberi == _currentUsername;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: SaLinkColors.creamLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SaLinkColors.brown, width: 2),
        boxShadow: const [
          BoxShadow(color: SaLinkColors.brown, offset: Offset(4, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showDetailAndJanjiSheet(makanan),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                Container(
                  height: 165,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: SaLinkColors.cream,
                    border: Border(
                      bottom: BorderSide(color: SaLinkColors.brown, width: 2),
                    ),
                  ),
                  child: makanan.fotoUrl != null
                      ? Image.network(
                          makanan.fotoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(
                              Icons.lunch_dining,
                              color: SaLinkColors.orange,
                              size: 52,
                            ),
                          ),
                        )
                      : const Center(
                          child: Icon(
                            Icons.lunch_dining,
                            color: SaLinkColors.orange,
                            size: 52,
                          ),
                        ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade800,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      '• TERSEDIA',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'FOOD SHARING',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                          color: SaLinkColors.orange,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: SaLinkColors.cream,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${makanan.porsi} Porsi',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: SaLinkColors.brown,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    makanan.namaMakanan,
                    style: const TextStyle(
                      fontFamily: 'Anton',
                      fontSize: 20,
                      color: SaLinkColors.brown,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    makanan.deskripsi,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: SaLinkColors.brown,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Divider(color: SaLinkColors.cream, thickness: 1.5),
                  const SizedBox(height: 6),
                  _buildInfoRow(Icons.location_on_outlined, makanan.namaLokasi),
                  const SizedBox(height: 4),
                  _buildInfoRow(
                    Icons.person_outline,
                    'Dibagikan oleh ${makanan.pemberi}',
                  ),
                  const SizedBox(height: 4),
                  _buildInfoRow(
                    Icons.schedule,
                    'Batas konsumsi: ${_formatDateTime(makanan.batasLayakKonsumsi)}',
                  ),
                  const SizedBox(height: 14),
                  if (isOwner)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _openTambahOrEditMakanan(existing: makanan),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('EDIT'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: SaLinkColors.brown,
                              side: const BorderSide(
                                color: SaLinkColors.brown,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _hapusMakanan(makanan),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text('HAPUS'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade700,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => _ajukanJanjiTemu(makanan),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SaLinkColors.yellow,
                          foregroundColor: SaLinkColors.brown,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                            side: const BorderSide(
                              color: SaLinkColors.brown,
                              width: 2,
                            ),
                          ),
                        ),
                        child: const Text(
                          'AJUKAN JANJI TEMU →',
                          style: TextStyle(
                            fontFamily: 'Anton',
                            fontSize: 15,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}