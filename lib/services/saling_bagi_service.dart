import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:salink_mobile/models/makanan.dart';
import 'package:salink_mobile/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef JsonMap = Map<String, dynamic>;
typedef StringMap = Map<String, String>;
typedef MakananList = List<Makanan>;
typedef JanjiTemuList = List<JanjiTemu>;

class SalingBagiService {
  static const String baseUrl =
      'https://muhammad-hasbi52-salink.pws.cs.ui.ac.id/api/saling-bagi';

  final AuthService _authService = AuthService();

  Future<StringMap> _headers({bool json = false}) async {
    final token = await _authService.getToken();
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  Future<bool> isLoggedIn() async {
    final token = await _authService.getToken();
    return token != null && token.isNotEmpty;
  }

  Future<String?> getCurrentUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('username') ?? prefs.getString('user_username');
  }

  List<dynamic> _extractList(dynamic decoded) {
    if (decoded is List<dynamic>) return decoded;
    if (decoded is JsonMap && decoded['results'] is List) {
      return decoded['results'] as List<dynamic>;
    }
    return const [];
  }

  String _extractError(http.Response response, String fallback) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is JsonMap) {
        if (decoded['detail'] != null) return decoded['detail'].toString();
        if (decoded['error'] != null) return decoded['error'].toString();
        return decoded.entries
            .map((e) => '${e.key}: ${e.value}')
            .join('\n');
      }
    } catch (_) {}
    return '$fallback (HTTP ${response.statusCode})';
  }

  /// GET daftar makanan tersedia (mendukung filter lokasi & search)
  Future<MakananList> fetchMakanan({
    String lokasi = 'semua',
    String search = '',
  }) async {
    final queryParams = StringMap();
    if (lokasi.isNotEmpty && lokasi != 'semua') {
      queryParams['lokasi'] = lokasi;
    }
    if (search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    final uri = Uri.parse('$baseUrl/makanan/').replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );

    final response = await http.get(uri, headers: await _headers());
    if (response.statusCode == 200) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return _extractList(decoded)
          .map((item) => Makanan.fromJson(item as JsonMap))
          .toList();
    }
    throw Exception(_extractError(response, 'Gagal memuat daftar makanan'));
  }

  /// POST tambah makanan baru (butuh login)
  Future<JsonMap> createMakanan(JsonMap payload) async {
    final response = await http.post(
      Uri.parse('$baseUrl/makanan/'),
      headers: await _headers(json: true),
      body: jsonEncode(payload),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as JsonMap;
      return {'success': true, 'data': Makanan.fromJson(data)};
    }
    return {
      'success': false,
      'statusCode': response.statusCode,
      'message': _extractError(response, 'Gagal membagikan makanan'),
    };
  }

  /// PATCH edit makanan (butuh login)
  Future<JsonMap> updateMakanan(int id, JsonMap payload) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/makanan/$id/'),
      headers: await _headers(json: true),
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as JsonMap;
      return {'success': true, 'data': Makanan.fromJson(data)};
    }
    return {
      'success': false,
      'statusCode': response.statusCode,
      'message': _extractError(response, 'Gagal memperbarui makanan'),
    };
  }

  /// DELETE hapus makanan (butuh login)
  Future<JsonMap> deleteMakanan(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/makanan/$id/'),
      headers: await _headers(),
    );

    if (response.statusCode == 204 || response.statusCode == 200) {
      return {'success': true};
    }
    return {
      'success': false,
      'message': _extractError(response, 'Gagal menghapus makanan'),
    };
  }

  /// GET daftar janji temu milik pengguna (sebagai pengambil maupun pemberi)
  Future<JanjiTemuList> fetchJanjiTemu() async {
    final response = await http.get(
      Uri.parse('$baseUrl/janji-temu/'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return _extractList(decoded)
          .map((item) => JanjiTemu.fromJson(item as JsonMap))
          .toList();
    }
    throw Exception(_extractError(response, 'Gagal memuat janji temu'));
  }

  /// POST ajukan janji temu untuk suatu makanan
  Future<JsonMap> createJanjiTemu({
    required int makananId,
    required DateTime waktuJanji,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/janji-temu/'),
      headers: await _headers(json: true),
      body: jsonEncode({
        'makanan': makananId,
        'waktu_janji': waktuJanji.toUtc().toIso8601String(),
      }),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as JsonMap;
      return {'success': true, 'data': JanjiTemu.fromJson(data)};
    }
    return {
      'success': false,
      'statusCode': response.statusCode,
      'message': _extractError(
        response,
        'Gagal mengajukan janji temu (mungkin sudah ada janji aktif)',
      ),
    };
  }

  /// PATCH ubah status janji temu (APPROVED / REJECTED / COMPLETED)
  Future<JsonMap> updateStatusJanjiTemu({
    required int janjiId,
    required String status,
    int? makananIdToClose,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/janji-temu/$janjiId/'),
      headers: await _headers(json: true),
      body: jsonEncode({'status': status}),
    );

    if (response.statusCode == 200) {
      if (status == 'COMPLETED' && makananIdToClose != null) {
        await updateMakanan(makananIdToClose, {'is_available': false});
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as JsonMap;
      return {'success': true, 'data': JanjiTemu.fromJson(data)};
    }
    return {
      'success': false,
      'message': _extractError(response, 'Gagal memperbarui status janji temu'),
    };
  }

  /// DELETE batalkan janji temu
  Future<JsonMap> deleteJanjiTemu(int janjiId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/janji-temu/$janjiId/'),
      headers: await _headers(),
    );

    if (response.statusCode == 204 || response.statusCode == 200) {
      return {'success': true};
    }
    return {
      'success': false,
      'message': _extractError(response, 'Gagal membatalkan janji temu'),
    };
  }
}