import 'package:flutter/material.dart';
import 'package:salink_mobile/screens/saling_tebeng/tebeng_theme.dart';

enum TebengSection {
  cariNebeng,
  tebenganSaya,
  pesan,
  tawarkan,
}

/// Bilah navigasi antar halaman Saling Tebeng (mengikuti sidebar `base_tebeng.html`).
class TebengNavBar extends StatelessWidget {
  final TebengSection activeSection;
  final VoidCallback onCariTap;
  final VoidCallback onBookingsTap;
  final VoidCallback onMessagesTap;
  final VoidCallback onOfferTap;
  final bool isAuthenticated;

  const TebengNavBar({
    super.key,
    required this.activeSection,
    required this.onCariTap,
    required this.onBookingsTap,
    required this.onMessagesTap,
    required this.onOfferTap,
    this.isAuthenticated = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: TebengTheme.lightButter,
        border: Border(
          bottom: BorderSide(color: TebengTheme.darkBrown, width: 2),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _NavPill(
              icon: Icons.home_outlined,
              label: 'Cari Nebeng',
              isActive: activeSection == TebengSection.cariNebeng,
              onTap: onCariTap,
            ),
            if (isAuthenticated) ...[
              const SizedBox(width: 8),
              _NavPill(
                icon: Icons.event_available_outlined,
                label: 'Tebengan Saya',
                isActive: activeSection == TebengSection.tebenganSaya,
                onTap: onBookingsTap,
              ),
              const SizedBox(width: 8),
              _NavPill(
                icon: Icons.chat_bubble_outline,
                label: 'Pesan',
                isActive: activeSection == TebengSection.pesan,
                onTap: onMessagesTap,
              ),
              const SizedBox(width: 8),
              _OfferCtaPill(
                isActive: activeSection == TebengSection.tawarkan,
                onTap: onOfferTap,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavPill({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isActive ? null : onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? TebengTheme.cream : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: isActive
                ? Border.all(color: TebengTheme.darkBrown, width: 2)
                : Border.all(
                    color: TebengTheme.darkBrown.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
            boxShadow: isActive
                ? const [
                    BoxShadow(color: TebengTheme.darkBrown, offset: Offset(2, 2)),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: TebengTheme.darkBrown),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Anton',
                  fontSize: 13,
                  letterSpacing: 0.3,
                  color: TebengTheme.darkBrown,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfferCtaPill extends StatelessWidget {
  final bool isActive;
  final VoidCallback onTap;

  const _OfferCtaPill({
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isActive ? null : onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: TebengTheme.pillContainer(
            color: isActive ? TebengTheme.primaryRust : TebengTheme.accentYellow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_road,
                size: 17,
                color: isActive ? TebengTheme.white : TebengTheme.darkBrown,
              ),
              const SizedBox(width: 6),
              Text(
                'Tawarkan Tebengan',
                style: TextStyle(
                  fontFamily: 'Anton',
                  fontSize: 13,
                  letterSpacing: 0.3,
                  color: isActive ? TebengTheme.white : TebengTheme.darkBrown,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
