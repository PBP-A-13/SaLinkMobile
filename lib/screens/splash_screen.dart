import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:salink_mobile/screens/menu.dart';
import 'package:salink_mobile/theme/salink_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _totalMs = 2700;
  late final AnimationController _c;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    )..forward().whenComplete(_finish);
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const MyHomePage(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // Animasi 0..1 untuk rentang waktu tertentu (dalam ms)
  Animation<double> _t(int startMs, int endMs, [Curve curve = Curves.easeOut]) {
    return CurvedAnimation(
      parent: _c,
      curve: Interval(startMs / _totalMs, endMs / _totalMs, curve: curve),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final fontSize = (w * 0.27).clamp(76.0, 200.0);
    final iconW = (w * 0.19).clamp(58.0, 84.0);

    final sa = _t(150, 1100, Curves.easeOutCubic);
    final link = _t(150, 1100, Curves.easeOutCubic);
    final icon = _t(1000, 1600, Curves.easeOutBack);
    final tag = _t(2000, 2600);

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish, // tap di mana saja = lewati
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.16),
              radius: 1.0,
              colors: [Color(0xFF6E3C00), SaLinkColors.brown, Color(0xFF351C00)],
              stops: [0.0, 0.52, 1.0],
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Logo love + jabat tangan
                        Opacity(
                          opacity: icon.value.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: lerpDouble(0.6, 1.0, icon.value)!,
                            child: CustomPaint(
                              size: Size(iconW, iconW * 282 / 320),
                              painter: _HandshakeHeartPainter(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        // "Sa" dari kiri, "Link" dari kanan
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Opacity(
                                opacity: sa.value.clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(-w * 0.6 * (1 - sa.value), 0),
                                  child: Text(
                                    'Sa',
                                    style: _wordStyle(fontSize, Colors.white),
                                  ),
                                ),
                              ),
                              Opacity(
                                opacity: link.value.clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(w * 0.6 * (1 - link.value), 0),
                                  child: Text(
                                    'Link',
                                    style: _wordStyle(fontSize, SaLinkColors.yellow),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 26),
                        // 4 modul
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < 4; i++)
                              _pill(['BELI', 'NEBENG', 'BAGI', 'PINJAM'][i],
                                  _t(1500 + i * 140, 2000 + i * 140, Curves.easeOutBack)),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Opacity(
                          opacity: tag.value.clamp(0.0, 1.0),
                          child: Text(
                            'Platform Mahasiswa UI',
                            style: TextStyle(
                              color: const Color(0xFFFFF6DC).withOpacity(0.72),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              // Garis progres di bawah
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) => Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      height: 6,
                      width: w * _c.value,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [SaLinkColors.orange, SaLinkColors.yellow],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Tombol lewati
              Positioned(
                right: 16,
                bottom: 28,
                child: OutlinedButton(
                  onPressed: _finish,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFFF6DC),
                    side: BorderSide(color: const Color(0xFFFFF6DC).withOpacity(0.45), width: 1.5),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  child: const Text('LEWATI',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle _wordStyle(double size, Color color) => TextStyle(
        fontFamily: 'Anton',
        fontSize: size,
        height: 0.95,
        letterSpacing: 1,
        color: color,
      );

  Widget _pill(String text, Animation<double> a) {
    return Opacity(
      opacity: a.value.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, 14 * (1 - a.value)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            border: Border.all(color: SaLinkColors.yellow, width: 2),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFFFFF6DC),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo love + jabat tangan (hasil trace dari gambar asli), warna oren SaLink.
class _HandshakeHeartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 320, size.height / 282);
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(126, 280)
      ..cubicTo(115, 275, 110, 260, 115, 249)
      ..cubicTo(118, 244, 118, 243, 114, 246)
      ..cubicTo(111, 247, 101, 247, 97, 246)
      ..cubicTo(83, 240, 79, 226, 87, 210)
      ..cubicTo(87, 209, 86, 210, 84, 210)
      ..cubicTo(80, 212, 71, 213, 67, 211)
      ..cubicTo(59, 208, 52, 199, 52, 191)
      ..cubicTo(52, 181, 53, 180, 91, 142)
      ..lineTo(126, 107)
      ..lineTo(137, 117)
      ..cubicTo(153, 133, 164, 137, 179, 135)
      ..cubicTo(201, 131, 215, 114, 214, 92)
      ..cubicTo(213, 77, 210, 72, 191, 53)
      ..lineTo(176, 38)
      ..lineTo(184, 31)
      ..cubicTo(194, 22, 202, 17, 210, 13)
      ..cubicTo(255, -5, 304, 19, 318, 66)
      ..cubicTo(320, 75, 320, 96, 318, 105)
      ..cubicTo(315, 114, 310, 125, 305, 132)
      ..cubicTo(301, 137, 283, 155, 276, 161)
      ..cubicTo(274, 162, 273, 161, 261, 149)
      ..cubicTo(245, 134, 242, 133, 230, 133)
      ..cubicTo(222, 134, 216, 136, 210, 141)
      ..cubicTo(206, 145, 201, 155, 201, 160)
      ..cubicTo(201, 163, 201, 163, 195, 164)
      ..cubicTo(182, 166, 173, 177, 170, 190)
      ..cubicTo(170, 194, 170, 194, 165, 194)
      ..cubicTo(149, 197, 137, 214, 140, 230)
      ..cubicTo(142, 238, 145, 243, 155, 254)
      ..lineTo(165, 264)
      ..lineTo(156, 272)
      ..cubicTo(144, 282, 136, 285, 126, 280)
      ..close()
      ..moveTo(192, 263)
      ..cubicTo(187, 260, 159, 231, 158, 227)
      ..cubicTo(157, 217, 167, 209, 177, 214)
      ..cubicTo(180, 216, 205, 241, 207, 245)
      ..cubicTo(214, 255, 203, 267, 192, 263)
      ..close()
      ..moveTo(222, 232)
      ..cubicTo(219, 230, 192, 203, 190, 200)
      ..cubicTo(185, 190, 196, 178, 206, 183)
      ..cubicTo(209, 185, 237, 212, 239, 215)
      ..cubicTo(244, 225, 232, 237, 222, 232)
      ..close()
      ..moveTo(255, 202)
      ..cubicTo(252, 202, 223, 173, 220, 168)
      ..cubicTo(216, 159, 226, 148, 236, 152)
      ..cubicTo(240, 154, 269, 183, 270, 187)
      ..cubicTo(273, 195, 265, 204, 255, 202)
      ..close()
      ..moveTo(32, 144)
      ..cubicTo(24, 135, 16, 126, 14, 124)
      ..cubicTo(-30, 59, 35, -22, 108, 6)
      ..cubicTo(121, 10, 128, 16, 161, 50)
      ..cubicTo(192, 81, 193, 82, 195, 87)
      ..cubicTo(200, 106, 181, 123, 163, 115)
      ..cubicTo(161, 114, 152, 106, 143, 96)
      ..lineTo(127, 80)
      ..lineTo(87, 120)
      ..lineTo(47, 159)
      ..lineTo(32, 144)
      ..close();

    canvas.drawPath(path, Paint()..color = SaLinkColors.orange..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
