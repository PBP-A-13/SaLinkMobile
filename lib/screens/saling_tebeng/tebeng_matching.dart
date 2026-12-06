import 'package:salink_mobile/models/tebeng.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_theme.dart';

/// Hasil evaluasi pencocokan jadwal tebengan (`evaluate_matched` di `views.py`).
class TebengMatchInfo {
  final bool matched;
  final int matchRank;
  final int matchPriority;
  final String matchLabel;
  final int dateDifference;
  final bool dayMatched;
  final bool originMatched;
  final bool destinationMatched;
  final bool timeMatched;
  final int timeDifference;
  final List<String> reasons;

  const TebengMatchInfo({
    required this.matched,
    required this.matchRank,
    required this.matchPriority,
    required this.matchLabel,
    required this.dateDifference,
    required this.dayMatched,
    required this.originMatched,
    required this.destinationMatched,
    required this.timeMatched,
    required this.timeDifference,
    required this.reasons,
  });

  factory TebengMatchInfo.unfiltered() => const TebengMatchInfo(
        matched: true,
        matchRank: 0,
        matchPriority: 0,
        matchLabel: '',
        dateDifference: 0,
        dayMatched: true,
        originMatched: true,
        destinationMatched: true,
        timeMatched: true,
        timeDifference: 0,
        reasons: [],
      );
}

/// Representasi item hasil pencarian pada halaman Cari Nebeng.
class TebengSearchResult {
  final RideSchedule schedule;
  final DateTime occurrenceDate;
  final String weekday;
  final int availableSeats;
  final bool alreadyBooked;
  final bool isOwnOffer;
  final TebengMatchInfo matchInfo;

  const TebengSearchResult({
    required this.schedule,
    required this.occurrenceDate,
    required this.weekday,
    required this.availableSeats,
    required this.alreadyBooked,
    required this.isOwnOffer,
    required this.matchInfo,
  });
}

int _parseTimeToMinutes(String timeStr) {
  final parts = timeStr.split(':');
  if (parts.length < 2) return 0;
  final hour = int.tryParse(parts[0]) ?? 0;
  final minute = int.tryParse(parts[1]) ?? 0;
  return hour * 60 + minute;
}

