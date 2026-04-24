import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

class BalanceCard extends StatefulWidget {
  final int balanceFcfa;
  final int lockedFcfa;
  final VoidCallback onTapLocked;
  final bool isLoading;
  final bool isHidden;
  final VoidCallback onToggleVisibility;

  const BalanceCard({
    super.key,
    required this.balanceFcfa,
    required this.lockedFcfa,
    required this.onTapLocked,
    this.isLoading = false,
    required this.isHidden,
    required this.onToggleVisibility,
  });

  @override
  State<BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<BalanceCard> {
  void _handleTapLocked() {
    if (widget.isLoading) return;
    widget.onTapLocked();
  }

  void _toggleVisibility() {
    if (widget.isLoading) return;
    widget.onToggleVisibility();
  }

  bool get _hasVisibleBalanceData =>
      widget.balanceFcfa > 0 || widget.lockedFcfa > 0;

  bool get _showInitialSkeleton => widget.isLoading && !_hasVisibleBalanceData;

  @override
  Widget build(BuildContext context) {
    const radius = 22.0;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: widget.isLoading ? 0.98 : 1.0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF152449),
                  Color(0xFF111A35),
                  Color(0xFF1A1033),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.10),
              ),
              boxShadow: [
                BoxShadow(
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                  color: Colors.black.withValues(alpha: 0.34),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -20,
                  right: -20,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF8A5CFF).withValues(alpha: 0.10),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -26,
                  left: -16,
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF4DA3FF).withValues(alpha: 0.07),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(radius),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.12),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.10),
                          ],
                          stops: const [0.0, 0.42, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Votre solde",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (widget.isLoading && !_showInitialSkeleton) ...[
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white.withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: _showInitialSkeleton
                                ? const _SkeletonLine(
                                    key: ValueKey('balance_skeleton'),
                                    width: 150,
                                    height: 22,
                                  )
                                : Text(
                                    widget.isHidden
                                        ? "•••••••• FCFA"
                                        : _Formatters.fmtFcfa(
                                            widget.balanceFcfa,
                                          ),
                                    key: ValueKey(
                                      'balance_${widget.balanceFcfa}_${widget.isHidden}',
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: widget.isLoading ? 0.92 : 1.0,
                                      ),
                                      fontSize: 18.6,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0.10,
                                      height: 1.0,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: _toggleVisibility,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            height: 34,
                            width: 42,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: Colors.white.withValues(alpha: 0.12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                            ),
                            child: Icon(
                              widget.isHidden
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              size: 18,
                              color: Colors.white.withValues(
                                alpha: widget.isLoading ? 0.72 : 0.94,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _LockedCrystalPill(
                      hidden: widget.isHidden,
                      lockedFcfa: widget.lockedFcfa,
                      onTap: _handleTapLocked,
                      isLoading: _showInitialSkeleton,
                      sheenMode: _SheenMode.periodic,
                      sweepDuration: const Duration(milliseconds: 900),
                      pauseBetweenSweeps: const Duration(seconds: 6),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _SheenMode {
  loop,
  periodic,
}

class _LockedCrystalPill extends StatelessWidget {
  final bool hidden;
  final int lockedFcfa;
  final VoidCallback onTap;
  final bool isLoading;
  final _SheenMode sheenMode;
  final Duration sweepDuration;
  final Duration pauseBetweenSweeps;

  const _LockedCrystalPill({
    required this.hidden,
    required this.lockedFcfa,
    required this.onTap,
    required this.isLoading,
    required this.sheenMode,
    required this.sweepDuration,
    required this.pauseBetweenSweeps,
  });

  @override
  Widget build(BuildContext context) {
    const radius = 16.0;

    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(radius),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                color: Colors.white.withValues(alpha: 0.07),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      color: Colors.white.withValues(alpha: 0.88),
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "Fonds sécurisés",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontWeight: FontWeight.w700,
                            fontSize: 13.0,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          "Voir le coffre-fort",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.58),
                            fontWeight: FontWeight.w500,
                            fontSize: 11.1,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: Colors.white.withValues(alpha: 0.62),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.05),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.08),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (!isLoading)
              Positioned.fill(
                child: IgnorePointer(
                  child: sheenMode == _SheenMode.loop
                      ? _CrystalSheenLoop(
                          borderRadius: radius,
                          sweepDuration: sweepDuration,
                        )
                      : _CrystalSheenPeriodic(
                          borderRadius: radius,
                          sweepDuration: sweepDuration,
                          pause: pauseBetweenSweeps,
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonLine extends StatefulWidget {
  final double width;
  final double height;

  const _SkeletonLine({
    super.key,
    required this.width,
    required this.height,
  });

  @override
  State<_SkeletonLine> createState() => _SkeletonLineState();
}

class _SkeletonLineState extends State<_SkeletonLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value;
          return CustomPaint(
            size: Size(widget.width, widget.height),
            painter: _ShimmerPainter(t: t),
            child: child,
          );
        },
        child: const SizedBox.shrink(),
      ),
    );
  }
}

class _ShimmerPainter extends CustomPainter {
  final double t;

  _ShimmerPainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()..color = Colors.white.withValues(alpha: 0.10);
    canvas.drawRect(Offset.zero & size, base);

    final dx = (t * (size.width + 60)) - 60;
    final rect = Rect.fromLTWH(dx, 0, 60, size.height);

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.transparent,
          Colors.white.withValues(alpha: 0.16),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);

    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _ShimmerPainter oldDelegate) {
    return oldDelegate.t != t;
  }
}

