import 'package:flutter/material.dart';
import 'package:salink_mobile/models/borrow_item.dart';
import 'package:salink_mobile/theme/salink_colors.dart';

const List<String> kHari = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
];
const List<String> kBulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const List<String> kBulanSingkat = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Pengajuan dengan status ini masih "memakan" slot peminjam (sama dengan web).
const List<String> kActiveStatuses = ['PENDING', 'APPROVED', 'ONGOING'];
const int kMaxActiveBorrows = 2;
const int kMaxEndOptions = 31;

const List<Map<String, String>> kCategoryOptions = [
  {'value': 'ACADEMIC', 'label': 'Akademik & Formal (Jas Almamater, Toga, Kemeja)'},
  {'value': 'TRAVEL', 'label': 'Travel & Koper (Koper, Carrier, Tas Gunung)'},
  {'value': 'ELECTRONICS', 'label': 'Elektronik & Aksesori (Kalkulator, Adapter, Kabel)'},
  {'value': 'TOOLS', 'label': 'Peralatan & Hobi (Perkakas Kos, Alat Olahraga, Musik)'},
  {'value': 'OTHER', 'label': 'Lain-lain'},
];

const List<Map<String, String>> kConditionOptions = [
  {'value': 'LIKE_NEW', 'label': 'Sangat Baik (Mulus)'},
  {'value': 'GOOD', 'label': 'Baik / Layak Pakai'},
  {'value': 'FAIR', 'label': 'Ada Minus (Tetap Berfungsi)'},
];

String categoryLabel(String value) {
  for (final o in kCategoryOptions) {
    if (o['value'] == value) return o['label']!;
  }
  return 'Lain-lain';
}

String conditionLabel(String value) {
  for (final o in kConditionOptions) {
    if (o['value'] == value) return o['label']!;
  }
  return value;
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// "Minggu, 6 Desember 2026"
String formatLabel(DateTime d) =>
    '${kHari[d.weekday - 1]}, ${d.day} ${kBulan[d.month - 1]} ${d.year}';

/// "04/11/2026"
String formatDMY(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// "2026-11-04" (format yang dipakai API)
String toYmd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String rupiah(int value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return 'Rp $buf';
}

/// "Tanpa jaminan" atau "Rp 100.000"
String depositLabel(String fee) {
  final n = int.tryParse(fee.split('.').first) ?? 0;
  return n <= 0 ? 'Tanpa jaminan' : rupiah(n);
}

String itemStatusLabel(String status) {
  switch (status) {
    case 'AVAILABLE':
      return 'TERSEDIA';
    case 'BORROWED':
      return 'SEDANG DIPINJAM';
    default:
      return 'TIDAK TERSEDIA';
  }
}

/// Pilihan tanggal kembali (sama logikanya dengan end_date_options di web):
/// dibatasi max_duration_days dan maksimal [kMaxEndOptions] hari.
List<DateTime> endDateOptions(BorrowItem item, DateTime start) {
  final days = item.maxDurationDays < kMaxEndOptions ? item.maxDurationDays : kMaxEndOptions;
  final count = days < 1 ? 1 : days;
  return List.generate(count, (i) => start.add(Duration(days: i)));
}

String endOptionLabel(DateTime start, DateTime end) {
  final days = end.difference(start).inDays + 1;
  return 's/d ${end.day} ${kBulanSingkat[end.month - 1]} ($days hari)';
}

TextStyle anton(double size, {Color color = SaLinkColors.brown, double spacing = 0.3}) =>
    TextStyle(fontFamily: 'Anton', fontSize: size, color: color, letterSpacing: spacing);

/// Pill kecil untuk status (barang maupun pengajuan).
class StatusPill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const StatusPill({
    super.key,
    required this.text,
    required this.background,
    required this.foreground,
  });

  factory StatusPill.item(String status) {
    final available = status == 'AVAILABLE';
    return StatusPill(
      text: itemStatusLabel(status),
      background: available ? SaLinkColors.yellow : SaLinkColors.brown,
      foreground: available ? SaLinkColors.brown : Colors.white,
    );
  }

  factory StatusPill.request(String status) {
    switch (status) {
      case 'PENDING':
        return const StatusPill(
          text: 'MENUNGGU PERSETUJUAN PEMILIK',
          background: SaLinkColors.yellow,
          foreground: SaLinkColors.brown,
        );
      case 'APPROVED':
        return const StatusPill(
          text: 'DISETUJUI, MENUNGGU SERAH-TERIMA',
          background: SaLinkColors.orange,
          foreground: Colors.white,
        );
      case 'ONGOING':
        return const StatusPill(
          text: 'SEDANG BERLANGSUNG / BARANG SUDAH DIAMBIL',
          background: SaLinkColors.brown,
          foreground: Colors.white,
        );
      case 'RETURNED':
        return const StatusPill(
          text: 'SUDAH DIKEMBALIKAN',
          background: Color(0xFFEFE3CC),
          foreground: Color(0xFF7A5A2E),
        );
      case 'REJECTED':
        return const StatusPill(
          text: 'DITOLAK',
          background: Color(0xFFFADADD),
          foreground: Color(0xFFB3261E),
        );
      case 'CANCELLED':
        return const StatusPill(
          text: 'DIBATALKAN',
          background: Color(0xFFFADADD),
          foreground: Color(0xFFB3261E),
        );
      default:
        return StatusPill(
          text: status,
          background: SaLinkColors.cream,
          foreground: SaLinkColors.brown,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: anton(9, color: foreground, spacing: 0.3),
      ),
    );
  }
}

/// Gambar barang: kotak kuning dengan ikon gambar kalau tidak ada foto.
class PinjamImage extends StatelessWidget {
  final String? url;
  final double? size;
  final double radius;
  final double iconSize;

  const PinjamImage({
    super.key,
    this.url,
    this.size,
    this.radius = 14,
    this.iconSize = 32,
  });

  Widget _placeholder() => Center(
        child: Icon(
          Icons.image_outlined,
          size: iconSize,
          color: SaLinkColors.orange.withValues(alpha: 0.65),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final hasUrl = url != null && url!.trim().isNotEmpty && url != 'null';
    final child = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        color: SaLinkColors.yellow,
        child: hasUrl
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, _, _) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
    if (size == null) return child;
    return SizedBox(width: size, height: size, child: child);
  }
}

/// Tombol bulat dengan "bayangan bawah" khas SaLink web.
class PinjamButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final bool danger;
  final bool dense;

  const PinjamButton({
    super.key,
    required this.label,
    this.onPressed,
    this.outlined = false,
    this.danger = false,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final Color bg = outlined ? Colors.transparent : SaLinkColors.yellow;
    final Color fg = danger ? const Color(0xFFB3261E) : SaLinkColors.brown;
    return GestureDetector(
      onTap: onPressed,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: dense ? 14 : 20, vertical: dense ? 7 : 11),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: outlined
                ? Border.all(color: danger ? const Color(0xFFB3261E) : const Color(0xFFD9C79A), width: 1.5)
                : null,
            boxShadow: outlined
                ? null
                : const [BoxShadow(color: SaLinkColors.brown, offset: Offset(0, 3))],
          ),
          child: Text(label, textAlign: TextAlign.center, style: anton(dense ? 11 : 13, color: fg)),
        ),
      ),
    );
  }
}

void showPinjamSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? const Color(0xFFB3261E) : SaLinkColors.brown,
      ),
    );
}