/// Port langsung dari fungsi `evaluate_matched` di `saling_tebeng/views.py`.
TebengMatchInfo evaluateTebengMatch({
  required RideSchedule schedule,
  required String origin,
  required String destination,
  String? requestedTime,
  DateTime? requestedDate,
  DateTime? occurrenceDate,
}) {
  final normalizedOrigin = origin.trim().toLowerCase();
  final normalizedDestination = destination.trim().toLowerCase();

  final originMatched = normalizedOrigin.isEmpty ||
      schedule.origin.trim().toLowerCase() == normalizedOrigin;
  final destinationMatched = normalizedDestination.isEmpty ||
      schedule.destination.trim().toLowerCase() == normalizedDestination;

  var timeMatched = true;
  var timeDifference = 0;
  final hasRequestedTime = requestedTime != null && requestedTime.trim().isNotEmpty;
  if (hasRequestedTime) {
    timeDifference = _parseTimeToMinutes(schedule.departureTime) -
        _parseTimeToMinutes(requestedTime.trim());
    timeMatched =
        timeDifference >= 0 && timeDifference <= TebengConstants.kurunWaktuMenit;
  }

  final reqDateOnly =
      requestedDate != null ? TebengTheme.dateOnly(requestedDate) : null;
  final occDateOnly =
      occurrenceDate != null ? TebengTheme.dateOnly(occurrenceDate) : null;

  final dayMatched = reqDateOnly == null ||
      occDateOnly == null ||
      TebengTheme.isSameDate(reqDateOnly, occDateOnly);
  final dateDifference = (reqDateOnly != null && occDateOnly != null)
      ? occDateOnly.difference(reqDateOnly).inDays.abs()
      : 0;

  final reasons = <String>[
    if (!dayMatched) 'Hari Berbeda',
    if (!originMatched) 'Asal Berbeda',
    if (!destinationMatched) 'Tujuan Berbeda',
    if (!timeMatched) 'Jam Berbeda',
    if (!timeMatched && !destinationMatched && !originMatched) 'Not Matched',
  ];

  final matchRank = (!dayMatched ? 1 : 0) +
      (!originMatched ? 1 : 0) +
      (!destinationMatched ? 1 : 0) +
      (!timeMatched ? 1 : 0);

  String matchLabel;
  if (!originMatched && !destinationMatched) {
    matchLabel = 'Beda Asal & Tujuan';
  } else if (!originMatched) {
    matchLabel = 'Beda Asal';
  } else if (!destinationMatched) {
    matchLabel = 'Beda Tujuan';
  } else if (origin.isNotEmpty && destination.isNotEmpty && !timeMatched) {
    matchLabel = 'Beda Jam';
  } else if (origin.isNotEmpty && destination.isNotEmpty) {
    matchLabel = 'Searah';
  } else {
    matchLabel = '';
  }

  int matchPriority;
  if (!dayMatched) {
    matchPriority = 4;
  } else if (hasRequestedTime &&
      origin.isNotEmpty &&
      originMatched &&
      timeMatched) {
    matchPriority = 0;
  } else if (hasRequestedTime &&
      destination.isNotEmpty &&
      destinationMatched &&
      timeMatched) {
    matchPriority = 1;
  } else if (hasRequestedTime &&
      origin.isNotEmpty &&
      destination.isNotEmpty &&
      originMatched &&
      destinationMatched) {
    matchPriority = 2;
  } else if (origin.isNotEmpty &&
      destination.isNotEmpty &&
      originMatched &&
      destinationMatched) {
    matchPriority = 0;
  } else if (origin.isNotEmpty && originMatched) {
    matchPriority = 0;
  } else if (destination.isNotEmpty && destinationMatched) {
    matchPriority = 1;
  } else {
    matchPriority = 3;
  }

  return TebengMatchInfo(
    matched: matchRank == 0,
    matchRank: matchRank,
    matchPriority: matchPriority,
    matchLabel: matchLabel,
    dateDifference: dateDifference,
    dayMatched: dayMatched,
    originMatched: originMatched,
    destinationMatched: destinationMatched,
    timeMatched: timeMatched,
    timeDifference: timeDifference.abs(),
    reasons: reasons,
  );
}

