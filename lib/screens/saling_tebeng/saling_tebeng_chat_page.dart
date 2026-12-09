import 'dart:async';

import 'package:flutter/material.dart';
import 'package:salink_mobile/models/tebeng.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_theme.dart';
import 'package:salink_mobile/services/auth_service.dart';
import 'package:salink_mobile/services/saling_tebeng_service.dart';

/// Halaman chat antara driver dan penumpang sesuai `ride_chat.html`.
class SalingTebengChatPage extends StatefulWidget {
  final RideSchedule schedule;
  final DateTime rideDate;
  final int? initialPeerId;
  final String? initialPeerUsername;

  const SalingTebengChatPage({
    super.key,
    required this.schedule,
    required this.rideDate,
    this.initialPeerId,
    this.initialPeerUsername,
  });

  @override
  State<SalingTebengChatPage> createState() => _SalingTebengChatPageState();
}

class _SalingTebengChatPageState extends State<SalingTebengChatPage> {
  final TebengStore _store = TebengStore.instance;
  final SalingTebengService _service = SalingTebengService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  Timer? _pollingTimer;
  List<RideChatMessage> _remoteChats = [];
  bool _useRemote = false;
  bool _isLoading = true;
  bool _isSending = false;
  bool _isJoining = false;
  bool _isAuthenticated = false;
  String? _errorMessage;

  late RideConversation _activeConversation;
  String? _selectedPeerId;

  bool get _isDriver =>
      _store.currentUsername != null &&
      _store.currentUsername!.isNotEmpty &&
      _store.currentUsername == widget.schedule.driverUsername;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
    _initialize();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _store.removeListener(_onStoreChanged);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _initialize() async {
    final token = await AuthService().getToken();
    if (token == null || token.isEmpty) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    if (!mounted) return;
    setState(() => _isAuthenticated = true);
    _initConversation();
    await _loadMessages();
    if (mounted) {
      _pollingTimer = Timer.periodic(
        const Duration(seconds: 4),
        (_) => _loadMessages(silent: true),
      );
    }
  }

  void _initConversation() {
    if (_isDriver) {
      final threads = _store.conversationsForSchedule(widget.schedule.id);
      if (widget.initialPeerUsername != null &&
          widget.initialPeerUsername!.isNotEmpty) {
        _activeConversation = _store.getOrCreateConversation(
          schedule: widget.schedule,
          peerUsername: widget.initialPeerUsername,
        );
      } else if (threads.isNotEmpty) {
        _activeConversation = threads.first;
      } else {
        _activeConversation = _store.getOrCreateConversation(
          schedule: widget.schedule,
          peerUsername: 'penumpang_ui',
        );
      }
      _selectedPeerId =
          (widget.initialPeerId ?? _activeConversation.passengerId)?.toString();
    } else {
      _activeConversation = _store.getOrCreateConversation(
        schedule: widget.schedule,
      );
      _selectedPeerId = widget.initialPeerId?.toString();
    }
  }

  Future<void> _loadMessages({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final data = await _service.fetchChatMessages(
        widget.schedule.id.toString(),
        peerId: _isDriver ? _selectedPeerId : null,
      );
      final rawChats = (data['chats'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(RideChatMessage.fromJson)
          .toList();
      if (!mounted) return;
      setState(() {
        _useRemote = true;
        _remoteChats = rawChats;
        _isLoading = false;
        _errorMessage = null;
      });
      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        // Tetap tampilkan percakapan lokal jika endpoint belum aktif / offline.
        _errorMessage = _useRemote
            ? 'Pesan belum dapat dimuat. Periksa koneksi lalu coba lagi.'
            : null;
      });
    }
  }

