import 'package:flutter/material.dart';
import 'package:salink_mobile/models/borrow_item.dart';
import 'package:salink_mobile/screens/saling_pinjam/pinjam_utils.dart';
import 'package:salink_mobile/theme/salink_colors.dart';

/// Kartu barang di grid "Barang": foto di atas, panel krem berisi nama, lokasi, dan status.
/// Kalau [onEdit] / [onDelete] diisi, muncul tombol Edit & Hapus (dipakai di "Barang Saya").
class PinjamItemCard extends StatelessWidget {
  final BorrowItem item;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool showLocation;

  const PinjamItemCard({
    super.key,
    required this.item,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.showLocation = true,
  });

  @override
  Widget build(BuildContext context) {
    final hasActions = onEdit != null || onDelete != null;

    return Container(
      decoration: BoxDecoration(
        color: SaLinkColors.yellow,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: SaLinkColors.orange, offset: Offset(0, 3))],
      ),
      padding: const EdgeInsets.all(5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: PinjamImage(url: item.imageUrl, radius: 18, iconSize: 38),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                      decoration: BoxDecoration(
                        color: SaLinkColors.creamLight,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.name.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: anton(13),
                          ),
                          if (showLocation) ...[
                            const SizedBox(height: 3),
                            Text(
                              item.pickupLocation,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: SaLinkColors.orange,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: StatusPill.item(item.status),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (hasActions) ...[
            const SizedBox(height: 5),
            Row(
              children: [
                if (onEdit != null)
                  Expanded(child: _miniButton('Edit', SaLinkColors.brown, onEdit!)),
                if (onEdit != null && onDelete != null) const SizedBox(width: 5),
                if (onDelete != null)
                  Expanded(child: _miniButton('Hapus', const Color(0xFFB3261E), onDelete!)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniButton(String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: SaLinkColors.creamLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label, textAlign: TextAlign.center, style: anton(11, color: color)),
      ),
    );
  }
}