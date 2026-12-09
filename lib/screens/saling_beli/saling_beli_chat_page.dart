import 'package:flutter/material.dart';
import 'package:salink_mobile/models/item_listing.dart';
import 'package:salink_mobile/services/saling_beli_service.dart';

class SalingBeliChatPage extends StatefulWidget {
  final ItemListing item;
  final String? initialPeerId;

  const SalingBeliChatPage({
    super.key,
    required this.item,
    this.initialPeerId,
  });

  @override
  State<SalingBeliChatPage> createState() => _SalingBeliChatPageState();
}

class _SalingBeliChatPageState extends State<SalingBeliChatPage> {
  static const darkBrown = Color(0xFF4D2A00);
  static const primaryRust = Color(0xFFCC6F00);
  static const marigoldYellow = Color(0xFFF2A900);
  static const butterBg = Color(0xFFF9E6A8);
  static const creamInput = Color(0xFFFFF6DC);

  final SalingBeliService _apiService = SalingBeliService();
  final TextEditingController _msgController = TextEditingController();

  List<Map<String, dynamic>> _messages = [];
  List<ItemChatThread> _threads = [];
  bool _isLoading = true;
  bool _isSending = false;
  bool _isSeller = false;
  String? _selectedPeerId;
  String? _chatInfo;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadChats(peerId: widget.initialPeerId);
  }

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  Future<void> _loadChats({String? peerId}) async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final data = await _apiService.fetchItemChats(widget.item.id, peerId: peerId);
      if (mounted) {
        setState(() {
          _messages = data.messages;
          _threads = data.threads;
          _isSeller = data.isSeller;
          _selectedPeerId = data.peerId ?? peerId;
          _chatInfo = data.error;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = 'Gagal memuat chat: $e';
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    try {
      final res = await _apiService.sendItemChat(
        widget.item.id,
        text,
        peerId: _isSeller ? _selectedPeerId : null,
      );
      if (!mounted) return;
      if (res['success'] == true) {
        _msgController.clear();
        await _loadChats();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message'] ?? 'Gagal mengirim pesan.'),
            backgroundColor: const Color(0xFF9C2F21),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim pesan: $e'),
          backgroundColor: const Color(0xFF9C2F21),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Widget _buildLoadError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: darkBrown),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _loadChats,
            child: const Text('COBA LAGI'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: butterBg,
      appBar: AppBar(
        backgroundColor: darkBrown,
        foregroundColor: marigoldYellow,
        elevation: 0,
        title: Text(
          'Chat: ${widget.item.title}',
          style: const TextStyle(fontFamily: 'Anton', fontSize: 18),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadChats,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isSeller && _threads.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: DropdownButtonFormField<String>(
                value: _selectedPeerId,
                decoration: const InputDecoration(
                  labelText: 'Pilih pembeli',
                  filled: true,
                  fillColor: creamInput,
                  border: OutlineInputBorder(),
                ),
                items: _threads
                    .map(
                      (thread) => DropdownMenuItem(
                        value: thread.buyerId,
                        child: Text('@${thread.buyerUsername}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null && value != _selectedPeerId) {
                    _loadChats(peerId: value);
                  }
                },
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: primaryRust))
                : _loadError != null
                    ? _buildLoadError()
                    : _isSeller && _threads.isEmpty
                        ? Center(
                            child: Text(
                              _chatInfo ?? 'Belum ada pembeli yang menghubungi untuk barang ini.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: darkBrown),
                            ),
                          )
                : _messages.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada pesan. Mulai percakapan dengan penjual!',
                          style: TextStyle(color: darkBrown, fontWeight: FontWeight.w600),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: _messages.length,
                        itemBuilder: (ctx, i) {
                          final msg = _messages[i];
                          final sender = msg['sender']?.toString() ??
                              msg['sender_username']?.toString() ??
                              'Pengguna';
                          final body = msg['message']?.toString() ??
                              msg['content']?.toString() ??
                              '';
                          final isMe = msg['is_me'] == true || msg['is_sender'] == true;
                          return Align(
                            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.of(context).size.width * 0.75,
                              ),
                              decoration: BoxDecoration(
                                color: isMe ? primaryRust : creamInput,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: darkBrown, width: 1.5),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sender,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: isMe ? marigoldYellow : primaryRust,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    body,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isMe ? Colors.white : darkBrown,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          if (_isSeller && _threads.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: creamInput,
                border: Border(top: BorderSide(color: darkBrown, width: 2)),
              ),
              child: const Text(
                'Kotak pesan akan aktif setelah ada pembeli yang menghubungi.',
                textAlign: TextAlign.center,
                style: TextStyle(color: darkBrown, fontSize: 12),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
              decoration: const BoxDecoration(
                color: creamInput,
                border: Border(top: BorderSide(color: darkBrown, width: 2)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      decoration: InputDecoration(
                        hintText: _isSeller ? 'Tulis pesan ke pembeli...' : 'Tulis pesan untuk penjual...',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(color: darkBrown, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: primaryRust,
                      foregroundColor: Colors.white,
                    ),
                    icon: _isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                    onPressed: _isSending || (_isSeller && _selectedPeerId == null) ? null : _sendMessage,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
