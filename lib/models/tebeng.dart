import 'dart:convert';

/// Mengubah JSON array string menjadi list [RideSchedule].
List<RideSchedule> rideScheduleFromJson(String str) => List<RideSchedule>.from(
      (json.decode(str) as List<dynamic>).map(
        (x) => RideSchedule.fromJson(x as Map<String, dynamic>),
      ),
    );

/// Mengubah list [RideSchedule] menjadi JSON array string.
String rideScheduleToJson(List<RideSchedule> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

/// Mengubah JSON array string menjadi list [RideBooking].
List<RideBooking> rideBookingFromJson(String str) => List<RideBooking>.from(
      (json.decode(str) as List<dynamic>).map(
        (x) => RideBooking.fromJson(x as Map<String, dynamic>),
      ),
    );

/// Mengubah list [RideBooking] menjadi JSON array string.
String rideBookingToJson(List<RideBooking> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

/// Mengubah JSON array string menjadi list [RideRequest].
List<RideRequest> rideRequestFromJson(String str) => List<RideRequest>.from(
      (json.decode(str) as List<dynamic>).map(
        (x) => RideRequest.fromJson(x as Map<String, dynamic>),
      ),
    );

/// Mengubah list [RideRequest] menjadi JSON array string.
String rideRequestToJson(List<RideRequest> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

int _parseInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? _parseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  if (value is Map<String, dynamic>) return _parseNullableInt(value['id']);
  return null;
}

double? _parseNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

DateTime _parseDateTime(dynamic value, [DateTime? fallback]) {
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value) ?? (fallback ?? DateTime.now());
  }
  return fallback ?? DateTime.now();
}

String _parseUsername(dynamic value, [String fallback = '']) {
  if (value is String) return value;
  if (value is Map<String, dynamic>) {
    return value['username']?.toString() ?? fallback;
  }
  return fallback;
}