  Future<void> _sendMessage() async {
    final token = await AuthService().getToken();
    if (token == null || token.isEmpty) {
      if (mounted) {
        setState(() => _errorMessage = 'Silakan login untuk menggunakan chat.');
      }
      return;
    }
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;
    if (text.length > 2000) {
      setState(() => _errorMessage = 'Pesan maksimal 2.000 karakter.');
      return;
    }

    setState(() {
      _isSending = true;
      _errorMessage = null;
    });

    try {
      await _service.sendChatMessage(
        scheduleId: widget.schedule.id.toString(),
        message: text,
        peerId: _isDriver ? _selectedPeerId : null,
      );
      _messageController.clear();
      await _loadMessages(silent: true);
    } catch (_) {
      // Fallback simpan pesan ke store lokal agar chat tetap berfungsi offline.
      _store.appendLocalMessage(
        conversationId: _activeConversation.id,
        messageText: text,
      );
      _activeConversation = _store.getOrCreateConversation(
        schedule: widget.schedule,
        peerUsername: _isDriver ? _activeConversation.passengerUsername : null,
      );
      _messageController.clear();
      _scrollToBottom();
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _joinFromChat() async {
    final token = await AuthService().getToken();
    if (token == null || token.isEmpty) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Silakan login untuk bergabung ke tebengan.',
        );
      }
      return;
    }
    if (_isJoining) return;
    setState(() => _isJoining = true);
    try {
      await _service.joinRideFromChat(
        scheduleId: widget.schedule.id.toString(),
        rideDate: widget.rideDate,
        seats: 1,
      );
    } catch (_) {
      // Tetap lanjutkan sinkronisasi store lokal.
    }

    final error = _store.joinRide(
      schedule: widget.schedule,
      rideDate: widget.rideDate,
      seats: 1,
    );
    if (!mounted) return;
    setState(() => _isJoining = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Berhasil bergabung ke tebengan!'),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  List<RideChatMessage> get _displayedMessages {
    if (_useRemote) return _remoteChats;
    final conv = _store.conversations.firstWhere(
      (c) => c.id == _activeConversation.id,
      orElse: () => _activeConversation,
    );
    return conv.messages;
  }

