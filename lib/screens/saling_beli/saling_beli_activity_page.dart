import 'package:flutter/material.dart';
import 'package:salink_mobile/models/item_listing.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_chat_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_detail_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_theme.dart';
import 'package:salink_mobile/services/saling_beli_service.dart';

class SalingBeliActivityPage extends StatefulWidget {
  const SalingBeliActivityPage({super.key});

  @override
  State<SalingBeliActivityPage> createState() => _SalingBeliActivityPageState();
}

class _SalingBeliActivityPageState extends State<SalingBeliActivityPage> {
  static const darkBrown = Color(0xFF4D2A00);
  static const primaryRust = Color(0xFFCC6F00);
  static const marigoldYellow = Color(0xFFF2A900);
  static const butterBg = Color(0xFFF9E6A8);
  static const creamInput = Color(0xFFFFF6DC);

  final SalingBeliService _service = SalingBeliService();
  late Future<SalingBeliActivity> _activityFuture;

  @override
  void initState() {
    super.initState();
    _activityFuture = _service.fetchMyActivity();
  }

  Future<void> _refresh() async {
    final future = _service.fetchMyActivity();
    setState(() => _activityFuture = future);
    try {
      await future;
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat ulang riwayat: $error')),
      );
    }
  }

  Future<void> _openOrder(ItemOrderHistory history) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SalingBeliDetailPage(initialItem: history.item),
      ),
    );
    if (mounted) await _refresh();
  }

  Future<void> _openChat(
    ItemListing item, {
    String? peerId,
  }) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SalingBeliChatPage(
          item: item,
          initialPeerId: peerId,
        ),
      ),
    );
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: butterBg,
        appBar: AppBar(
          backgroundColor: darkBrown,
          foregroundColor: marigoldYellow,
          title: const Text(
            'Riwayat Saling Beli',
            style: TextStyle(fontFamily: 'Anton', fontSize: 20),
          ),
          actions: [
            IconButton(
              tooltip: 'Segarkan riwayat',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: const TabBar(
            indicatorColor: marigoldYellow,
            labelColor: marigoldYellow,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(icon: Icon(Icons.receipt_long), text: 'Pesanan'),
              Tab(icon: Icon(Icons.chat_bubble_outline), text: 'Chat'),
            ],
          ),
        ),
        body: FutureBuilder<SalingBeliActivity>(
          future: _activityFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: primaryRust),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Riwayat tidak bisa dimuat.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: darkBrown),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _refresh,
                        child: const Text('COBA LAGI'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final activity = snapshot.data!;
            return TabBarView(
              children: [
                _buildOrders(activity.orders),
                _buildChats(activity.chats),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrders(List<ItemOrderHistory> orders) {
    if (orders.isEmpty) {
      return _buildEmptyState(
        Icons.receipt_long_outlined,
        'Belum ada riwayat pesanan.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final history = orders[index];
        final order = history.order;
        return Card(
          color: creamInput,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: darkBrown, width: 1.5),
          ),
          child: ListTile(
            onTap: () => _openOrder(history),
            title: Text(
              history.item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: darkBrown,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              '${history.isBuyer ? 'Pembelian' : 'Penjualan'} · '
              '${order.stageDisplay}\n'
              '${formatRupiah(num.tryParse(order.agreedPrice) ?? 0)}',
              style: const TextStyle(color: darkBrown, height: 1.5),
            ),
            isThreeLine: true,
            trailing: IconButton(
              tooltip: history.isBuyer ? 'Chat penjual' : 'Chat pembeli',
              onPressed: () => _openChat(
                history.item,
                peerId: history.isBuyer
                    ? null
                    : order.buyerId?.toString(),
              ),
              icon: const Icon(Icons.chat_bubble_outline, color: primaryRust),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChats(List<ItemChatHistory> chats) {
    if (chats.isEmpty) {
      return _buildEmptyState(
        Icons.chat_bubble_outline,
        'Belum ada percakapan Saling Beli.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: chats.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final chat = chats[index];
        return Card(
          color: creamInput,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: darkBrown, width: 1.5),
          ),
          child: ListTile(
            onTap: () => _openChat(chat.item, peerId: chat.peerId),
            leading: const CircleAvatar(
              backgroundColor: darkBrown,
              child: Icon(Icons.chat, color: marigoldYellow),
            ),
            title: Text(
              chat.item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: darkBrown,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              '@${chat.peerUsername} · '
              '${chat.lastMessage.isEmpty ? 'Belum ada pesan' : chat.lastMessage}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: darkBrown),
            ),
            trailing: const Icon(Icons.chevron_right, color: primaryRust),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(IconData icon, String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.55,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 48, color: darkBrown),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: darkBrown),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
