import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:salink_mobile/models/item_listing.dart';
import 'package:salink_mobile/services/auth_service.dart';

class SalingBeliService {
  static const String baseUrl =
      'https://muhammad-hasbi52-salink.pws.cs.ui.ac.id/saling-beli';

  final AuthService _authService = AuthService();

  Map<String, dynamic> _safeJsonDecode(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'data': decoded};
    } catch (_) {
      return {'error': 'Respons server tidak valid (HTTP $statusCode).'};
    }
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map<String, dynamic>) return decoded;
    throw const FormatException('Respons server bukan objek JSON.');
  }

  /// Mengambil daftar semua barang aktif dari API Saling Beli
  Future<List<ItemListing>> fetchListings() async {
    final response = await http.get(
      Uri.parse('$baseUrl/json/'),
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((json) => ItemListing.fromJson(json)).toList();
    } else {
      throw Exception('Gagal memuat barang: HTTP ${response.statusCode}');
    }
  }

  Future<SalingBeliActivity> fetchMyActivity() async {
    final token = await _authService.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Silakan login untuk melihat riwayat Saling Beli.');
    }
    final response = await http.get(
      Uri.parse('$baseUrl/api/my-activity/'),
      headers: {'Accept': 'application/json', 'Authorization': 'Token $token'},
    );
    final data = _safeJsonDecode(
      utf8.decode(response.bodyBytes),
      response.statusCode,
    );
    if (response.statusCode == 200) {
      if (data['orders'] is! List || data['chats'] is! List) {
        throw const FormatException('Respons riwayat Saling Beli tidak valid.');
      }
      return SalingBeliActivity.fromJson(data);
    }
    if (response.statusCode == 404) {
      throw Exception(
        'API riwayat belum tersedia pada server ini. Perbarui backend Saling Beli.',
      );
    }
    throw Exception(
      data['error']?.toString() ?? 'Gagal memuat riwayat Saling Beli.',
    );
  }

  /// Mengambil detail satu barang
  Future<ItemListing> fetchListingDetail(String id) async {
    final token = await _authService.getToken();
    final response = await http.get(
      Uri.parse('$baseUrl/$id/'),
      headers: {
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
      },
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(
        utf8.decode(response.bodyBytes),
      );
      return ItemListing.fromJson(data);
    } else {
      throw Exception(
        'Gagal memuat detail barang: HTTP ${response.statusCode}',
      );
    }
  }

  /// Menambah barang jualan / hibah baru
  Future<Map<String, dynamic>> createListing(
    Map<String, dynamic> payload,
  ) async {
    final token = await _authService.getToken();

    final response = await http.post(
      Uri.parse('$baseUrl/create/'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
      body: jsonEncode(payload),
    );

    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode == 201) {
      return {'success': true, 'data': data};
    } else {
      return {
        'success': false,
        'message':
            data['error'] ??
            data['errors']?.toString() ??
            'Gagal membuat barang.',
      };
    }
  }

  /// Mengedit data barang
  Future<Map<String, dynamic>> updateListing(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final token = await _authService.getToken();

    final response = await http.patch(
      Uri.parse('$baseUrl/$id/update/'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
      body: jsonEncode(payload),
    );

    final data = _safeJsonDecode(
      utf8.decode(response.bodyBytes),
      response.statusCode,
    );
    if (response.statusCode == 200) {
      return {'success': true, 'data': data};
    } else {
      return {
        'success': false,
        'message':
            data['error'] ??
            data['errors']?.toString() ??
            'Gagal mengedit barang.',
      };
    }
  }

  /// Menghapus barang
  Future<bool> deleteListing(String id) async {
    final token = await _authService.getToken();

    final response = await http.delete(
      Uri.parse('$baseUrl/$id/delete/'),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
    );

    return response.statusCode == 204;
  }

  /// Membuat pesanan langsung (Buy Now / Klaim Hibah)
  Future<Map<String, dynamic>> createOrder(String listingId) async {
    final token = await _authService.getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/detail/$listingId/order/'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
      body: jsonEncode({}),
    );

    final data = _safeJsonDecode(
      utf8.decode(response.bodyBytes),
      response.statusCode,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return {
        'success': true,
        'message': data['message'] ?? 'Pesanan berhasil dibuat!',
        'data': data,
      };
    }
    return {
      'success': false,
      'message': data['error'] ?? data['message'] ?? 'Gagal membuat pesanan.',
    };
  }

  /// Mengajukan penawaran harga (Nego)
  Future<Map<String, dynamic>> makeOffer(
    String listingId,
    int offerPrice, {
    String message = '',
  }) async {
    final token = await _authService.getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/detail/$listingId/offer/'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
      body: jsonEncode({'offered_price': offerPrice, 'note': message}),
    );

    final data = _safeJsonDecode(
      utf8.decode(response.bodyBytes),
      response.statusCode,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return {
        'success': true,
        'message': data['message'] ?? 'Penawaran harga berhasil dikirim!',
        'data': data,
      };
    }
    return {
      'success': false,
      'message':
          data['error'] ?? data['message'] ?? 'Gagal mengirim penawaran.',
    };
  }

  Future<Map<String, dynamic>> respondToOffer(
    String offerId,
    String action,
  ) async {
    final token = await _authService.getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/offer/$offerId/respond/'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
      body: jsonEncode({'action': action}),
    );
    final data = _decodeObject(response);
    if (response.statusCode == 200) {
      return {
        'success': data['success'] == true,
        'message': data['message'] ?? 'Penawaran diperbarui.',
        'data': data,
      };
    }
    return {
      'success': false,
      'message': data['error'] ?? 'Gagal merespons penawaran.',
    };
  }

  /// Mengambil riwayat chat untuk satu barang
  Future<ItemChatData> fetchItemChats(
    String listingId, {
    String? peerId,
  }) async {
    final token = await _authService.getToken();
    final uri = Uri.parse('$baseUrl/detail/$listingId/chats/')
        .replace(queryParameters: peerId == null ? null : {'peer': peerId});
    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
    );

    if (response.statusCode == 200) {
      final decoded = _decodeObject(response);
      final chats =
          decoded['chats'] ?? decoded['messages'] ?? decoded['data'] ?? [];
      final threads = decoded['threads'] ?? [];
      final peer = decoded['peer'];
      return ItemChatData(
        messages: chats is List
            ? chats
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
            : const [],
        threads: threads is List
            ? threads
                  .whereType<Map>()
                  .map(
                    (e) =>
                        ItemChatThread.fromJson(Map<String, dynamic>.from(e)),
                  )
                  .toList()
            : const [],
        peerId: peer is Map ? peer['id']?.toString() : null,
        peerUsername: peer is Map ? peer['username']?.toString() : null,
        isSeller: decoded['is_seller'] == true,
        error: decoded['error']?.toString(),
      );
    }
    throw Exception('Gagal memuat chat: HTTP ${response.statusCode}');
  }

  /// Mengirim pesan chat baru ke penjual/pembeli
  Future<Map<String, dynamic>> sendItemChat(
    String listingId,
    String message, {
    String? peerId,
  }) async {
    final token = await _authService.getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/detail/$listingId/chats/'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
      body: jsonEncode({'message': message, 'peer': ?peerId}),
    );

    final data = _decodeObject(response);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return {'success': true, 'data': data};
    }
    return {
      'success': false,
      'message': data['error'] ?? data['message'] ?? 'Gagal mengirim pesan.',
    };
  }

  /// Memperbarui tahapan transaksi COD 2-arah
  Future<Map<String, dynamic>> updateOrderStage(
    String orderId,
    String stage, {
    String note = '',
    String codMeetingTime = '',
  }) async {
    final token = await _authService.getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/order/$orderId/update-stage/'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      },
      body: jsonEncode({
        'stage': stage,
        if (note.isNotEmpty) 'note': note,
        if (codMeetingTime.isNotEmpty) 'cod_meeting_time': codMeetingTime,
      }),
    );

    final data = _safeJsonDecode(
      utf8.decode(response.bodyBytes),
      response.statusCode,
    );
    if (response.statusCode == 200) {
      return {
        'success': true,
        'message': data['message'] ?? 'Tahap transaksi diperbarui.',
        'data': data,
      };
    }
    return {
      'success': false,
      'message':
          data['error'] ??
          data['message'] ??
          'Gagal memperbarui tahap transaksi.',
    };
  }
}

class ItemChatThread {
  final String buyerId;
  final String buyerUsername;
  final String lastMessage;

  const ItemChatThread({
    required this.buyerId,
    required this.buyerUsername,
    required this.lastMessage,
  });

  factory ItemChatThread.fromJson(Map<String, dynamic> json) => ItemChatThread(
    buyerId: json['buyer_id']?.toString() ?? '',
    buyerUsername: json['buyer']?.toString() ?? '',
    lastMessage: json['last_message']?.toString() ?? '',
  );
}

class ItemChatData {
  final List<Map<String, dynamic>> messages;
  final List<ItemChatThread> threads;
  final String? peerId;
  final String? peerUsername;
  final bool isSeller;
  final String? error;

  const ItemChatData({
    required this.messages,
    required this.threads,
    this.peerId,
    this.peerUsername,
    required this.isSeller,
    this.error,
  });
}