  @override
  Widget build(BuildContext context) {
    final weekday = TebengConstants.hariNames[widget.rideDate.weekday - 1];
    final availableSeats =
        _store.availableSeatsFor(widget.schedule, widget.rideDate);
    final alreadyBooked =
        _store.isBookedByCurrentUser(widget.schedule.id, widget.rideDate);
    final threads = _store.conversationsForSchedule(widget.schedule.id);
    final messages = _isAuthenticated
        ? _displayedMessages
        : const <RideChatMessage>[];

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
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Semua Pesan',
              style: TextStyle(
                fontFamily: 'Anton',
                color: TebengTheme.accentYellow,
              ),
            ),
          ),
        ],
      ),
      body: !_isAuthenticated
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Silakan login untuk melihat dan menggunakan chat tebengan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: TebengTheme.darkBrown,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          : Column(
              children: [
                // Header info rute & jadwal (.ride-chat__header + .ride-chat__schedule)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                  padding: const EdgeInsets.all(14),
                  decoration: TebengTheme.flatCard(
                    color: TebengTheme.cream,
                    radius: 16,
                    shadowOffset: const Offset(3, 3),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.schedule.origin} → ${widget.schedule.destination}',
                        style: const TextStyle(
                          fontFamily: 'Anton',
                          fontSize: 16,
                          color: TebengTheme.darkBrown,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$weekday ${TebengTheme.formatDateShort(widget.rideDate)} · ${widget.schedule.formattedDepartureTime}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: TebengTheme.mutedBrown,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_isDriver)
                        _buildDriverThreadBar(threads)
                      else
                  _buildPassengerScheduleBar(availableSeats, alreadyBooked),
                    ],
                  ),
                ),

                // Daftar bubble pesan (.ride-chat__messages)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: TebengTheme.white,
                      borderRadius: BorderRadius.circular(16),
                border: Border.all(color: TebengTheme.darkBrown, width: 2),
                    ),
                    child: _isLoading
                        ? const Center(
                            child: Text(
                              'Memuat pesan...',
                              style: TextStyle(color: TebengTheme.mutedBrown),
                            ),
                          )
                        : messages.isEmpty
                        ? const Center(
                            child: Text(
                              'Belum ada pesan. Mulai percakapan!',
                              style: TextStyle(color: TebengTheme.mutedBrown),
                            ),
                          )
                        : ListView.separated(
                            controller: _scrollController,
                            itemCount: messages.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) =>
                                _ChatBubble(message: messages[index]),
                          ),
                  ),
                ),

                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: TebengTheme.errorRed,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                // Input pesan (.ride-chat__form)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            maxLength: 2000,
                            buildCounter: (
                              _, {
                              required currentLength,
                              required isFocused,
                              maxLength,
                      }) =>
                          null,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendMessage(),
                            decoration: InputDecoration(
                              hintText: 'Tulis pesan...',
                        hintStyle: const TextStyle(color: TebengTheme.mutedBrown),
                              filled: true,
                              fillColor: TebengTheme.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: const BorderSide(
                                  color: TebengTheme.darkBrown,
                                  width: 2,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: const BorderSide(
                                  color: TebengTheme.darkBrown,
                                  width: 2,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: const BorderSide(
                                  color: TebengTheme.primaryRust,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _isSending ? null : _sendMessage,
                          style: TebengTheme.whitePillButtonStyle(
                            backgroundColor: TebengTheme.accentYellow,
                          ),
                          child: _isSending
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: TebengTheme.darkBrown,
                                  ),
                                )
                              : const Text('Kirim'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildDriverThreadBar(List<RideConversation> threads) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Percakapan jadwal ini:',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: TebengTheme.darkBrown,
          ),
        ),
        const SizedBox(height: 8),
        if (threads.isEmpty)
          const Text(
            'Belum ada pesan dari penumpang.',
            style: TextStyle(color: TebengTheme.mutedBrown),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: threads.map((thread) {
              final selected = thread.id == _activeConversation.id;
              return ChoiceChip(
                label: Text('@${thread.passengerUsername}'),
                selected: selected,
                selectedColor: TebengTheme.accentYellow,
                backgroundColor: TebengTheme.white,
                side: const BorderSide(color: TebengTheme.darkBrown),
                onSelected: (_) {
                  setState(() {
                    _activeConversation = thread;
                    _selectedPeerId = thread.passengerId?.toString();
                  });
                  _loadMessages();
                },
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildPassengerScheduleBar(int availableSeats, bool alreadyBooked) {
    final vehicleDisplay =
        widget.schedule.vehicle?.vehicleTypeDisplay ?? 'Motor';
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        Text(
          'Kendaraan: $vehicleDisplay',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: TebengTheme.darkBrown,
          ),
        ),
        Text(
          'Kursi tersedia: $availableSeats',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: TebengTheme.darkBrown,
          ),
        ),
        if (alreadyBooked)
          const Chip(
            label: Text(
              'Sudah Bergabung',
              style: TextStyle(
                fontFamily: 'Anton',
                fontSize: 12,
                color: TebengTheme.darkBrown,
              ),
            ),
            backgroundColor: TebengTheme.lightButter,
            side: BorderSide(color: TebengTheme.darkBrown),
          )
        else if (availableSeats > 0)
          ElevatedButton(
            onPressed: _isJoining ? null : _joinFromChat,
            style: TebengTheme.whitePillButtonStyle(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            child: Text(_isJoining ? 'Memproses...' : 'Gabung Nebeng'),
          )
        else
          const Text(
            'Kursi penuh',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: TebengTheme.mutedBrown,
            ),
          ),
      ],
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final RideChatMessage message;

  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isMine = message.isMe ?? false;
    final senderLabel = isMine ? 'Anda' : '@${message.senderUsername}';
    final timeLabel = message.createdAtDisplay.isNotEmpty
        ? message.createdAtDisplay
        : (message.createdAt != null
              ? TebengTheme.formatDateTimeShort(message.createdAt!)
              : '');

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.76,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: isMine
                ? TebengTheme.accentYellow
                : TebengTheme.chatBubbleOther,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(12),
              topRight: const Radius.circular(12),
              bottomLeft: Radius.circular(isMine ? 12 : 2),
              bottomRight: Radius.circular(isMine ? 2 : 12),
            ),
            border: Border.all(color: TebengTheme.darkBrown, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                timeLabel.isNotEmpty
                    ? '$senderLabel · $timeLabel'
                    : senderLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: TebengTheme.darkBrown.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message.message,
                style: const TextStyle(
                  fontSize: 14,
                  color: TebengTheme.darkBrown,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
