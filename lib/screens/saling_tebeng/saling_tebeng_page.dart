import 'package:flutter/material.dart';
import 'package:salink_mobile/models/tebeng.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_bookings_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_chat_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_form_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_messages_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_matching.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_theme.dart';
import 'package:salink_mobile/screens/saling_tebeng/widgets/tebeng_nav_bar.dart';
import 'package:salink_mobile/screens/saling_tebeng/widgets/tebeng_ride_card.dart';
import 'package:salink_mobile/services/auth_service.dart';
import 'package:salink_mobile/services/saling_tebeng_service.dart';
import 'package:salink_mobile/widgets/left_drawer.dart';

/// Halaman utama "Cari Nebeng" sesuai `saling_tebeng.html`.
class SalingTebengPage extends StatefulWidget {
  const SalingTebengPage({super.key, this.service});

  final SalingTebengService? service;

  @override
  State<SalingTebengPage> createState() => _SalingTebengPageState();
}

class _SalingTebengPageState extends State<SalingTebengPage> {
  final TebengStore _store = TebengStore.instance;
  late final SalingTebengService _service =
      widget.service ?? SalingTebengService();
  final AuthService _authService = AuthService();

  String _selectedAsal = '';
  String _selectedTujuan = '';
  String _selectedJam = '';
  DateTime _selectedDate = TebengTheme.dateOnly(DateTime.now());
  bool _hasCustomDate = false;
  bool _isSyncing = false;
  bool _isAuthenticated = false;

  bool get _searched =>
      _selectedAsal.isNotEmpty ||
      _selectedTujuan.isNotEmpty ||
      _selectedJam.isNotEmpty ||
      _hasCustomDate;

  bool get _sameOriginAndDestination =>
      _selectedAsal.isNotEmpty &&
      _selectedTujuan.isNotEmpty &&
      _selectedAsal == _selectedTujuan;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
    _loadCurrentUser();
    _syncRides();
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadCurrentUser() async {
    try {
      final token = await _authService.getToken();
      final authenticated = token != null && token.isNotEmpty;
      if (!mounted) return;
      if (!authenticated) {
        _store.setCurrentUser();
        setState(() => _isAuthenticated = false);
        return;
      }
      final profile = await _authService.getProfile();
      final user = profile['user'] is Map<String, dynamic>
          ? profile['user'] as Map<String, dynamic>
          : profile;
      final username = user['username']?.toString();
      _store.setCurrentUser(
        username: username,
        userId: user['id'] is int ? user['id'] as int : null,
      );
      if (mounted) {
        setState(() => _isAuthenticated = username?.isNotEmpty == true);
      }
    } catch (_) {
      _store.setCurrentUser();
      if (mounted) setState(() => _isAuthenticated = false);
    }
  }