/// Menghitung kemunculan jadwal mingguan dan mengurutkan hasil pencarian
/// mengikuti logika `nebeng_list` di `saling_tebeng/views.py`.
List<TebengSearchResult> buildTebengSearchResults({
  required List<RideSchedule> schedules,
  required String origin,
  required String destination,
  required String time,
  required DateTime selectedDate,
  required bool searched,
  required TebengStore store,
}) {
  final targetDate = TebengTheme.dateOnly(selectedDate);

  final sortedAll = List<RideSchedule>.from(schedules)
    ..sort((a, b) {
      final dateCmp = TebengTheme.dateOnly(a.date).compareTo(
        TebengTheme.dateOnly(b.date),
      );
      if (dateCmp != 0) return dateCmp;
      final timeCmp = a.departureTime.compareTo(b.departureTime);
      if (timeCmp != 0) return timeCmp;
      return a.id.compareTo(b.id);
    });

  final scheduleSlots = <String, List<RideSchedule>>{};
  for (final schedule in sortedAll) {
    final slotKey =
        '${schedule.driverUsername}|${schedule.departureTime}|${schedule.date.weekday}';
    scheduleSlots.putIfAbsent(slotKey, () => []).add(schedule);
  }

  final occurrences = <({RideSchedule schedule, DateTime occurrenceDate})>[];
  for (final slotSchedules in scheduleSlots.values) {
    final pastSchedules = slotSchedules
        .where((s) => !TebengTheme.dateOnly(s.date).isAfter(targetDate))
        .toList();

    RideSchedule chosen;
    if (pastSchedules.isNotEmpty) {
      chosen = pastSchedules.reduce(
        (a, b) => TebengTheme.dateOnly(a.date).isAfter(
          TebengTheme.dateOnly(b.date),
        )
            ? a
            : b,
      );
      if (!chosen.isActive || !(chosen.rideOffer?.isActive ?? true)) {
        continue;
      }
    } else {
      final futureSchedules = slotSchedules
          .where((s) => s.isActive && (s.rideOffer?.isActive ?? true))
          .toList();
      if (futureSchedules.isEmpty) continue;
      chosen = futureSchedules.reduce(
        (a, b) => TebengTheme.dateOnly(a.date).isBefore(
          TebengTheme.dateOnly(b.date),
        )
            ? a
            : b,
      );
    }

    final chosenDate = TebengTheme.dateOnly(chosen.date);
    final DateTime occurrenceDate;
    if (!chosenDate.isBefore(targetDate)) {
      occurrenceDate = chosenDate;
    } else {
      final daysUntil = (chosenDate.weekday - targetDate.weekday) % 7;
      occurrenceDate = targetDate.add(Duration(days: daysUntil));
    }

    occurrences.add((schedule: chosen, occurrenceDate: occurrenceDate));
  }

  occurrences.sort((a, b) {
    final dateCmp = a.occurrenceDate.compareTo(b.occurrenceDate);
    if (dateCmp != 0) return dateCmp;
    final timeCmp = a.schedule.departureTime.compareTo(b.schedule.departureTime);
    if (timeCmp != 0) return timeCmp;
    return a.schedule.id.compareTo(b.schedule.id);
  });

  final results = occurrences.map((item) {
    final s = item.schedule;
    final occDate = item.occurrenceDate;
    final matchInfo = searched
        ? evaluateTebengMatch(
            schedule: s,
            origin: origin,
            destination: destination,
            requestedTime: time,
            requestedDate: targetDate,
            occurrenceDate: occDate,
          )
        : TebengMatchInfo.unfiltered();

    final isOwnOffer = store.currentUsername != null &&
        store.currentUsername!.isNotEmpty &&
        s.driverUsername == store.currentUsername;

    return TebengSearchResult(
      schedule: s,
      occurrenceDate: occDate,
      weekday: TebengConstants.hariNames[occDate.weekday - 1],
      availableSeats: store.availableSeatsFor(s, occDate),
      alreadyBooked: store.isBookedByCurrentUser(s.id, occDate),
      isOwnOffer: isOwnOffer,
      matchInfo: matchInfo,
    );
  }).toList();

  if (searched) {
    results.sort((a, b) {
      final dayCmp = (a.matchInfo.dayMatched ? 0 : 1)
          .compareTo(b.matchInfo.dayMatched ? 0 : 1);
      if (dayCmp != 0) return dayCmp;

      final prioCmp =
          a.matchInfo.matchPriority.compareTo(b.matchInfo.matchPriority);
      if (prioCmp != 0) return prioCmp;

      final dateDiffCmp =
          a.matchInfo.dateDifference.compareTo(b.matchInfo.dateDifference);
      if (dateDiffCmp != 0) return dateDiffCmp;

      final timeDiffCmp =
          a.matchInfo.timeDifference.compareTo(b.matchInfo.timeDifference);
      if (timeDiffCmp != 0) return timeDiffCmp;

      final originCmp = a.schedule.origin
          .toLowerCase()
          .compareTo(b.schedule.origin.toLowerCase());
      if (originCmp != 0) return originCmp;

      final destCmp = a.schedule.destination
          .toLowerCase()
          .compareTo(b.schedule.destination.toLowerCase());
      if (destCmp != 0) return destCmp;

      return a.schedule.departureTime.compareTo(b.schedule.departureTime);
    });
  }

  return results;
}
