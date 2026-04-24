import 'package:flutter/material.dart';

class RegisterProgressIndicator extends StatelessWidget {
  final int step; // 1, 2 ou 3

  const RegisterProgressIndicator({
    super.key,
    required this.step,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        /// 🔢 INDICATEUR NUMÉROTÉ (FINTECH)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(3, (index) {
            final current = index + 1;
            return _StepCircle(
              number: current,
              isCompleted: current < step,
              isCurrent: current == step,
            );
          }),
        ),

        const SizedBox(height: 12),

        /// 📊 BARRE DE PROGRESSION ANIMÉE
        Row(
          children: List.generate(3, (index) {
            final current = index + 1;
            final bool isActive = current <= step;

            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                margin: EdgeInsets.only(right: index < 2 ? 8 : 0),
                height: 6,
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFF5F9CFF) : Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// ─────────────────────────────
/// 🔵 STEP CIRCLE — FINTECH PREMIUM
/// ─────────────────────────────
class _StepCircle extends StatelessWidget {
  final int number;
  final bool isCompleted;
  final bool isCurrent;

  const _StepCircle({
    required this.number,
    required this.isCompleted,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    final Color primary = const Color(0xFF5F9CFF);

    return AnimatedScale(
      duration: const Duration(milliseconds: 250),
      scale: isCurrent ? 1.15 : 1.0,
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: isCompleted || isCurrent ? primary : const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(17),
          boxShadow: isCurrent
              ? [
                  BoxShadow(
                    color: primary.withValues(alpha: 0.45),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
          border: Border.all(
            color: isCurrent ? primary : Colors.white24,
            width: isCurrent ? 2 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          number.toString(),
          style: TextStyle(
            color: isCompleted || isCurrent ? Colors.white : Colors.white54,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
