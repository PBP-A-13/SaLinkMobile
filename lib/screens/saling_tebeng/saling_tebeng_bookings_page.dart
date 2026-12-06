import 'package:flutter/material.dart';
import 'package:salink_mobile/models/tebeng.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_chat_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_form_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_messages_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_theme.dart';
import 'package:salink_mobile/screens/saling_tebeng/widgets/tebeng_nav_bar.dart';
import 'package:salink_mobile/services/saling_tebeng_service.dart';

/// Halaman "Tebengan Saya" sesuai `my_bookings.html`.
class SalingTebengBookingsPage extends StatefulWidget {
  const SalingTebengBookingsPage({super.key});

  @override
  State<SalingTebengBookingsPage> createState() =>
      _SalingTebengBookingsPageState();
}

class _SalingTebengBookingsPageState extends State<SalingTebengBookingsPage> {
  final TebengStore _store = TebengStore.instance;
  final SalingTebengService _service = SalingTebengService();

  String _selectedStatus = '';
  bool _isSyncing = false;

  static const List<Map<String, String>> _statusFilters = [
    {'value': '', 'label': 'Semua'},
    {'value': 'confirmed', 'label': 'Confirmed'},
    {'value': 'pending', 'label': 'Pending'},
    {'value': 'completed', 'label': 'Completed'},
    {'value': 'cancelled', 'label': 'Cancelled'},
  ];

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
    _syncBookings();
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _syncBookings() async {
    setState(() => _isSyncing = true);
    try {
      await _service.fetchMyBookings(status: _selectedStatus);
    } catch (_) {
      // Backend Django masih merender HTML / mungkin offline; gunakan store lokal.
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  List<RideBooking> get _filteredBookings {
    final all = _store.bookings;
    if (_selectedStatus.isEmpty) return all;
    return all
        .where((b) => b.status.toLowerCase().contains(_selectedStatus))
        .toList();
  }

  Future<void> _confirmCancelBooking(RideBooking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: TebengTheme.cream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: TebengTheme.darkBrown, width: 2),
        ),
        title: const Text(
          'Batalkan Booking',
          style: TextStyle(fontFamily: 'Anton', color: TebengTheme.darkBrown),
        ),
        content: const Text(
          'Batalkan booking tebengan ini?',
          style: TextStyle(color: TebengTheme.darkBrown),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Tidak',
              style: TextStyle(color: TebengTheme.darkBrown),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: TebengTheme.primaryRust,
              foregroundColor: TebengTheme.white,
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _service.cancelBooking(booking.id.toString());
    } catch (_) {
      // Fallback ke pembaruan state lokal jika offline.
    }
    _store.cancelBooking(booking.id);

    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Booking dibatalkan.')));
  }

  void _openChatForBooking(RideBooking booking) {
    final schedule = booking.rideSchedule;
    if (schedule == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SalingTebengChatPage(
          schedule: schedule,
          rideDate: booking.rideDate,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookings = _filteredBookings;

    return Scaffold(
      backgroundColor: TebengTheme.lightButter,
      appBar: AppBar(
        backgroundColor: TebengTheme.darkBrown,
        foregroundColor: TebengTheme.accentYellow,
        title: const Text(
          'Tebengan Saya',
          style: TextStyle(fontFamily: 'Anton', letterSpacing: 0.5),
        ),
        actions: [
          IconButton(
            tooltip: 'Segarkan',
            onPressed: _isSyncing ? null : _syncBookings,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          TebengNavBar(
            activeSection: TebengSection.tebenganSaya,
            onCariTap: () => Navigator.pop(context),
            onBookingsTap: () {},
            onMessagesTap: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const SalingTebengMessagesPage(),
                ),
              );
            },
            onOfferTap: () async {
              final saved = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const SalingTebengFormPage()),
              );
              if (saved == true && mounted) {
                setState(() {});
              }
            },
          ),
          Expanded(
            child: RefreshIndicator(
              color: TebengTheme.primaryRust,
              onRefresh: _syncBookings,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Filter status
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _statusFilters.map((filter) {
                        final value = filter['value']!;
                        final label = filter['label']!;
                        final selected = _selectedStatus == value;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              label,
                              style: TextStyle(
                                fontFamily: 'Anton',
                                fontSize: 12,
                                color: selected
                                    ? TebengTheme.cream
                                    : TebengTheme.darkBrown,
                              ),
                            ),
                            selected: selected,
                            selectedColor: TebengTheme.darkBrown,
                            backgroundColor: TebengTheme.cream,
                            side: const BorderSide(
                              color: TebengTheme.darkBrown,
                              width: 1.5,
                            ),
                            onSelected: (_) {
                              setState(() => _selectedStatus = value);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (bookings.isEmpty)
                    _buildEmptyState()
                  else
                    ...bookings.map(
                      (booking) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _BookingCard(
                          booking: booking,
                          onChatTap: booking.rideSchedule != null
                              ? () => _openChatForBooking(booking)
                              : null,
                          onCancelTap:
                              (booking.status == 'pending' ||
                                  booking.status == 'confirmed')
                              ? () => _confirmCancelBooking(booking)
                              : null,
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
            'Belum ada booking tebengan',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Anton',
              fontSize: 20,
              color: TebengTheme.darkBrown,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Kamu belum bergabung dengan tebengan manapun.',
            textAlign: TextAlign.center,
            style: TextStyle(color: TebengTheme.mutedBrown),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: TebengTheme.whitePillButtonStyle(),
            child: const Text('Cari Tebengan'),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final RideBooking booking;
  final VoidCallback? onChatTap;
  final VoidCallback? onCancelTap;

  const _BookingCard({required this.booking, this.onChatTap, this.onCancelTap});

  @override
  Widget build(BuildContext context) {
    final schedule = booking.rideSchedule;
    final driverName = schedule?.driverUsername ?? 'Driver UI';
    final routeText = schedule != null
        ? '[${schedule.origin.toUpperCase()} → ${schedule.destination.toUpperCase()}]'
        : 'Jadwal #${booking.rideScheduleId ?? booking.id}';
    final timeText = schedule?.formattedDepartureTime ?? '-';
    final isCancelled = booking.status == 'cancelled';

    return Container(
      decoration: TebengTheme.flatCard(
        color: isCancelled ? TebengTheme.cream : TebengTheme.accentYellow,
        radius: 20,
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: TebengTheme.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: TebengTheme.darkBrown, width: 2),
                  ),
                  child: const Icon(
                    Icons.person,
                    size: 32,
                    color: TebengTheme.darkBrown,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  driverName.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Anton',
                    fontSize: 12,
                    color: TebengTheme.darkBrown,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  routeText,
                  style: const TextStyle(
                    fontFamily: 'Anton',
                    fontSize: 15,
                    color: TebengTheme.darkBrown,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Waktu: ${TebengTheme.formatDateShort(booking.rideDate)} @ $timeText',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: TebengTheme.darkBrown,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Kursi: ${booking.seats} | Status: ${booking.statusDisplay.toUpperCase()}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: TebengTheme.darkBrown,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (onChatTap != null)
                      ElevatedButton(
                        onPressed: onChatTap,
                        style: TebengTheme.whitePillButtonStyle(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                        ),
                        child: const Text('Chat'),
                      ),
                    if (onCancelTap != null)
                      ElevatedButton(
                        onPressed: onCancelTap,
                        style: TebengTheme.whitePillButtonStyle(
                          backgroundColor: TebengTheme.cream,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                        ),
                        child: const Text('Batal'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
