import 'dart:ui';

import 'package:flutter/material.dart';

class UnlockSuccessScreen extends StatelessWidget {
  final int amount;
  final int penalty;
  final int netAmount;

  const UnlockSuccessScreen({
    super.key,
    required this.amount,
    required this.penalty,
    required this.netAmount,
  });

  String _fmtFcfa(int v) {
    final s = v.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
    return '$s FCFA';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isCompact = size.width < 390;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF07080C),
        body: Stack(
          children: [
            const _UnlockSuccessBackground(),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      isCompact ? 10 : 12,
                      6,
                      isCompact ? 10 : 12,
                      0,
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 48),
                        const Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Déblocage effectué',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Fonds disponibles',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        isCompact ? 16 : 20,
                        18,
                        isCompact ? 16 : 20,
                        24,
                      ),
                      child: Column(
                        children: [
                          _GlassSuccessPanel(
                            child: Column(
                              children: [
                                Container(
                                  width: isCompact ? 62 : 70,
                                  height: isCompact ? 62 : 70,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFF4BE38A)
                                        .withValues(alpha: 0.16),
                                    border: Border.all(
                                      color: const Color(0xFF77F2A3)
                                          .withValues(alpha: 0.28),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        blurRadius: 24,
                                        color: const Color(0xFF46D37A)
                                            .withValues(alpha: 0.28),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.check_circle_rounded,
                                    size: 36,
                                    color: Color(0xFF77F2A3),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'Fonds débloqués avec succès',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isCompact ? 18 : 19.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Le montant net a été reversé vers votre solde principal.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: isCompact ? 12.2 : 12.8,
                                    height: 1.45,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _GlassSuccessCard(
                                  child: Column(
                                    children: [
                                      _row(
                                        'Montant demandé',
                                        _fmtFcfa(amount),
                                      ),
                                      const SizedBox(height: 10),
                                      _row(
                                        'Pénalité appliquée',
                                        '-${_fmtFcfa(penalty)}',
                                        valueColor: const Color(0xFFFF9F9F),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        child: Container(
                                          height: 1,
                                          color: Colors.white.withValues(
                                            alpha: 0.08,
                                          ),
                                        ),
                                      ),
                                      _row(
                                        'Montant reçu',
                                        _fmtFcfa(netAmount),
                                        highlight: true,
                                        valueColor: const Color(0xFF77F2A3),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),
                                SizedBox(
                                  width: double.infinity,
                                  height: isCompact ? 48 : 50,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(18),
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFFFFFFFF),
                                          Color(0xFFF3F5FF),
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          blurRadius: 18,
                                          offset: const Offset(0, 10),
                                          color: const Color(0xFF7B61FF)
                                              .withValues(alpha: 0.18),
                                        ),
                                      ],
                                    ),
                                    child: ElevatedButton(
                                      onPressed: () {
                                        Navigator.popUntil(
                                          context,
                                          (route) => route.isFirst,
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        elevation: 0,
                                        shadowColor: Colors.transparent,
                                        backgroundColor: Colors.transparent,
                                        foregroundColor:
                                            const Color(0xFF3E49D8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(18),
                                        ),
                                      ),
                                      child: Text(
                                        'Retour au tableau de bord',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: isCompact ? 14 : 14.6,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    String label,
    String value, {
    bool highlight = false,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 12.6,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? (highlight ? Colors.white : Colors.white),
              fontSize: highlight ? 16.4 : 13,
              fontWeight: highlight ? FontWeight.w800 : FontWeight.w700,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}

class _UnlockSuccessBackground extends StatelessWidget {
  const _UnlockSuccessBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF090B18),
                Color(0xFF080914),
                Color(0xFF07080C),
              ],
            ),
          ),
        ),
        Positioned(
          top: -120,
          left: -60,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF7B61FF).withValues(alpha: 0.28),
              boxShadow: [
                BoxShadow(
                  blurRadius: 120,
                  spreadRadius: 22,
                  color: const Color(0xFF7B61FF).withValues(alpha: 0.34),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 200,
          right: -80,
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF4A6CFF).withValues(alpha: 0.22),
              boxShadow: [
                BoxShadow(
                  blurRadius: 110,
                  spreadRadius: 18,
                  color: const Color(0xFF4A6CFF).withValues(alpha: 0.26),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: -90,
          left: -20,
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF3E37FF).withValues(alpha: 0.18),
              boxShadow: [
                BoxShadow(
                  blurRadius: 100,
                  spreadRadius: 16,
                  color: const Color(0xFF3E37FF).withValues(alpha: 0.22),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GlassSuccessPanel extends StatelessWidget {
  final Widget child;

  const _GlassSuccessPanel({
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.12),
                Colors.white.withValues(alpha: 0.05),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.13),
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: 24,
                offset: const Offset(0, 14),
                color: Colors.black.withValues(alpha: 0.26),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GlassSuccessCard extends StatelessWidget {
  final Widget child;

  const _GlassSuccessCard({
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: const Color(0xCC0E1120),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