String _formatDateOnly(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String _formatTimeDisplay(String time) {
  final parts = time.split(':');
  if (parts.length >= 2) {
    return '${parts[0].padLeft(2, '0')}.${parts[1].padLeft(2, '0')}';
  }
  return time;
}

String _formatRupiah(int amount) {
  if (amount <= 0) return 'Gratis';
  final digits = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final reverseIndex = digits.length - i;
    if (i > 0 && reverseIndex % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return 'Rp$buffer';
}

/// Pilihan waktu keberangkatan untuk dropdown form Saling Tebeng.
class TebengTimeChoice {
  /// Format nilai untuk API/backend (`HH:mm`).
  final String value;

  /// Format tampilan UI (`HH.mm`).
  final String label;

  const TebengTimeChoice({
    required this.value,
    required this.label,
  });
}

/// Konstanta lokasi, jam, harga, kapasitas, dan hari dari modul `saling_tebeng`.
class TebengConstants {
  TebengConstants._();

  /// Toleransi waktu pencocokan rute searah dalam menit.
  static const int kurunWaktuMenit = 30;

  /// Daftar lokasi kampus UI & sekitarnya sesuai `forms.py`.
  static const List<String> locations = [
    'Fakultas Teknik',
    'Fakultas Ilmu Komputer, Gedung Baru',
    'Fakultas Ilmu Komputer, Gedung Lama',
    'Fakultas Matematika dan Ilmu Pengetahuan Alam',
    'Fakultas Ekonomi dan Bisnis',
    'Fakultas Ilmu Budaya',
    'Fakultas Ilmu Administrasi',
    'Fakultas Kesehatan Masyarakat',
    'Fakultas Ilmu Keperawatan',
    'Fakultas Hukum',
    'Fakultas Psikologi',
    'Fakultas Kedokteran',
    'Vokasi',
    'Fakultas Ilmu Politik dan Sosial',
    'Balairung',
    'Perpusat UI',
    'Sarana Olahraga',
    'RSUI',
    'Pusat Kegiatan Mahasiswa',
    'Kutek',
    'Kukel',
    'Stasiun UI',
    'Stasiun Pondok Cina',
    'Rumpun Ilmu Kesehatan',
  ];

  /// Daftar lokasi terurut alfabet untuk dropdown pencarian & penawaran.
  static List<String> get sortedLocations => List<String>.from(locations)..sort();

  /// Pilihan jam berangkat dari 06:00 hingga 21:30 setiap 30 menit.
  static final List<TebengTimeChoice> timeChoices = [
    for (int h = 6; h < 22; h++)
      for (final m in const [0, 30])
        TebengTimeChoice(
          value: '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}',
          label: '${h.toString().padLeft(2, '0')}.${m.toString().padLeft(2, '0')}',
        ),
  ];

  /// Tarif default per jenis kendaraan.
  static const Map<String, int> priceByType = {
    'motor': 5000,
    'mobil': 7000,
  };

  /// Tarif valid per jenis kendaraan sesuai validasi `RideSchedule.clean()`.
  static const Map<String, List<int>> allowedPricesByType = {
    'motor': [0, 5000],
    'mobil': [0, 7000],
  };

  /// Kapasitas penumpang maksimal per jenis kendaraan.
  static const Map<String, int> maxCapacityByType = {
    'motor': 2,
    'mobil': 8,
  };

  /// Nama hari kerja mingguan untuk penawaran tebengan.
  static const List<String> dayNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
  ];

  /// Nama hari lengkap sesuai index `DateTime.weekday - 1`.
  static const List<String> hariNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
}

/// Model kendaraan milik driver pada modul Saling Tebeng.
class Vehicle {
  static const Map<String, String> vehicleTypeChoices = {
    'motor': 'Motor',
    'mobil': 'Mobil',
  };

  final int id;
  final int? ownerId;
  final String ownerUsername;
  final String vehicleType;
  final String brand;
  final String model;
  final String licensePlate;
  final int capacity;
  final bool isActive;

  const Vehicle({
    required this.id,
    this.ownerId,
    this.ownerUsername = '',
    required this.vehicleType,
    required this.brand,
    required this.model,
    required this.licensePlate,
    this.capacity = 1,
    this.isActive = true,
  });

  String get vehicleTypeDisplay =>
      vehicleTypeChoices[vehicleType] ?? vehicleType;

  String get displayName => '$brand $model - $licensePlate';

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    final ownerRaw = json['owner'];
    return Vehicle(
      id: _parseInt(json['id']),
      ownerId: _parseNullableInt(json['owner_id'] ?? ownerRaw),
      ownerUsername: json['owner_username']?.toString() ??
          _parseUsername(ownerRaw),
      vehicleType: json['vehicle_type']?.toString() ?? 'motor',
      brand: json['brand']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      licensePlate: json['license_plate']?.toString() ?? '',
      capacity: _parseInt(json['capacity'], 1),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'owner_id': ownerId,
        'owner_username': ownerUsername,
        'vehicle_type': vehicleType,
        'brand': brand,
        'model': model,
        'license_plate': licensePlate,
        'capacity': capacity,
        'is_active': isActive,
      };
}

/// Model penawaran tebengan dari seorang driver dengan satu kendaraan.
class RideOffer {
  final int id;
  final int? driverId;
  final String driverUsername;
  final int? vehicleId;
  final Vehicle? vehicle;
  final DateTime createdAt;
  final bool isActive;

  const RideOffer({
    required this.id,
    this.driverId,
    this.driverUsername = '',
    this.vehicleId,
    this.vehicle,
    required this.createdAt,
    this.isActive = true,
  });

  factory RideOffer.fromJson(Map<String, dynamic> json) {
    final driverRaw = json['driver'];
    final vehicleRaw = json['vehicle'];
    final parsedVehicle = vehicleRaw is Map<String, dynamic>
        ? Vehicle.fromJson(vehicleRaw)
        : null;

    return RideOffer(
      id: _parseInt(json['id']),
      driverId: _parseNullableInt(json['driver_id'] ?? driverRaw),
      driverUsername: json['driver_username']?.toString() ??
          _parseUsername(driverRaw),
      vehicleId: _parseNullableInt(json['vehicle_id'] ?? vehicleRaw) ??
          parsedVehicle?.id,
      vehicle: parsedVehicle,
      createdAt: _parseDateTime(json['created_at']),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'driver_id': driverId,
        'driver_username': driverUsername,
        'vehicle_id': vehicleId ?? vehicle?.id,
        if (vehicle != null) 'vehicle': vehicle!.toJson(),
        'created_at': createdAt.toIso8601String(),
        'is_active': isActive,
      };
}

/// Model jadwal perjalanan tebengan (berulang setiap hari yang sama tiap minggu).
class RideSchedule {
  final int id;
  final int? rideOfferId;
  final RideOffer? rideOffer;
  final DateTime date;
  final String departureTime;
  final String origin;
  final String destination;
  final double? originLatitude;
  final double? originLongitude;
  final double? destinationLatitude;
  final double? destinationLongitude;
  final int availableSeats;
  final int totalSeats;
  final int price;
  final bool isActive;

  const RideSchedule({
    required this.id,
    this.rideOfferId,
    this.rideOffer,
    required this.date,
    required this.departureTime,
    required this.origin,
    required this.destination,
    this.originLatitude,
    this.originLongitude,
    this.destinationLatitude,
    this.destinationLongitude,
    this.availableSeats = 1,
    this.totalSeats = 1,
    this.price = 0,
    this.isActive = true,
  });

  String get driverUsername => rideOffer?.driverUsername ?? 'Mahasiswa UI';

  Vehicle? get vehicle => rideOffer?.vehicle;

  String get formattedDepartureTime => _formatTimeDisplay(departureTime);

  String get formattedPrice => _formatRupiah(price);

  String get weekdayName => TebengConstants.hariNames[date.weekday - 1];

  bool get hasSeatsAvailable => availableSeats > 0;

  bool isValidPriceForVehicle(String vehicleType) {
    final allowed = TebengConstants.allowedPricesByType[vehicleType];
    if (allowed == null) return false;
    return allowed.contains(price);
  }

  factory RideSchedule.fromJson(Map<String, dynamic> json) {
    final offerRaw = json['ride_offer'];
    final parsedOffer = offerRaw is Map<String, dynamic>
        ? RideOffer.fromJson(offerRaw)
        : null;

    return RideSchedule(
      id: _parseInt(json['id']),
      rideOfferId: _parseNullableInt(json['ride_offer_id'] ?? offerRaw) ??
          parsedOffer?.id,
      rideOffer: parsedOffer,
      date: _parseDateTime(json['date']),
      departureTime: json['departure_time']?.toString() ?? '08:00',
      origin: json['origin']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      originLatitude: _parseNullableDouble(json['origin_latitude']),
      originLongitude: _parseNullableDouble(json['origin_longitude']),
      destinationLatitude: _parseNullableDouble(json['destination_latitude']),
      destinationLongitude: _parseNullableDouble(json['destination_longitude']),
      availableSeats: _parseInt(json['available_seats'], 1),
      totalSeats: _parseInt(json['total_seats'], 1),
      price: _parseInt(json['price']),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ride_offer_id': rideOfferId ?? rideOffer?.id,
        if (rideOffer != null) 'ride_offer': rideOffer!.toJson(),
        'date': _formatDateOnly(date),
        'departure_time': departureTime,
        'origin': origin,
        'destination': destination,
        'origin_latitude': originLatitude,
        'origin_longitude': originLongitude,
        'destination_latitude': destinationLatitude,
        'destination_longitude': destinationLongitude,
        'available_seats': availableSeats,
        'total_seats': totalSeats,
        'price': price,
        'is_active': isActive,
      };
}

/// Model permintaan tebengan oleh penumpang.
class RideRequest {
  static const Map<String, String> statusChoices = {
    'searching': 'Searching',
    'matched': 'Matched',
    'completed': 'Completed',
    'cancelled': 'Cancelled',
  };

  final int id;
  final int? passengerId;
  final String passengerUsername;
  final DateTime date;
  final String requestedTime;
  final String origin;
  final String destination;
  final double? originLatitude;
  final double? originLongitude;
  final double? destinationLatitude;
  final double? destinationLongitude;
  final String status;
  final DateTime createdAt;

  const RideRequest({
    required this.id,
    this.passengerId,
    this.passengerUsername = '',
    required this.date,
    required this.requestedTime,
    required this.origin,
    required this.destination,
    this.originLatitude,
    this.originLongitude,
    this.destinationLatitude,
    this.destinationLongitude,
    this.status = 'searching',
    required this.createdAt,
  });

  String get statusDisplay => statusChoices[status] ?? status;

  String get formattedRequestedTime => _formatTimeDisplay(requestedTime);

  factory RideRequest.fromJson(Map<String, dynamic> json) {
    final passengerRaw = json['passenger'];
    return RideRequest(
      id: _parseInt(json['id']),
      passengerId: _parseNullableInt(json['passenger_id'] ?? passengerRaw),
      passengerUsername: json['passenger_username']?.toString() ??
          _parseUsername(passengerRaw),
      date: _parseDateTime(json['date']),
      requestedTime: json['requested_time']?.toString() ?? '08:00',
      origin: json['origin']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      originLatitude: _parseNullableDouble(json['origin_latitude']),
      originLongitude: _parseNullableDouble(json['origin_longitude']),
      destinationLatitude: _parseNullableDouble(json['destination_latitude']),
      destinationLongitude: _parseNullableDouble(json['destination_longitude']),
      status: json['status']?.toString() ?? 'searching',
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'passenger_id': passengerId,
        'passenger_username': passengerUsername,
        'date': _formatDateOnly(date),
        'requested_time': requestedTime,
        'origin': origin,
        'destination': destination,
        'origin_latitude': originLatitude,
        'origin_longitude': originLongitude,
        'destination_latitude': destinationLatitude,
        'destination_longitude': destinationLongitude,
        'status': status,
        'created_at': createdAt.toIso8601String(),
      };
}

/// Model pemesanan kursi tebengan oleh penumpang pada tanggal tertentu.
class RideBooking {
  static const Map<String, String> statusChoices = {
    'pending': 'Pending',
    'confirmed': 'Confirmed',
    'completed': 'Completed',
    'cancelled': 'Cancelled',
  };

  final int id;
  final int? rideScheduleId;
  final RideSchedule? rideSchedule;
  final DateTime rideDate;
  final int? passengerId;
  final String passengerUsername;
  final int seats;
  final String status;
  final DateTime bookedAt;

  const RideBooking({
    required this.id,
    this.rideScheduleId,
    this.rideSchedule,
    required this.rideDate,
    this.passengerId,
    this.passengerUsername = '',
    this.seats = 1,
    this.status = 'pending',
    required this.bookedAt,
  });

  String get statusDisplay => statusChoices[status] ?? status;

  factory RideBooking.fromJson(Map<String, dynamic> json) {
    final scheduleRaw = json['ride_schedule'];
    final parsedSchedule = scheduleRaw is Map<String, dynamic>
        ? RideSchedule.fromJson(scheduleRaw)
        : null;
    final passengerRaw = json['passenger'];

    return RideBooking(
      id: _parseInt(json['id']),
      rideScheduleId:
          _parseNullableInt(json['ride_schedule_id'] ?? scheduleRaw) ??
              parsedSchedule?.id,
      rideSchedule: parsedSchedule,
      rideDate: _parseDateTime(json['ride_date']),
      passengerId: _parseNullableInt(json['passenger_id'] ?? passengerRaw),
      passengerUsername: json['passenger_username']?.toString() ??
          _parseUsername(passengerRaw),
      seats: _parseInt(json['seats'], 1),
      status: json['status']?.toString() ?? 'pending',
      bookedAt: _parseDateTime(json['booked_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ride_schedule_id': rideScheduleId ?? rideSchedule?.id,
        if (rideSchedule != null) 'ride_schedule': rideSchedule!.toJson(),
        'ride_date': _formatDateOnly(rideDate),
        'passenger_id': passengerId,
        'passenger_username': passengerUsername,
        'seats': seats,
        'status': status,
        'booked_at': bookedAt.toIso8601String(),
      };
}

/// Model pesan obrolan pada percakapan Saling Tebeng.
class RideChatMessage {
  final int id;
  final int? conversationId;
  final int? senderId;
  final String senderUsername;
  final bool? isMe;
  final String message;
  final DateTime? createdAt;
  final String createdAtDisplay;
  final bool isRead;

  const RideChatMessage({
    required this.id,
    this.conversationId,
    this.senderId,
    required this.senderUsername,
    this.isMe,
    required this.message,
    this.createdAt,
    this.createdAtDisplay = '',
    this.isRead = false,
  });

  factory RideChatMessage.fromJson(Map<String, dynamic> json) {
    final senderRaw = json['sender'];
    final createdAtRaw = json['created_at']?.toString() ?? '';
    final parsedCreatedAt = DateTime.tryParse(createdAtRaw);

    return RideChatMessage(
      id: _parseInt(json['id']),
      conversationId: _parseNullableInt(
        json['conversation_id'] ?? json['conversation'],
      ),
      senderId: _parseNullableInt(json['sender_id'] ?? senderRaw),
      senderUsername: json['sender_username']?.toString() ??
          _parseUsername(senderRaw, 'Mahasiswa UI'),
      isMe: json['is_me'] as bool?,
      message: json['message']?.toString() ?? '',
      createdAt: parsedCreatedAt,
      createdAtDisplay: createdAtRaw,
      isRead: json['is_read'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'conversation_id': conversationId,
        'sender_id': senderId,
        'sender': senderUsername,
        if (isMe != null) 'is_me': isMe,
        'message': message,
        'created_at': createdAt?.toIso8601String() ?? createdAtDisplay,
        'is_read': isRead,
      };
}

/// Model ruang percakapan antara driver dan calon penumpang pada suatu jadwal.
class RideConversation {
  final int id;
  final int? rideScheduleId;
  final RideSchedule? rideSchedule;
  final int? passengerId;
  final String passengerUsername;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<RideChatMessage> messages;

  const RideConversation({
    required this.id,
    this.rideScheduleId,
    this.rideSchedule,
    this.passengerId,
    this.passengerUsername = '',
    required this.createdAt,
    required this.updatedAt,
    this.messages = const [],
  });

  factory RideConversation.fromJson(Map<String, dynamic> json) {
    final scheduleRaw = json['ride_schedule'];
    final parsedSchedule = scheduleRaw is Map<String, dynamic>
        ? RideSchedule.fromJson(scheduleRaw)
        : null;
    final passengerRaw = json['passenger'];
    final messagesRaw = json['messages'];

    return RideConversation(
      id: _parseInt(json['id']),
      rideScheduleId:
          _parseNullableInt(json['ride_schedule_id'] ?? scheduleRaw) ??
              parsedSchedule?.id,
      rideSchedule: parsedSchedule,
      passengerId: _parseNullableInt(json['passenger_id'] ?? passengerRaw),
      passengerUsername: json['passenger_username']?.toString() ??
          _parseUsername(passengerRaw),
      createdAt: _parseDateTime(json['created_at']),
      updatedAt: _parseDateTime(json['updated_at']),
      messages: messagesRaw is List
          ? messagesRaw
              .whereType<Map<String, dynamic>>()
              .map(RideChatMessage.fromJson)
              .toList()
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ride_schedule_id': rideScheduleId ?? rideSchedule?.id,
        if (rideSchedule != null) 'ride_schedule': rideSchedule!.toJson(),
        'passenger_id': passengerId,
        'passenger_username': passengerUsername,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'messages': messages.map((m) => m.toJson()).toList(),
      };
}

/// Data dummy kendaraan untuk pengembangan UI sebelum koneksi API DRF.
final List<Vehicle> dummyVehicles = [
  const Vehicle(
    id: 1,
    ownerId: 101,
    ownerUsername: 'hasbi_cs',
    vehicleType: 'motor',
    brand: 'Honda',
    model: 'Vario 160',
    licensePlate: 'B 4123 UI',
    capacity: 1,
  ),
  const Vehicle(
    id: 2,
    ownerId: 102,
    ownerUsername: 'balqis_r',
    vehicleType: 'mobil',
    brand: 'Toyota',
    model: 'Avanza',
    licensePlate: 'B 2045 SAL',
    capacity: 4,
  ),
  const Vehicle(
    id: 3,
    ownerId: 103,
    ownerUsername: 'alief_m',
    vehicleType: 'motor',
    brand: 'Yamaha',
    model: 'NMAX',
    licensePlate: 'B 3390 DEP',
    capacity: 1,
  ),
];

/// Data dummy penawaran tebengan.
final List<RideOffer> dummyRideOffers = [
  RideOffer(
    id: 1,
    driverId: 101,
    driverUsername: 'hasbi_cs',
    vehicleId: 1,
    vehicle: dummyVehicles[0],
    createdAt: DateTime.now().subtract(const Duration(days: 2)),
  ),
  RideOffer(
    id: 2,
    driverId: 102,
    driverUsername: 'balqis_r',
    vehicleId: 2,
    vehicle: dummyVehicles[1],
    createdAt: DateTime.now().subtract(const Duration(days: 1)),
  ),
  RideOffer(
    id: 3,
    driverId: 103,
    driverUsername: 'alief_m',
    vehicleId: 3,
    vehicle: dummyVehicles[2],
    createdAt: DateTime.now().subtract(const Duration(hours: 6)),
  ),
];

/// Data dummy jadwal tebengan kampus UI (mengikuti aturan tarif & kapasitas Django).
final List<RideSchedule> dummyRideSchedules = [
  RideSchedule(
    id: 1,
    rideOfferId: 1,
    rideOffer: dummyRideOffers[0],
    date: DateTime.now(),
    departureTime: '08:00',
    origin: 'Stasiun UI',
    destination: 'Fakultas Ilmu Komputer, Gedung Baru',
    originLatitude: -6.3607,
    originLongitude: 106.8318,
    destinationLatitude: -6.3646,
    destinationLongitude: 106.8287,
    availableSeats: 1,
    totalSeats: 1,
    price: 5000,
  ),
  RideSchedule(
    id: 2,
    rideOfferId: 2,
    rideOffer: dummyRideOffers[1],
    date: DateTime.now(),
    departureTime: '08:30',
    origin: 'Stasiun Pondok Cina',
    destination: 'Fakultas Ekonomi dan Bisnis',
    originLatitude: -6.3688,
    originLongitude: 106.8322,
    destinationLatitude: -6.3601,
    destinationLongitude: 106.8257,
    availableSeats: 3,
    totalSeats: 4,
    price: 7000,
  ),
  RideSchedule(
    id: 3,
    rideOfferId: 3,
    rideOffer: dummyRideOffers[2],
    date: DateTime.now().add(const Duration(days: 1)),
    departureTime: '16:30',
    origin: 'Perpusat UI',
    destination: 'Kutek',
    originLatitude: -6.3647,
    originLongitude: 106.8304,
    destinationLatitude: -6.3579,
    destinationLongitude: 106.8195,
    availableSeats: 1,
    totalSeats: 1,
    price: 0,
  ),
];

/// Data dummy permintaan tebengan penumpang.
final List<RideRequest> dummyRideRequests = [
  RideRequest(
    id: 1,
    passengerId: 201,
    passengerUsername: 'nadia_fmipa',
    date: DateTime.now(),
    requestedTime: '08:00',
    origin: 'Stasiun UI',
    destination: 'Fakultas Matematika dan Ilmu Pengetahuan Alam',
    status: 'searching',
    createdAt: DateTime.now().subtract(const Duration(hours: 1)),
  ),
];

/// Data dummy booking tebengan.
final List<RideBooking> dummyRideBookings = [
  RideBooking(
    id: 1,
    rideScheduleId: 2,
    rideSchedule: dummyRideSchedules[1],
    rideDate: DateTime.now(),
    passengerId: 202,
    passengerUsername: 'rizky_fh',
    seats: 1,
    status: 'confirmed',
    bookedAt: DateTime.now().subtract(const Duration(hours: 2)),
  ),
];

/// Data dummy percakapan & pesan chat tebengan.
final List<RideConversation> dummyRideConversations = [
  RideConversation(
    id: 1,
    rideScheduleId: 2,
    rideSchedule: dummyRideSchedules[1],
    passengerId: 202,
    passengerUsername: 'rizky_fh',
    createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    updatedAt: DateTime.now().subtract(const Duration(minutes: 15)),
    messages: [
      RideChatMessage(
        id: 1,
        conversationId: 1,
        senderId: 202,
        senderUsername: 'rizky_fh',
        isMe: true,
        message: 'Halo kak, titik kumpul di pintu keluar Stasiun Pocin ya?',
        createdAt: DateTime.now().subtract(const Duration(minutes: 20)),
        createdAtDisplay: '08:10',
        isRead: true,
      ),
      RideChatMessage(
        id: 2,
        conversationId: 1,
        senderId: 102,
        senderUsername: 'balqis_r',
        isMe: false,
        message: 'Betul kak, saya tunggu di depan parkiran Pocin jam 08.30.',
        createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
        createdAtDisplay: '08:15',
        isRead: true,
      ),
    ],
  ),
];
