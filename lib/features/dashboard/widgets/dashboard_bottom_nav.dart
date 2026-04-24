// lib/features/dashboard/widgets/dashboard_bottom_nav.dart
import 'dart:ui';

import 'package:flutter/material.dart';

class DashboardBottomNav extends StatelessWidget {
  static const double kBaseHeight = 92;

  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onTapScanner;

  const DashboardBottomNav({
    super.key,
    required this.index,
    required this.onChanged,
    required this.onTapScanner,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    const barHeight = kBaseHeight;
    const scannerOuter = 66.0;
    const double notchGap = 90.0;

    return SizedBox(
      height: barHeight + bottomInset,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 14,
            right: 14,
            bottom: 8 + bottomInset,
            child: _NotchedBar(
              height: 76,
              notchRadius: 36,
              notchWidth: notchGap,
              child: Row(
                children: [
                  Expanded(
                    child: _BottomNavItem(
                      active: index == 0,
                      label: "Accueil",
                      icon: Icons.home_rounded,
                      onTap: () => onChanged(0),
                    ),
                  ),
                  Expanded(
                    child: _BottomNavItem(
                      active: index == 1,
                      label: "Message",
                      icon: Icons.mail_rounded,
                      onTap: () => onChanged(1),
                    ),
                  ),
                  const SizedBox(width: notchGap),
                  Expanded(
                    child: _BottomNavItem(
                      active: index == 3,
                      label: "Historique",
                      icon: Icons.history_rounded,
                      onTap: () => onChanged(3),
                    ),
                  ),
                  Expanded(
                    child: _BottomNavItem(
                      active: index == 4,
                      label: "Profil",
                      icon: Icons.person_rounded,
                      onTap: () => onChanged(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 34 + bottomInset,
            child: _ScannerFab(
              onTap: onTapScanner,
              size: scannerOuter,
              active: index == 2,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotchedBar extends StatelessWidget {
  final double height;
  final double notchRadius;
  final double notchWidth;
  final Widget child;

  const _NotchedBar({
    required this.height,
    required this.notchRadius,
    required this.notchWidth,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _NotchClipper(
        notchRadius: notchRadius,
        notchWidth: notchWidth,
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF223240).withValues(alpha: 0.96),
                const Color(0xFF18242F).withValues(alpha: 0.98),
                const Color(0xFF141E27).withValues(alpha: 0.99),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.09),
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: 26,
                offset: const Offset(0, 14),
                color: Colors.black.withValues(alpha: 0.42),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.05),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                top: 0,
                child: IgnorePointer(
                  child: Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _NotchClipper extends CustomClipper<Path> {
  final double notchRadius;
  final double notchWidth;

  _NotchClipper({
    required this.notchRadius,
    required this.notchWidth,
  });

  @override
  Path getClip(Size size) {
    final r = notchRadius;
    final w = notchWidth;

    final centerX = size.width / 2;
    final left = centerX - (w / 2);
    final right = centerX + (w / 2);

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(left - 14, 0)
      ..quadraticBezierTo(left, 0, left + 9, r * 0.56)
      ..arcToPoint(
        Offset(right - 9, r * 0.56),
        radius: Radius.circular(r),
        clockwise: false,
      )
      ..quadraticBezierTo(right, 0, right + 14, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    return path;
  }

  @override
  bool shouldReclip(covariant _NotchClipper oldClipper) {
    return oldClipper.notchRadius != notchRadius ||
        oldClipper.notchWidth != notchWidth;
  }
}

class _BottomNavItem extends StatefulWidget {
  final bool active;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.active,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_BottomNavItem> createState() => _BottomNavItemState();
}

class _BottomNavItemState extends State<_BottomNavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFFB88BFF);
    const activeGlow = Color(0xFF8B5CFF);
    final inactiveColor = Colors.white.withValues(alpha: 0.68);
    final scale = _pressed ? 0.95 : 1.0;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Feedback.forTap(context);
          widget.onTap();
        },
        child: AnimatedScale(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          scale: scale,
          child: Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: widget.active ? 50 : 46,
                  height: widget.active ? 34 : 32,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: widget.active
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              activeColor.withValues(alpha: 0.22),
                              activeColor.withValues(alpha: 0.10),
                            ],
                          )
                        : null,
                    color: widget.active ? null : Colors.transparent,
                    border: widget.active
                        ? Border.all(
                            color: activeColor.withValues(alpha: 0.24),
                          )
                        : null,
                    boxShadow: widget.active
                        ? [
                            BoxShadow(
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                              color: activeGlow.withValues(alpha: 0.18),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    widget.icon,
                    size: widget.active ? 22 : 21,
                    color: widget.active ? Colors.white : inactiveColor,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  style: TextStyle(
                    color: widget.active ? Colors.white : inactiveColor,
                    fontWeight:
                        widget.active ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 10.6,
                    letterSpacing: widget.active ? 0.1 : 0,
                  ),
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScannerFab extends StatefulWidget {
  final VoidCallback onTap;
  final double size;
  final bool active;

  const _ScannerFab({
    required this.onTap,
    required this.size,
    required this.active,
  });

  @override
  State<_ScannerFab> createState() => _ScannerFabState();
}

class _ScannerFabState extends State<_ScannerFab> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = _pressed ? 0.94 : 1.0;

    final outerSize = widget.size;
    final innerSize = outerSize - 10;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        scale: scale,
        child: SizedBox(
          width: outerSize,
          height: outerSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: outerSize,
                height: outerSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF16222D),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 20,
                      spreadRadius: 1,
                      color: Colors.black.withValues(alpha: 0.42),
                    ),
                    if (widget.active)
                      BoxShadow(
                        blurRadius: 24,
                        spreadRadius: 2,
                        color: const Color(0xFF9C72FF).withValues(alpha: 0.18),
                      ),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () {
                  Feedback.forTap(context);
                  widget.onTap();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: innerSize,
                  height: innerSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF8B5CFF),
                        Color(0xFFB985FF),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: widget.active ? 22 : 18,
                        offset: const Offset(0, 8),
                        color: const Color(0xFF9C72FF).withValues(
                          alpha: widget.active ? 0.46 : 0.34,
                        ),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    size: (innerSize * 0.42).clamp(20.0, 26.0),
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
