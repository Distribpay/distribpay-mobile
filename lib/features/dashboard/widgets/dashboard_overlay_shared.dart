import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// ======================================================
/// ✅ Shell overlay partagé
/// ======================================================
class DashboardActionOverlayShell extends StatelessWidget {
  final Widget child;
  final double blurSigma;
  final Color barrierColor;
  final EdgeInsets margin;
  final double maxWidth;

  const DashboardActionOverlayShell({
    super.key,
    required this.child,
    this.blurSigma = 6.0,
    this.barrierColor = const Color(0x88000000),
    this.margin = const EdgeInsets.all(18),
    this.maxWidth = 336,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: blurSigma,
                  sigmaY: blurSigma,
                ),
                child: Container(color: barrierColor),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Padding(
                  padding: margin,
                  child: GestureDetector(
                    onTap: () {},
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ======================================================
/// ✅ Carte overlay partagée
/// ======================================================
class DashboardActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget body;

  const DashboardActionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF111214);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
        boxShadow: const [
          BoxShadow(
            blurRadius: 26,
            offset: Offset(0, 14),
            color: Color(0x66000000),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                height: 4,
                width: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 10, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 36,
                      width: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.06),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Icon(
                        icon,
                        color: Colors.white.withValues(alpha: 0.90),
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14.6,
                            height: 1.18,
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        height: 34,
                        width: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.06),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.84),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 16),
                child: body,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ======================================================
/// ✅ Bouton segmenté partagé
/// ======================================================
class DashboardSegBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const DashboardSegBtn({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF7E63FF).withValues(alpha: 0.92)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: active
              ? [
                  BoxShadow(
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                    color: const Color(0xFF8F6CFF).withValues(alpha: 0.22),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: active ? Colors.white : Colors.white.withValues(alpha: 0.72),
            fontWeight: FontWeight.w500,
            fontSize: 11.9,
            height: 1.0,
          ),
        ),
      ),
    );
  }
}

/// ======================================================
/// ✅ Ligne détail preview partagée
/// ======================================================
class DashboardPreviewDetailLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const DashboardPreviewDetailLine({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.50),
              fontSize: 10.8,
              fontWeight: FontWeight.w400,
              height: 1.2,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? Colors.white.withValues(alpha: 0.92),
              fontSize: 11.2,
              fontWeight: FontWeight.w500,
              height: 1.22,
            ),
          ),
        ),
      ],
    );
  }
}

/// ======================================================
/// ✅ Tabs segmentées partagées
/// ======================================================
class DashboardSegmentedTabs extends StatelessWidget {
  final String left;
  final String right;
  final int value;
  final ValueChanged<int> onChanged;

  const DashboardSegmentedTabs({
    super.key,
    required this.left,
    required this.right,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1B1F),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: DashboardSegBtn(
              label: left,
              active: value == 0,
              onTap: () => onChanged(0),
            ),
          ),
          Expanded(
            child: DashboardSegBtn(
              label: right,
              active: value == 1,
              onTap: () => onChanged(1),
            ),
          ),
        ],
      ),
    );
  }
}

/// ======================================================
/// ✅ Formatter uppercase partagé
/// ======================================================
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}
