import 'package:flutter/material.dart';
import 'package:salink_mobile/models/borrow_item.dart';
import 'package:salink_mobile/screens/saling_pinjam/pinjam_utils.dart';
import 'package:salink_mobile/theme/salink_colors.dart';

/// Kalender "Jadwal Pinjam" (minggu mulai Minggu, sama dengan web).
/// Hari di luar bulan tampil redup, hari lewat tidak bisa dipilih,
/// dan pinjaman aktif user dilabeli di tanggalnya.
class PinjamCalendarWidget extends StatelessWidget {
  final DateTime month; // tanggal 1 bulan yang ditampilkan
  final DateTime selectedDate;
  final List<ActiveBorrowSlot> bookings;
  final ValueChanged<DateTime> onDateSelected;
  final VoidCallback? onPrevMonth; // null = tombol nonaktif
  final VoidCallback onNextMonth;

  const PinjamCalendarWidget({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.onDateSelected,
    required this.onNextMonth,
    this.onPrevMonth,
    this.bookings = const [],
  });

  static const List<String> _days = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

  Widget _navButton(IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.35 : 1,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: SaLinkColors.creamLight,
            shape: BoxShape.circle,
            boxShadow: onTap == null
                ? null
                : const [BoxShadow(color: SaLinkColors.brown, offset: Offset(0, 2))],
          ),
          child: Icon(icon, size: 18, color: SaLinkColors.brown),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now());
    final selected = dateOnly(selectedDate);

    // Susun minggu: mulai dari hari Minggu sebelum/pada tanggal 1
    final first = DateTime(month.year, month.month, 1);
    final leading = first.weekday % 7; // Minggu = 0
    final gridStart = first.subtract(Duration(days: leading));
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final weekCount = ((leading + daysInMonth) / 7).ceil();

    final rows = <Widget>[];
    for (var w = 0; w < weekCount; w++) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Row(
            children: List.generate(7, (d) {
              final day = gridStart.add(Duration(days: w * 7 + d));
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: d == 6 ? 0 : 5),
                  child: _cell(day, today, selected),
                ),
              );
            }),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _navButton(Icons.chevron_left, onPrevMonth),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                'Jadwal Pinjam · ${kBulan[month.month - 1]} ${month.year}',
                textAlign: TextAlign.center,
                style: anton(16),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            _navButton(Icons.chevron_right, onNextMonth),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: _days
              .map((d) => Expanded(
                    child: Text(
                      d.substring(0, 3),
                      textAlign: TextAlign.center,
                      style: anton(10, color: SaLinkColors.orange),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 6),
        ...rows,
      ],
    );
  }

  Widget _cell(DateTime day, DateTime today, DateTime selected) {
    final inMonth = day.month == month.month;
    final isPast = day.isBefore(today);
    final isToday = day == today;
    final isSelected = day == selected;
    final dayBookings = bookings.where((b) {
      final s = dateOnly(b.startDate);
      final e = dateOnly(b.endDate);
      return !day.isBefore(s) && !day.isAfter(e);
    }).toList();

    final bool disabled = isPast || !inMonth;
    final Color bg = isSelected
        ? SaLinkColors.yellow
        : (inMonth && !isPast
            ? SaLinkColors.creamLight
            : SaLinkColors.creamLight.withValues(alpha: 0.55));
    final Color numColor = inMonth && !isPast
        ? SaLinkColors.brown
        : SaLinkColors.brown.withValues(alpha: 0.35);

    return GestureDetector(
      onTap: disabled ? null : () => onDateSelected(day),
      child: AspectRatio(
        aspectRatio: 0.92,
        child: Container(
          padding: const EdgeInsets.fromLTRB(5, 4, 3, 3),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: isToday ? Border.all(color: SaLinkColors.orange, width: 1.6) : null,
            boxShadow: isSelected
                ? const [BoxShadow(color: SaLinkColors.brown, offset: Offset(0, 3))]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${day.day}', style: anton(11, color: numColor)),
              const Spacer(),
              if (dayBookings.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                  decoration: BoxDecoration(
                    color: SaLinkColors.brown,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    dayBookings.first.item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 7, color: Colors.white, height: 1.1),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}