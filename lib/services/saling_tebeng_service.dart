import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:salink_mobile/services/auth_service.dart';

class SalingTebengService {
  static const String baseUrl =
      'https://muhammad-hasbi52-salink.pws.cs.ui.ac.id/saling-tebeng';

  final AuthService _authService = AuthService();

  Future<Map<String, String>> _headers({bool json = false}) async {
    final token = await _authService.getToken();
    return {
      'Accept': 'application/json, text/html',
      if (json) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Token $token',
    };
  }

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    return Uri.parse('$baseUrl/$path').replace(
      queryParameters: queryParameters == null || queryParameters.isEmpty
          ? null
          : queryParameters,
    );
  }

  String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _encodeForm(Map<String, dynamic> fields) {
    final values = <String>[];
    for (final entry in fields.entries) {
      final fieldValues = entry.value is Iterable
          ? entry.value as Iterable
          : [entry.value];
      for (final value in fieldValues) {
        if (value != null) {
          values.add(
            '${Uri.encodeQueryComponent(entry.key)}='
            '${Uri.encodeQueryComponent(value.toString())}',
          );
        }
      }
    }
    return values.join('&');
  }

  Future<http.Response> _postForm(Uri uri, Map<String, dynamic> fields) async {
    final request = http.Request('POST', uri)
      ..followRedirects = false
      ..headers.addAll(await _headers())
      ..headers['Content-Type'] = 'application/x-www-form-urlencoded'
      ..body = _encodeForm(fields);
    final client = http.Client();
    try {
      return await http.Response.fromStream(await client.send(request));
    } finally {
      client.close();
    }
  }

  /// Mengambil halaman daftar tebengan beserta filter pencarian Django.
  ///
  /// View Django merender HTML, sehingga response dikembalikan apa adanya.
  Future<http.Response> fetchRides({
    String origin = '',
    String destination = '',
    String time = '',
    DateTime? date,
  }) async {
    final queryParameters = <String, String>{
      if (origin.isNotEmpty) 'asal': origin,
      if (destination.isNotEmpty) 'tujuan': destination,
      if (time.isNotEmpty) 'jam': time,
      if (date != null) 'tanggal': _date(date),
    };
    return http.get(
      _uri('nebeng/', queryParameters),
      headers: await _headers(),
    );
  }

  /// Membuat tawaran dan jadwal sesuai field `tawarkan_tebengan` di Django.
  Future<http.Response> offerRide({
    required String vehicleType,
    required int capacity,
    required List<Map<String, String>> schedules,
  }) async {
    return _postForm(_uri('nebeng/tawarkan/'), {
      'vehicle_type': vehicleType,
      'capacity': capacity,
      'slot_date[]': schedules.map((schedule) => schedule['date']).toList(),
      'slot_origin[]': schedules.map((schedule) => schedule['origin']).toList(),
      'slot_destination[]': schedules
          .map((schedule) => schedule['destination'])
          .toList(),
      'slot_time[]': schedules.map((schedule) => schedule['time']).toList(),
    });
  }

  /// Membatalkan jadwal yang ditawarkan pengguna.
  Future<http.Response> cancelSchedule(String scheduleId) async {
    return http.post(
      _uri('nebeng/jadwal/$scheduleId/batal/'),
      headers: await _headers(),
    );
  }

  /// Bergabung ke jadwal dengan tanggal perjalanan dan jumlah kursi.
  Future<http.Response> joinRide({
    required String scheduleId,
    required DateTime rideDate,
    int seats = 1,
  }) async {
    return http.post(
      _uri('nebeng/jadwal/$scheduleId/gabung/'),
      headers: {
        ...await _headers(),
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: _encodeForm({'ride_date': _date(rideDate), 'seats': seats}),
    );
  }

  /// Mengambil halaman percakapan yang tersedia untuk pengguna.
  Future<http.Response> fetchRideMessages() async {
    return http.get(_uri('nebeng/pesan/'), headers: await _headers());
  }

  Uri _chatUri(String scheduleId, {String? peerId}) {
    return _uri('nebeng/jadwal/$scheduleId/chat/pesan/', {'peer': ?peerId});
  }

  /// Mengambil pesan chat. Endpoint ini mengembalikan JSON dari Django.
  Future<Map<String, dynamic>> fetchChatMessages(
    String scheduleId, {
    String? peerId,
  }) async {
    final response = await http.get(
      _chatUri(scheduleId, peerId: peerId),
      headers: await _headers(),
    );
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode == 200) {
      return data as Map<String, dynamic>;
    }
    throw Exception(
      (data as Map<String, dynamic>)['error'] ??
          'Gagal memuat pesan: HTTP ${response.statusCode}',
    );
  }

  /// Mengirim pesan chat ke endpoint JSON Django.
  Future<Map<String, dynamic>> sendChatMessage({
    required String scheduleId,
    required String message,
    String? peerId,
  }) async {
    final response = await http.post(
      _chatUri(scheduleId, peerId: peerId),
      headers: await _headers(json: true),
      body: jsonEncode({'message': message}),
    );
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode == 200) {
      return data as Map<String, dynamic>;
    }
    throw Exception(
      (data as Map<String, dynamic>)['error'] ??
          'Gagal mengirim pesan: HTTP ${response.statusCode}',
    );
  }

  /// Bergabung ke jadwal dari percakapan.
  Future<http.Response> joinRideFromChat({
    required String scheduleId,
    required DateTime rideDate,
    int seats = 1,
  }) async {
    return http.post(
      _uri('nebeng/jadwal/$scheduleId/chat/gabung/'),
      headers: {
        ...await _headers(),
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: _encodeForm({'ride_date': _date(rideDate), 'seats': seats}),
    );
  }

  /// Mengambil halaman daftar booking milik pengguna, opsional berdasarkan status.
  Future<http.Response> fetchMyBookings({String status = ''}) async {
    return http.get(
      _uri('nebeng/saya/', {if (status.isNotEmpty) 'status': status}),
      headers: await _headers(),
    );
  }

  /// Membatalkan booking milik pengguna.
  Future<http.Response> cancelBooking(String bookingId) async {
    return http.post(
      _uri('nebeng/booking/$bookingId/batal/'),
      headers: await _headers(),
    );
  }
}
