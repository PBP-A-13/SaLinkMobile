import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String baseUrl =
      'https://muhammad-hasbi52-salink.pws.cs.ui.ac.id';

  static const String tokenKey = 'auth_token';

  // Mengambil token yang tersimpan
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(tokenKey);
  }

  // Menyimpan token
  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(tokenKey, token);
  }

  // Menghapus token
  Future<void> _removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(tokenKey);
  }

  // Login
  Future<Map<String, dynamic>> login(
    String username,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/auth/login/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      await _saveToken(data['token']);
      return {
        'success': true,
        'data': data,
      };
    }

    return {
      'success': false,
      'data': data,
    };
  }


  // Register
  Future<Map<String, dynamic>> register(
    Map<String, dynamic> userData,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/auth/register/'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode(userData),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return {
        'success': true,
        'data': data,
        'errors': <String, List<String>>{},
      };
    }

    final Map<String, List<String>> errors = {};

    if (data is Map<String, dynamic>) {
      // Error validasi username dan email
      for (final field in ['username', 'email', 'password']) {
        final messages = data[field];

        if (messages is List) {
          errors[field] = messages
              .map((message) => message.toString())
              .toList();
        }
      }

      // Django mengembalikan error validasi password
      // tertentu melalui non_field_errors.
      final generalErrors = data['non_field_errors'];

      if (generalErrors is List) {
        errors.putIfAbsent('password', () => []);
        errors['password']!.addAll(
          generalErrors.map((message) => message.toString()),
        );
      }
    }

    return {
      'success': false,
      'data': data,
      'errors': errors,
    };
  }


  // Mengambil profil pengguna
  Future<Map<String, dynamic>> getProfile() async {
    final token = await getToken();

    if (token == null) {
      throw Exception('Token tidak ditemukan. Silakan login kembali.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/v1/auth/profile/'),
      headers: {
        'Authorization': 'Token $token',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(data['detail'] ?? 'Gagal mengambil profil.');
  }

  // Memperbarui profil pengguna, termasuk avatar
  Future<Map<String, dynamic>> updateProfile({
    required String username,
    required String email,
    required String firstName,
    required String lastName,
    XFile? avatar,
  }) async {
    final token = await getToken();

    if (token == null) {
      throw Exception('Token tidak ditemukan. Silakan login kembali.');
    }

    final request = http.MultipartRequest(
      'PATCH',
      Uri.parse('$baseUrl/api/v1/auth/profile/'),
    );

    request.headers['Authorization'] = 'Token $token';

    request.fields.addAll({
      'username': username,
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
    });

    // Tambahkan avatar jika pengguna memilih gambar baru
    if (avatar != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'avatar',
          await avatar.readAsBytes(),
          filename: avatar.name,
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final data = jsonDecode(response.body);

    return {
      'success': response.statusCode == 200,
      'data': data,
    };
  }

  // Menghapus akun pengguna
  Future<Map<String, dynamic>> deleteAccount() async {
    final token = await getToken();

    if (token == null) {
      throw Exception('Token tidak ditemukan. Silakan login kembali.');
    }

    final response = await http.delete(
      Uri.parse('$baseUrl/api/v1/auth/delete-account/'),
      headers: {
        'Authorization': 'Token $token',
        'Accept': 'application/json',
      },
    );

    // Periksa apakah respons berupa JSON
    Map<String, dynamic> data;

    try {
      final decoded = jsonDecode(response.body);
      data = decoded is Map<String, dynamic>
          ? decoded
          : {'message': decoded.toString()};
    } catch (_) {
      throw Exception(
        'Server mengembalikan respons yang tidak valid. '
        'HTTP ${response.statusCode}: ${response.body.substring(0, response.body.length > 200 ? 200 : response.body.length)}',
      );
    }

    if (response.statusCode == 200) {
      await _removeToken();

      return {
        'success': true,
        'data': data,
      };
    }

    return {
      'success': false,
      'data': data,
    };
  }

  // Logout
  Future<void> logout() async {
    final token = await getToken();

    if (token != null) {
      await http.post(
        Uri.parse('$baseUrl/api/v1/auth/logout/'),
        headers: {
          'Authorization': 'Token $token',
        },
      );
    }

    await _removeToken();
  }
}