class _CrystalSheenLoop extends StatefulWidget {
  final double borderRadius;
  final Duration sweepDuration;

  const _CrystalSheenLoop({
    required this.borderRadius,
    required this.sweepDuration,
  });

  @override
  State<_CrystalSheenLoop> createState() => _CrystalSheenLoopState();
}

class _CrystalSheenLoopState extends State<_CrystalSheenLoop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: widget.sweepDuration,
    )..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final travel = w + 140;

          return AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              final t = _c.value;
              final dx = (t * travel) - (travel / 2);

              return Transform.translate(
                offset: Offset(dx, 0),
                child: Transform.rotate(
                  angle: -0.35,
                  child: child,
                ),
              );
            },
            child: const _SheenBand(),
          );
        },
      ),
    );
  }
}

class _CrystalSheenPeriodic extends StatefulWidget {
  final double borderRadius;
  final Duration sweepDuration;
  final Duration pause;

  const _CrystalSheenPeriodic({
    required this.borderRadius,
    required this.sweepDuration,
    required this.pause,
  });

  @override
  State<_CrystalSheenPeriodic> createState() => _CrystalSheenPeriodicState();
}

class _CrystalSheenPeriodicState extends State<_CrystalSheenPeriodic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _pauseTimer;

  @override
  void initState() {
    super.initState();

    _c = AnimationController(
      vsync: this,
      duration: widget.sweepDuration,
    );

    _c.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _pauseTimer?.cancel();
        _pauseTimer = Timer(widget.pause, () {
          if (!mounted) return;
          _c.forward(from: 0);
        });
      }
    });

    _pauseTimer = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      _c.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _pauseTimer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final travel = w + 140;

          return AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              if (!_c.isAnimating) {
                return const SizedBox.shrink();
              }

              final t = _c.value;
              final dx = (t * travel) - (travel / 2);

              return Transform.translate(
                offset: Offset(dx, 0),
                child: Transform.rotate(
                  angle: -0.35,
                  child: child,
                ),
              );
            },
            child: const _SheenBand(),
          );
        },
      ),
    );
  }
}

class _SheenBand extends StatelessWidget {
  const _SheenBand();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 90,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: 0.16),
            Colors.white.withValues(alpha: 0.06),
            Colors.transparent,
          ],
          stops: const [0.0, 0.46, 0.62, 1.0],
        ),
      ),
    );
  }
}

class _Formatters {
  static String fmtFcfa(int v) {
    final s = v.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
    return "$s FCFA";
  }
}