  Future<bool> _requireAccount() async {
    final token = await _authService.getToken();
    final authenticated = token != null && token.isNotEmpty;
    if (!mounted) return false;
    if (!authenticated) {
      setState(() => _isAuthenticated = false);
      _store.setCurrentUser();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan login untuk menggunakan fitur ini.'),
        ),
      );
      return false;
    }
    if (!_isAuthenticated ||
        _store.currentUsername == null ||
        _store.currentUsername!.isEmpty) {
      await _loadCurrentUser();
    }
    if (!mounted) return false;
    if (!_isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat memverifikasi akun. Silakan coba lagi.'),
        ),
      );
    }
    return _isAuthenticated;
  }

  Future<void> _syncRides() async {
    setState(() => _isSyncing = true);
    try {
      final schedules = await _service.fetchRides();
      _store.replaceSchedules(schedules);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat jadwal tebengan: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: TebengTheme.darkBrown,
              onPrimary: TebengTheme.accentYellow,
              surface: TebengTheme.cream,
              onSurface: TebengTheme.darkBrown,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = TebengTheme.dateOnly(picked);
        _hasCustomDate = true;
      });
      _syncRides();
    }
  }

  Future<void> _openOfferForm() async {
    if (!await _requireAccount()) return;
    if (!mounted) return;
    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const SalingTebengFormPage()),
    );
    if (success == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tawaran tebengan berhasil disimpan.')),
      );
      _syncRides();
    }
  }

  Future<void> _openBookings() async {
    if (!await _requireAccount()) return;
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SalingTebengBookingsPage()),
    );
  }

  Future<void> _openMessages() async {
    if (!await _requireAccount()) return;
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SalingTebengMessagesPage()),
    );
  }

  Future<void> _openChat(TebengSearchResult result) async {
    if (!await _requireAccount()) return;
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SalingTebengChatPage(
          schedule: result.schedule,
          rideDate: result.occurrenceDate,
        ),
      ),
    );
  }

  Future<void> _showJoinDialog(TebengSearchResult result) async {
    if (!await _requireAccount()) return;
    if (!mounted) return;
    var seats = 1;
    final maxSeats = result.availableSeats.clamp(1, 8);
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: TebengTheme.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: TebengTheme.darkBrown, width: 2),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Gabung Tebengan @${result.schedule.driverUsername}',
                    style: const TextStyle(
                      fontFamily: 'Anton',
                      fontSize: 20,
                      color: TebengTheme.darkBrown,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${result.schedule.origin} → ${result.schedule.destination}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: TebengTheme.darkBrown,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${result.weekday}, ${TebengTheme.formatDateShort(result.occurrenceDate)} · ${result.schedule.formattedDepartureTime} · ${result.schedule.formattedPrice}',
                    style: const TextStyle(color: TebengTheme.mutedBrown),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Jumlah kursi',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: TebengTheme.darkBrown,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: seats > 1
                                ? () => setModalState(() => seats--)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                            color: TebengTheme.darkBrown,
                          ),
                          Text(
                            '$seats',
                            style: const TextStyle(
                              fontFamily: 'Anton',
                              fontSize: 18,
                              color: TebengTheme.darkBrown,
                            ),
                          ),
                          IconButton(
                            onPressed: seats < maxSeats
                                ? () => setModalState(() => seats++)
                                : null,
                            icon: const Icon(Icons.add_circle_outline),
                            color: TebengTheme.darkBrown,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(sheetContext, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TebengTheme.darkBrown,
                      foregroundColor: TebengTheme.accentYellow,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: const Text(
                      'KONFIRMASI GABUNG',
                      style: TextStyle(fontFamily: 'Anton', letterSpacing: 0.5),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;
    if (!await _requireAccount()) return;
    if (!mounted) return;

    try {
      await _service.joinRide(
        scheduleId: result.schedule.id.toString(),
        rideDate: result.occurrenceDate,
        seats: seats,
      );
    } catch (_) {
      // Fallback ke penyimpanan lokal bila offline.
    }

    final error = _store.joinRide(
      schedule: result.schedule,
      rideDate: result.occurrenceDate,
      seats: seats,
    );

    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Berhasil bergabung ke tebengan!'),
        action: SnackBarAction(
          label: 'Tebengan Saya',
          textColor: TebengTheme.accentYellow,
          onPressed: _openBookings,
        ),
      ),
    );
  }

  void _resetFilters() {
    setState(() {
      _selectedAsal = '';
      _selectedTujuan = '';
      _selectedJam = '';
      _selectedDate = TebengTheme.dateOnly(DateTime.now());
      _hasCustomDate = false;
    });
    _syncRides();
  }

  @override
  Widget build(BuildContext context) {
    final results = buildTebengSearchResults(
      schedules: _store.schedules,
      origin: _selectedAsal,
      destination: _selectedTujuan,
      time: _selectedJam,
      selectedDate: _selectedDate,
      searched: _searched,
      store: _store,
    );

    return Scaffold(
      backgroundColor: TebengTheme.lightButter,
      drawer: const LeftDrawer(),
      appBar: AppBar(
        backgroundColor: TebengTheme.darkBrown,
        foregroundColor: TebengTheme.accentYellow,
        elevation: 0,
        title: const Text(
          'SaLink - Nebeng',
          style: TextStyle(
            fontFamily: 'Anton',
            fontSize: 22,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          if (_isAuthenticated) ...[
            IconButton(
              tooltip: 'Tebengan Saya',
              onPressed: _openBookings,
              icon: const Icon(Icons.event_available_outlined),
            ),
            IconButton(
              tooltip: 'Pesan Nebeng',
              onPressed: _openMessages,
              icon: const Icon(Icons.chat_bubble_outline),
            ),
          ],
          IconButton(
            tooltip: 'Segarkan',
            onPressed: _isSyncing ? null : _syncRides,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          TebengNavBar(
            activeSection: TebengSection.cariNebeng,
            onCariTap: () {},
            onBookingsTap: _openBookings,
            onMessagesTap: _openMessages,
            onOfferTap: _openOfferForm,
            isAuthenticated: _isAuthenticated,
          ),
          Expanded(
            child: RefreshIndicator(
              color: TebengTheme.primaryRust,
              onRefresh: _syncRides,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSearchBar(),
                  if (_sameOriginAndDestination) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFC62828),
                          width: 1.5,
                        ),
                      ),
                      child: const Text(
                        'Tujuan tidak boleh sama dengan asal.',
                        style: TextStyle(
                          color: Color(0xFFB71C1C),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (results.isEmpty)
                    _buildEmptyState()
                  else
                    ...results.map(
                      (result) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: TebengRideCard(
                          result: result,
                          searched: _searched,
                          showActions: _isAuthenticated,
                          onJoinTap: () => _showJoinDialog(result),
                          onChatTap: () => _openChat(result),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final sortedLocations = TebengConstants.sortedLocations;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: TebengTheme.flatCard(
        color: TebengTheme.cream,
        radius: 18,
        shadowOffset: const Offset(3, 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'CARI TEBENGAN',
                style: TextStyle(
                  fontFamily: 'Anton',
                  fontSize: 16,
                  color: TebengTheme.darkBrown,
                  letterSpacing: 0.4,
                ),
              ),
              if (_searched)
                TextButton.icon(
                  onPressed: _resetFilters,
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Reset'),
                  style: TextButton.styleFrom(
                    foregroundColor: TebengTheme.primaryRust,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 680;
              final fields = [
                _buildDropdownField(
                  label: 'Asal',
                  icon: Icons.search,
                  hint: 'Lokasi Sekarang',
                  value: _selectedAsal,
                  items: sortedLocations
                      .map(
                        (loc) => DropdownMenuItem(
                          value: loc,
                          child: Text(loc, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    setState(() => _selectedAsal = val ?? '');
                    _syncRides();
                  },
                ),
                _buildDropdownField(
                  label: 'Tujuan',
                  icon: Icons.location_on_outlined,
                  hint: 'Tujuan',
                  value: _selectedTujuan,
                  items: sortedLocations
                      .map(
                        (loc) => DropdownMenuItem(
                          value: loc,
                          child: Text(loc, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    setState(() => _selectedTujuan = val ?? '');
                    _syncRides();
                  },
                ),
                _buildDropdownField(
                  label: 'Waktu Berangkat',
                  icon: Icons.access_time,
                  hint: 'Masukkan Jam',
                  value: _selectedJam,
                  items: TebengConstants.timeChoices
                      .map(
                        (t) => DropdownMenuItem(
                          value: t.value,
                          child: Text(t.label),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    setState(() => _selectedJam = val ?? '');
                    _syncRides();
                  },
                ),
                _buildDateField(),
              ];

              if (isWide) {
                return Row(
                  children: [
                    for (var i = 0; i < fields.length; i++) ...[
                      Expanded(child: fields[i]),
                      if (i < fields.length - 1) const SizedBox(width: 12),
                    ],
                  ],
                );
              }

              return Column(
                children: [
                  for (var i = 0; i < fields.length; i++) ...[
                    fields[i],
                    if (i < fields.length - 1) const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required IconData icon,
    required String hint,
    required String value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Anton',
            fontSize: 13,
            color: TebengTheme.darkBrown,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: TebengTheme.pillContainer(color: TebengTheme.cream),
          child: Row(
            children: [
              Icon(icon, size: 18, color: TebengTheme.darkBrown),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: value.isEmpty ? null : value,
                    isExpanded: true,
                    hint: Text(
                      hint,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: TebengTheme.mutedBrown,
                      ),
                    ),
                    icon: const Icon(
                      Icons.arrow_drop_down,
                      color: TebengTheme.darkBrown,
                    ),
                    dropdownColor: TebengTheme.cream,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: TebengTheme.darkBrown,
                    ),
                    items: items,
                    onChanged: onChanged,
                  ),
                ),
              ),
              if (value.isNotEmpty)
                GestureDetector(
                  onTap: () => onChanged(''),
                  child: const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(
                      Icons.close,
                      size: 16,
                      color: TebengTheme.mutedBrown,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tanggal',
          style: TextStyle(
            fontFamily: 'Anton',
            fontSize: 13,
            color: TebengTheme.darkBrown,
          ),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: TebengTheme.pillContainer(color: TebengTheme.cream),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 17,
                  color: TebengTheme.darkBrown,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    TebengTheme.formatDateShort(_selectedDate),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: TebengTheme.darkBrown,
                    ),
                  ),
                ),
                if (_hasCustomDate)
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedDate = TebengTheme.dateOnly(DateTime.now());
                        _hasCustomDate = false;
                      });
                      _syncRides();
                    },
                    child: const Icon(
                      Icons.close,
                      size: 16,
                      color: TebengTheme.mutedBrown,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      decoration: BoxDecoration(
        color: TebengTheme.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TebengTheme.darkBrown, width: 2),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.directions_car_outlined,
            size: 52,
            color: TebengTheme.mutedBrown,
          ),
          const SizedBox(height: 12),
          const Text(
            'Belum ada tawaran nebeng',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Anton',
              fontSize: 20,
              color: TebengTheme.darkBrown,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Coba lagi nanti, atau tawarkan tebenganmu sendiri!',
            textAlign: TextAlign.center,
            style: TextStyle(color: TebengTheme.mutedBrown),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _openOfferForm,
            style: TebengTheme.whitePillButtonStyle(),
            child: const Text('Tawarkan Tebengan'),
          ),
        ],
      ),
    );
  }
}
