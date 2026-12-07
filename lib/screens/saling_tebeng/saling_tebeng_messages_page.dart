import 'package:flutter/material.dart';
import 'package:salink_mobile/models/tebeng.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_bookings_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_chat_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_form_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_theme.dart';
import 'package:salink_mobile/screens/saling_tebeng/widgets/tebeng_nav_bar.dart';
import 'package:salink_mobile/services/saling_tebeng_service.dart';

/// Halaman daftar percakapan "Pesan Nebeng" sesuai `ride_messages.html`.
class SalingTebengMessagesPage extends StatefulWidget {
  const SalingTebengMessagesPage({super.key});

  @override
  State<SalingTebengMessagesPage> createState() =>
      _SalingTebengMessagesPageState();
}

class _SalingTebengMessagesPageState extends State<SalingTebengMessagesPage> {
  final TebengStore _store = TebengStore.instance;
  final SalingTebengService _service = SalingTebengService();
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
    _syncMessages();
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _syncMessages() async {
    setState(() => _isSyncing = true);
    try {
      await _service.fetchRideMessages();
    } catch (_) {
      // Backend Django masih merender HTML / mungkin offline; gunakan store lokal.
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  void _openConversation(RideConversation conversation) {
    final schedule = conversation.rideSchedule;
    if (schedule == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SalingTebengChatPage(
          schedule: schedule,
          rideDate: schedule.date,
          initialPeerId: conversation.passengerId,
          initialPeerUsername: conversation.passengerUsername,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conversations = _store.conversations;

    return Scaffold(
      backgroundColor: TebengTheme.lightButter,
      appBar: AppBar(
        backgroundColor: TebengTheme.darkBrown,
        foregroundColor: TebengTheme.accentYellow,
        title: const Text(
          'Pesan Nebeng',
          style: TextStyle(fontFamily: 'Anton', letterSpacing: 0.5),
        ),
        actions: [
          IconButton(
            tooltip: 'Segarkan',
            onPressed: _isSyncing ? null : _syncMessages,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          TebengNavBar(
            activeSection: TebengSection.pesan,
            onCariTap: () => Navigator.pop(context),
            onBookingsTap: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const SalingTebengBookingsPage(),
                ),
              );
            },
            onMessagesTap: () {},
            onOfferTap: () async {
              final saved = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => const SalingTebengFormPage(),
                ),
              );
              if (saved == true && mounted) {
                setState(() {});
              }
            },
          ),
          Expanded(
            child: RefreshIndicator(
              color: TebengTheme.primaryRust,
              onRefresh: _syncMessages,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (conversations.isEmpty)
                    _buildEmptyState()
                  else
                    ...conversations.map(
                      (conv) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _ConversationCard(
                          conversation: conv,
                          currentUsername: _store.currentUsername,
                          onTap: () => _openConversation(conv),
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
            Icons.chat_bubble_outline,
            size: 52,
            color: TebengTheme.mutedBrown,
          ),
          const SizedBox(height: 12),
          const Text(
            'Belum ada percakapan',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Anton',
              fontSize: 20,
              color: TebengTheme.darkBrown,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Buka tawaran nebeng dan tekan Chat untuk mulai bertukar pesan.',
            textAlign: TextAlign.center,
            style: TextStyle(color: TebengTheme.mutedBrown),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: TebengTheme.whitePillButtonStyle(),
            child: const Text('Cari Nebeng'),
          ),
        ],
      ),
    );
  }
}

class _ConversationCard extends StatelessWidget {
  final RideConversation conversation;
  final String? currentUsername;
  final VoidCallback onTap;

  const _ConversationCard({
    required this.conversation,
    required this.currentUsername,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final schedule = conversation.rideSchedule;
    final driverName = schedule?.driverUsername ?? 'driver_ui';
    final isPassenger = currentUsername == null ||
        currentUsername!.isEmpty ||
        conversation.passengerUsername == currentUsername ||
        conversation.passengerUsername == 'saya';
    final peerHandle = isPassenger
        ? '@$driverName'
        : '@${conversation.passengerUsername}';
    final lastMsg = conversation.messages.isNotEmpty
        ? conversation.messages.last
        : null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: TebengTheme.flatCard(
            color: TebengTheme.cream,
            radius: 16,
            shadowOffset: const Offset(3, 3),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    peerHandle,
                    style: const TextStyle(
                      fontFamily: 'Anton',
                      fontSize: 16,
                      color: TebengTheme.darkBrown,
                    ),
                  ),
                  Text(
                    TebengTheme.formatDateTimeShort(conversation.updatedAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: TebengTheme.mutedBrown,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (schedule != null) ...[
                Text(
                  '${schedule.origin} → ${schedule.destination}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: TebengTheme.darkBrown,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  schedule.formattedDepartureTime,
                  style: const TextStyle(
                    fontSize: 13,
                    color: TebengTheme.darkBrown,
                  ),
                ),
                const SizedBox(height: 6),
              ],
              Text(
                lastMsg != null
                    ? '${lastMsg.senderUsername}: ${lastMsg.message}'
                    : 'Belum ada pesan.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: TebengTheme.mutedBrown,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
