import 'package:flutter/material.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_matching.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_theme.dart';

/// Kartu tawaran tebengan bergaya `.ride-card` dari `saling_tebeng.html`.
class TebengRideCard extends StatelessWidget {
  final TebengSearchResult result;
  final bool searched;
  final VoidCallback? onJoinTap;
  final VoidCallback? onChatTap;
  final bool showActions;

  const TebengRideCard({
    super.key,
    required this.result,
    required this.searched,
    this.onJoinTap,
    this.onChatTap,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    final schedule = result.schedule;
    final match = result.matchInfo;
    final isDifferentDate = searched && !match.dayMatched;
    final vehicleType = schedule.vehicle?.vehicleType ?? 'motor';
    final isMotor = vehicleType == 'motor';

    return Container(
      decoration: TebengTheme.flatCard(
        color: isDifferentDate
            ? TebengTheme.lightButter
            : TebengTheme.accentYellow,
        radius: 20,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Baris atas: Driver + Match Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar & Nama Driver
              SizedBox(
                width: 78,
                child: Column(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: TebengTheme.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: TebengTheme.darkBrown,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.person,
                        size: 36,
                        color: TebengTheme.darkBrown,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      schedule.driverUsername.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Anton',
                        fontSize: 13,
                        letterSpacing: 0.5,
                        color: TebengTheme.darkBrown,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              // Detail Waktu, Rute, Kursi, Harga, Hari
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 18,
                          color: TebengTheme.darkBrown,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          schedule.formattedDepartureTime,
                          style: const TextStyle(
                            fontFamily: 'Anton',
                            fontSize: 18,
                            color: TebengTheme.darkBrown,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const Spacer(),
                        if (searched && match.matchLabel.isNotEmpty)
                          _MatchBadge(
                            label: match.matchLabel,
                            dayMatched: match.dayMatched,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '[${schedule.origin.toUpperCase()}]',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Anton',
                        fontSize: 16,
                        letterSpacing: 0.4,
                        color: TebengTheme.darkBrown,
                      ),
                    ),
                    Text(
                      '→ ${schedule.destination.toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Anton',
                        fontSize: 14,
                        letterSpacing: 0.3,
                        color: TebengTheme.darkBrown,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Available Kursi : ${result.availableSeats}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: TebengTheme.darkBrown,
                      ),
                    ),
                    Text(
                      'Nominal : ${schedule.formattedPrice}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: TebengTheme.darkBrown,
                      ),
                    ),
                    Text(
                      'Hari: ${result.weekday} (${TebengTheme.formatDateShort(result.occurrenceDate)})',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: TebengTheme.darkBrown,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Ilustrasi Rute (.route-svg)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: TebengTheme.cream.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: TebengTheme.darkBrown.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isMotor ? Icons.two_wheeler : Icons.directions_car,
                  size: 28,
                  color: TebengTheme.darkBrown,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: CustomPaint(
                      painter: _RouteIllustrationPainter(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isMotor ? Icons.two_wheeler : Icons.directions_car,
                  size: 22,
                  color: TebengTheme.darkBrown,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Baris tombol aksi (.ride-card__actions)
          if (showActions)
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 8,
              children: [
                if (result.isOwnOffer)
                  _StatusPill(label: 'Tawaran Anda')
                else if (result.alreadyBooked)
                  _StatusPill(label: 'Sudah Bergabung')
                else if (result.availableSeats <= 0)
                  _StatusPill(label: 'Kursi Penuh')
                else
                  ElevatedButton(
                    onPressed: onJoinTap,
                    style: TebengTheme.whitePillButtonStyle(),
                    child: const Text('Gabung Nebeng'),
                  ),
                if (!result.isOwnOffer)
                  ElevatedButton(
                    onPressed: onChatTap,
                    style: TebengTheme.whitePillButtonStyle(),
                    child: const Text('Chat'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MatchBadge extends StatelessWidget {
  final String label;
  final bool dayMatched;

  const _MatchBadge({
    required this.label,
    required this.dayMatched,
  });

  @override
  Widget build(BuildContext context) {
    final isSearah = label == 'Searah';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: dayMatched ? TebengTheme.darkBrown : TebengTheme.cream,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: TebengTheme.darkBrown, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontFamily: 'Anton',
              fontSize: 12,
              letterSpacing: 0.4,
              color: dayMatched ? TebengTheme.cream : TebengTheme.darkBrown,
            ),
          ),
          if (isSearah) ...[
            const SizedBox(width: 5),
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dayMatched ? TebengTheme.cream : TebengTheme.darkBrown,
              ),
              child: Icon(
                Icons.check,
                size: 11,
                color:
                    dayMatched ? TebengTheme.darkBrown : TebengTheme.accentYellow,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;

  const _StatusPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: TebengTheme.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: TebengTheme.darkBrown.withValues(alpha: 0.6),
          width: 2,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Anton',
          fontSize: 13,
          letterSpacing: 0.4,
          color: TebengTheme.darkBrown.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}

class _RouteIllustrationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = TebengTheme.darkBrown
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..color = TebengTheme.darkBrown
      ..style = PaintingStyle.fill;

    final points = [
      Offset(size.width * 0.03, size.height * 0.78),
      Offset(size.width * 0.20, size.height * 0.28),
      Offset(size.width * 0.36, size.height * 0.68),
      Offset(size.width * 0.52, size.height * 0.18),
      Offset(size.width * 0.74, size.height * 0.74),
      Offset(size.width * 0.96, size.height * 0.26),
    ];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, linePaint);
    canvas.drawCircle(points.first, 4, dotPaint);
    canvas.drawCircle(points.last, 4, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
