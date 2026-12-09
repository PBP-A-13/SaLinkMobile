import 'package:flutter/material.dart';
import 'package:salink_mobile/models/tebeng.dart';

/// Palet warna, dekorasi, dan utilitas format modul Saling Tebeng
/// sesuai `saling_tebeng.css` dan sistem desain SaLink.
class TebengTheme {
  TebengTheme._();

  static const Color darkBrown = Color(0xFF4D2A00);
  static const Color primaryRust = Color(0xFFCC6F00);
  static const Color accentYellow = Color(0xFFF2A900);
  static const Color lightButter = Color(0xFFF9E6A8);
  static const Color cream = Color(0xFFFFF6DC);
  static const Color mutedBrown = Color(0xFF8C5A1F);
  static const Color white = Colors.white;
  static const Color chatBubbleOther = Color(0xFFE8E4DC);
  static const Color errorRed = Color(0xFF9C2F21);

  static const List<String> _monthShortNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static BoxDecoration flatCard({
    Color color = cream,
    double radius = 20,
    double borderWidth = 2,
    Offset shadowOffset = const Offset(4, 4),
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: darkBrown, width: borderWidth),
      boxShadow: [
        BoxShadow(
          color: darkBrown,
          offset: shadowOffset,
        ),
      ],
    );
  }

  static BoxDecoration pillContainer({
    Color color = cream,
    Offset shadowOffset = const Offset(2, 2),
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: darkBrown, width: 2),
      boxShadow: [
        BoxShadow(
          color: darkBrown,
          offset: shadowOffset,
        ),
      ],
    );
  }

  static ButtonStyle whitePillButtonStyle({
    Color backgroundColor = white,
    Color foregroundColor = darkBrown,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 18,
      vertical: 10,
    ),
  }) {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      elevation: 0,
      padding: padding,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: const BorderSide(color: darkBrown, width: 2),
      ),
      textStyle: const TextStyle(
        fontFamily: 'Anton',
        fontSize: 14,
        letterSpacing: 0.4,
      ),
    );
  }

  static String formatDateShort(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _monthShortNames[date.month - 1];
    return '$day $month ${date.year}';
  }

  static String formatDateTimeShort(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${formatDateShort(dt)} $hour:$minute';
  }

  static String formatDateIso(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool isSameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Penyimpanan state lokal Saling Tebeng agar alur Cari Nebeng, Tawarkan,
/// Tebengan Saya, dan Chat saling sinkron baik saat terhubung backend maupun
/// dalam mode offline/dummy.
class TebengStore extends ChangeNotifier {
  TebengStore._internal()
    : _schedules = List<RideSchedule>.from(dummyRideSchedules),
      _bookings = List<RideBooking>.from(dummyRideBookings),
      _conversations = List<RideConversation>.from(dummyRideConversations);

  static final TebengStore instance = TebengStore._internal();

  final List<RideSchedule> _schedules;
  final List<RideBooking> _bookings;
  final List<RideConversation> _conversations;
  String? currentUsername;
  int? currentUserId;

  List<RideSchedule> get schedules => List.unmodifiable(_schedules);
  List<RideBooking> get bookings => List.unmodifiable(_bookings);
  List<RideConversation> get conversations {
    final sorted = List<RideConversation>.from(_conversations)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return List.unmodifiable(sorted);
  }

  void replaceSchedules(Iterable<RideSchedule> schedules) {
    _schedules
      ..clear()
      ..addAll(schedules);
    notifyListeners();
  }

  void setCurrentUser({String? username, int? userId}) {
    final normalized = username?.trim();
    if (currentUsername == normalized && currentUserId == userId) return;
    currentUsername = normalized;
    currentUserId = userId;
    notifyListeners();
  }

  int bookedSeatsFor(int scheduleId, DateTime rideDate) {
    return _bookings
        .where(
          (booking) =>
              (booking.rideScheduleId == scheduleId ||
                  booking.rideSchedule?.id == scheduleId) &&
              TebengTheme.isSameDate(booking.rideDate, rideDate) &&
              booking.status != 'cancelled',
        )
        .fold<int>(0, (sum, booking) => sum + booking.seats);
  }

  bool isBookedByCurrentUser(int scheduleId, DateTime rideDate) {
    final username = currentUsername;
    return _bookings.any((booking) {
      final sameSchedule = booking.rideScheduleId == scheduleId ||
          booking.rideSchedule?.id == scheduleId;
      final sameDate = TebengTheme.isSameDate(booking.rideDate, rideDate);
      final active = booking.status != 'cancelled';
      if (!sameSchedule || !sameDate || !active) return false;
      if (username == null || username.isEmpty) {
        return booking.passengerUsername == 'saya';
      }
      return booking.passengerUsername == username;
    });
  }

  int availableSeatsFor(RideSchedule schedule, DateTime rideDate) {
    final booked = bookedSeatsFor(schedule.id, rideDate);
    // Untuk jadwal dummy yang belum punya booking di store, tetap hormati availableSeats awal
    final baseUsed = schedule.totalSeats - schedule.availableSeats;
    final totalUsed = booked > baseUsed ? booked : baseUsed;
    return (schedule.totalSeats - totalUsed).clamp(0, schedule.totalSeats);
  }

  void addOfferedSchedules({
    required String vehicleType,
    required int capacity,
    required List<Map<String, String>> rawSchedules,
  }) {
    final driverName =
        (currentUsername != null && currentUsername!.isNotEmpty)
        ? currentUsername!
        : 'mahasiswa_ui';
    final nextVehicleId = _schedules.length + 100;
    final vehicle = Vehicle(
      id: nextVehicleId,
      ownerId: currentUserId ?? 999,
      ownerUsername: driverName,
      vehicleType: vehicleType,
      brand: 'Kendaraan',
      model: vehicleType == 'motor' ? 'Motor' : 'Mobil',
      licensePlate: 'B 1234 UI',
      capacity: capacity,
    );
    final offer = RideOffer(
      id: nextVehicleId,
      driverId: currentUserId ?? 999,
      driverUsername: driverName,
      vehicleId: vehicle.id,
      vehicle: vehicle,
      createdAt: DateTime.now(),
    );
    final price = TebengConstants.priceByType[vehicleType] ?? 5000;

    var nextId = _schedules.isEmpty
        ? 1
        : _schedules.map((s) => s.id).reduce((a, b) => a > b ? a : b) + 1;

    for (final item in rawSchedules) {
      final date = DateTime.tryParse(item['date'] ?? '');
      final origin = item['origin'] ?? '';
      final destination = item['destination'] ?? '';
      final time = item['time'] ?? '';
      if (date == null || origin.isEmpty || destination.isEmpty || time.isEmpty) {
        continue;
      }

      final duplicate = _schedules.any(
        (s) =>
            s.isActive &&
            s.driverUsername == driverName &&
            TebengTheme.isSameDate(s.date, date) &&
            s.departureTime == time,
      );
      if (duplicate) continue;

      _schedules.add(
        RideSchedule(
          id: nextId++,
          rideOfferId: offer.id,
          rideOffer: offer,
          date: date,
          departureTime: time,
          origin: origin,
          destination: destination,
          availableSeats: capacity,
          totalSeats: capacity,
          price: price,
        ),
      );
    }
    notifyListeners();
  }

  void cancelSchedule(int scheduleId) {
    final index = _schedules.indexWhere((s) => s.id == scheduleId);
    if (index == -1) return;
    final old = _schedules[index];
    _schedules[index] = RideSchedule(
      id: old.id,
      rideOfferId: old.rideOfferId,
      rideOffer: old.rideOffer,
      date: old.date,
      departureTime: old.departureTime,
      origin: old.origin,
      destination: old.destination,
      originLatitude: old.originLatitude,
      originLongitude: old.originLongitude,
      destinationLatitude: old.destinationLatitude,
      destinationLongitude: old.destinationLongitude,
      availableSeats: old.availableSeats,
      totalSeats: old.totalSeats,
      price: old.price,
      isActive: false,
    );

    for (var i = 0; i < _bookings.length; i++) {
      final b = _bookings[i];
      if ((b.rideScheduleId == scheduleId || b.rideSchedule?.id == scheduleId) &&
          b.status != 'completed') {
        _bookings[i] = RideBooking(
          id: b.id,
          rideScheduleId: b.rideScheduleId,
          rideSchedule: b.rideSchedule,
          rideDate: b.rideDate,
          passengerId: b.passengerId,
          passengerUsername: b.passengerUsername,
          seats: b.seats,
          status: 'cancelled',
          bookedAt: b.bookedAt,
        );
      }
    }
    notifyListeners();
  }

  String? joinRide({
    required RideSchedule schedule,
    required DateTime rideDate,
    int seats = 1,
  }) {
    if (currentUsername == null || currentUsername!.isEmpty) {
      return 'Silakan login untuk bergabung ke tebengan.';
    }
    final username = (currentUsername != null && currentUsername!.isNotEmpty)
        ? currentUsername!
        : 'saya';

    if (!schedule.isActive) {
      return 'Tebengan ini sudah tidak aktif.';
    }
    if (TebengTheme.dateOnly(rideDate).isBefore(TebengTheme.dateOnly(schedule.date)) ||
        rideDate.weekday != schedule.date.weekday) {
      return 'Jadwal ini tidak tersedia pada tanggal tersebut.';
    }
    if (currentUsername != null &&
        currentUsername!.isNotEmpty &&
        schedule.driverUsername == currentUsername) {
      return 'Kamu tidak bisa menebeng tawaranmu sendiri.';
    }
    if (isBookedByCurrentUser(schedule.id, rideDate)) {
      return 'Kamu sudah bergabung di tebengan ini.';
    }
    if (seats < 1 || availableSeatsFor(schedule, rideDate) < seats) {
      return 'Kursi tidak mencukupi.';
    }

    final nextId = _bookings.isEmpty
        ? 1
        : _bookings.map((b) => b.id).reduce((a, b) => a > b ? a : b) + 1;

    _bookings.insert(
      0,
      RideBooking(
        id: nextId,
        rideScheduleId: schedule.id,
        rideSchedule: schedule,
        rideDate: TebengTheme.dateOnly(rideDate),
        passengerId: currentUserId ?? 999,
        passengerUsername: username,
        seats: seats,
        status: 'confirmed',
        bookedAt: DateTime.now(),
      ),
    );

    getOrCreateConversation(schedule: schedule);
    notifyListeners();
    return null;
  }

  void cancelBooking(int bookingId) {
    final index = _bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) return;
    final old = _bookings[index];
    if (old.status != 'pending' && old.status != 'confirmed') return;
    _bookings[index] = RideBooking(
      id: old.id,
      rideScheduleId: old.rideScheduleId,
      rideSchedule: old.rideSchedule,
      rideDate: old.rideDate,
      passengerId: old.passengerId,
      passengerUsername: old.passengerUsername,
      seats: old.seats,
      status: 'cancelled',
      bookedAt: old.bookedAt,
    );
    notifyListeners();
  }

  RideConversation getOrCreateConversation({
    required RideSchedule schedule,
    String? peerUsername,
  }) {
    final passengerName = peerUsername ??
        ((currentUsername != null && currentUsername!.isNotEmpty)
            ? currentUsername!
            : 'saya');

    final existingIndex = _conversations.indexWhere(
      (c) =>
          (c.rideScheduleId == schedule.id ||
              c.rideSchedule?.id == schedule.id) &&
          (peerUsername == null || c.passengerUsername == peerUsername),
    );
    if (existingIndex != -1) {
      return _conversations[existingIndex];
    }

    final nextId = _conversations.isEmpty
        ? 1
        : _conversations.map((c) => c.id).reduce((a, b) => a > b ? a : b) + 1;
    final now = DateTime.now();
    final created = RideConversation(
      id: nextId,
      rideScheduleId: schedule.id,
      rideSchedule: schedule,
      passengerId: currentUserId ?? 999,
      passengerUsername: passengerName,
      createdAt: now,
      updatedAt: now,
      messages: const [],
    );
    _conversations.insert(0, created);
    notifyListeners();
    return created;
  }

  List<RideConversation> conversationsForSchedule(int scheduleId) {
    return _conversations
        .where(
          (c) =>
              c.rideScheduleId == scheduleId ||
              c.rideSchedule?.id == scheduleId,
        )
        .toList();
  }

  void appendLocalMessage({
    required int conversationId,
    required String messageText,
  }) {
    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index == -1) return;
    final conv = _conversations[index];
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final nextMsgId = conv.messages.isEmpty
        ? 1
        : conv.messages.map((m) => m.id).reduce((a, b) => a > b ? a : b) + 1;
    final sender = (currentUsername != null && currentUsername!.isNotEmpty)
        ? currentUsername!
        : 'saya';

    final updatedMessages = List<RideChatMessage>.from(conv.messages)
      ..add(
        RideChatMessage(
          id: nextMsgId,
          conversationId: conv.id,
          senderId: currentUserId ?? 999,
          senderUsername: sender,
          isMe: true,
          message: messageText,
          createdAt: now,
          createdAtDisplay: '$hh:$mm',
          isRead: true,
        ),
      );

    _conversations[index] = RideConversation(
      id: conv.id,
      rideScheduleId: conv.rideScheduleId,
      rideSchedule: conv.rideSchedule,
      passengerId: conv.passengerId,
      passengerUsername: conv.passengerUsername,
      createdAt: conv.createdAt,
      updatedAt: now,
      messages: updatedMessages,
    );
    notifyListeners();
  }
}
