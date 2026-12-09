import 'package:flutter/foundation.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:salink_mobile/models/borrow_item.dart';
import 'package:salink_mobile/services/auth_service.dart';

class PinjamAuthException implements Exception {
  final String message;
  PinjamAuthException([
    this.message = 'Sesi login tidak valid. Silakan login lagi.',
  ]);
  @override
  String toString() => message;
}

class SalingPinjamService {
  static const String baseUrl =
      'https://muhammad-hasbi52-salink.pws.cs.ui.ac.id/saling-pinjam';

  final AuthService _authService = AuthService();

  Future<bool> isLoggedIn() async {
    final token = await _authService.getToken();
    return token != null && token.isNotEmpty;
  }

  Future<Map<String, String>> _headers({bool json = false}) async {
    final token = await _authService.getToken();
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Token $token',
    };
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return {};
  }

  /// POST JSON, hasilnya dibungkus {success, data, message, errors}.
  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> payload, {
    required Set<int> okCodes,
    required String fallbackMessage,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl$path'),
        headers: await _headers(json: true),
        body: jsonEncode(payload),
      );
      final body = _decode(response);
      if (okCodes.contains(response.statusCode)) {
        return {
          'success': true,
          'data': body['data'],
          'message': body['message'],
        };
      }
      final raw = utf8.decode(response.bodyBytes, allowMalformed: true);
      debugPrint(
        '[SalingPinjam] POST $path -> ${response.statusCode}: '
        '${raw.length > 300 ? raw.substring(0, 300) : raw}',
      );
      return {
        'success': false,
        'message':
            body['message'] ?? '$fallbackMessage (HTTP ${response.statusCode})',
        'errors': body['errors'],
      };
    } catch (_) {
      return {'success': false, 'message': 'Tidak bisa terhubung ke server.'};
    }
  }

  /// Daftar semua barang pinjaman (bisa filter q & category)
  Future<List<BorrowItem>> fetchItems({
    String query = '',
    String category = '',
    DateTime? selectedDate,
  }) async {
    final queryParams = <String, String>{};
    if (query.isNotEmpty) queryParams['q'] = query;
    if (category.isNotEmpty) queryParams['category'] = category;
    if (selectedDate != null) {
      final date = selectedDate;
      queryParams['date'] =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    }

    final uri = Uri.parse('$baseUrl/api/items/')
        .replace(queryParameters: queryParams.isEmpty ? null : queryParams);

    final response = await http.get(uri, headers: await _headers());
    if (response.statusCode == 200) {
      final body = _decode(response);
      final List<dynamic> data = body['data'] ?? [];
      return data.map((json) => BorrowItem.fromJson(json)).toList();
    }
    throw Exception(
      'Gagal memuat barang pinjaman: HTTP ${response.statusCode}',
    );
  }

  /// Detail satu barang
  Future<BorrowItem> fetchItemDetail(String id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/items/$id/'),
      headers: await _headers(),
    );
    if (response.statusCode == 200) {
      return BorrowItem.fromJson(_decode(response)['data']);
    }
    throw Exception('Gagal memuat detail barang: HTTP ${response.statusCode}');
  }

  Future<List<DateTime>> fetchAvailableEndDates(
    String id,
    DateTime startDate,
  ) async {
    final date = startDate;
    final start =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final response = await http.get(
      Uri.parse('$baseUrl/api/items/$id/')
          .replace(queryParameters: {'start_date': start}),
      headers: await _headers(),
    );
    if (response.statusCode != 200) {
      throw Exception(
        'Gagal memuat tanggal pengembalian: HTTP ${response.statusCode}',
      );
    }
    final rawOptions = _decode(response)['data']?['end_date_options'];
    if (rawOptions is! List) {
      throw const FormatException(
        'Respons tanggal pengembalian tidak valid.',
      );
    }
    return rawOptions
        .whereType<Map<String, dynamic>>()
        .map((option) => DateTime.parse(option['value'].toString()))
        .toList();
  }

  /// Pinjamkan barang baru
  Future<Map<String, dynamic>> createItem(Map<String, dynamic> payload) {
    return _post(
      '/api/items/',
      payload,
      okCodes: {201},
      fallbackMessage: 'Gagal menambahkan barang pinjaman.',
    );
  }

  /// Edit barang milik sendiri
  Future<Map<String, dynamic>> updateItem(
    String id,
    Map<String, dynamic> payload,
  ) {
    return _post(
      '/api/items/$id/update/',
      payload,
      okCodes: {200},
      fallbackMessage: 'Gagal mengedit barang pinjaman.',
    );
  }

  /// Hapus barang milik sendiri
  Future<Map<String, dynamic>> deleteItem(String id) {
    return _post(
      '/api/items/$id/delete/',
      {},
      okCodes: {200},
      fallbackMessage: 'Gagal menghapus barang.',
    );
  }

  /// Ajukan pinjaman barang
  Future<Map<String, dynamic>> requestBorrow({
    required String itemId,
    required DateTime startDate,
    required DateTime endDate,
    String notes = '',
  }) {
    String ymd(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return _post(
      '/api/items/$itemId/request/',
      {'start_date': ymd(startDate), 'end_date': ymd(endDate), 'notes': notes},
      okCodes: {201},
      fallbackMessage: 'Gagal mengajukan pinjaman.',
    );
  }

  /// Pinjaman saya: sebagai peminjam, sebagai pemilik, dan barang saya
  Future<Map<String, dynamic>> fetchMyBorrows() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/my-borrows/'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final data = (_decode(response)['data'] as Map<String, dynamic>?) ?? {};

      final asBorrowerList = (data['as_borrower'] as List<dynamic>? ?? [])
          .map((json) => ActiveBorrowSlot.fromJson(json))
          .toList();
      final asOwnerList = (data['as_owner'] as List<dynamic>? ?? [])
          .map((json) => ActiveBorrowSlot.fromJson(json))
          .toList();
      final myItemsList = (data['my_items'] as List<dynamic>? ?? [])
          .map((json) => BorrowItem.fromJson(json))
          .toList();

      return {
        'as_borrower': asBorrowerList,
        'as_owner': asOwnerList,
        'my_items': myItemsList,
        'active_count': data['active_count'] ?? 0,
        'max_active': data['max_active'] ?? 2,
      };
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw PinjamAuthException();
    }
    throw Exception('Gagal memuat pinjaman saya: HTTP ${response.statusCode}');
  }

  /// Pemilik menyetujui / menolak pengajuan. [status] = 'APPROVED' atau 'REJECTED'
  Future<Map<String, dynamic>> updateRequestStatus(
    String requestId,
    String status,
  ) {
    return _post(
      '/api/requests/$requestId/status/',
      {'status': status},
      okCodes: {200},
      fallbackMessage: 'Gagal memperbarui status pengajuan.',
    );
  }

  /// Konfirmasi serah-terima awal (dua arah)
  Future<Map<String, dynamic>> confirmHandover(String requestId) {
    return _post(
      '/api/requests/$requestId/confirm-handover/',
      {},
      okCodes: {200},
      fallbackMessage: 'Gagal konfirmasi serah-terima.',
    );
  }

  /// Konfirmasi pengembalian (dua arah)
  Future<Map<String, dynamic>> confirmReturn(String requestId) {
    return _post(
      '/api/requests/$requestId/confirm-return/',
      {},
      okCodes: {200},
      fallbackMessage: 'Gagal konfirmasi pengembalian.',
    );
  }

  /// Peminjam membatalkan pengajuannya
  Future<Map<String, dynamic>> cancelRequest(String requestId) {
    return _post(
      '/api/requests/$requestId/cancel/',
      {},
      okCodes: {200},
      fallbackMessage: 'Gagal membatalkan pengajuan.',
    );
  }
}
