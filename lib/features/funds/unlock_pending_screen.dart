import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:distribpay/features/funds/unlock_success_screen.dart';
import 'package:distribpay/features/funds/vault/vault_service.dart';

class UnlockPendingScreen extends StatefulWidget {
  const UnlockPendingScreen({super.key});

  @override
  State<UnlockPendingScreen> createState() => _UnlockPendingScreenState();
}

class _UnlockPendingScreenState extends State<UnlockPendingScreen> {
  Timer? _timer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;

      final vault = context.read<VaultService>();
      final pending = vault.pendingUnlock;

      if (pending == null) {
        _timer?.cancel();
        Navigator.of(context).pop();
        return;
      }

      final remaining = pending.remaining(DateTime.now());

      if (remaining == Duration.zero && !_navigated) {
        _navigated = true;
        _timer?.cancel();
        _openSuccessScreen(pending);
        return;
      }

      setState(() {});
    });
  }

  Future<void> _openSuccessScreen(PendingUnlock pending) async {
    if (!mounted) return;

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => UnlockSuccessScreen(
          amount: pending.amount,
          penalty: pending.penaltyAmount,
          netAmount: pending.netAmount,
        ),
      ),
    );
  }

  Future<void> _cancelRequest() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF151826),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Annuler la demande ?',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
          ),
        ),
        content: Text(
          'Vous pouvez encore annuler cette demande. Aucune pénalité ne sera appliquée.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.72),
            height: 1.32,
            fontSize: 12.2,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Retour'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Annuler',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await context.read<VaultService>().cancelUnlock();

      if (!mounted) return;

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Demande de déblocage annulée'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _format(Duration d) {
    final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final m = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String _formatDateTime(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mn = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yyyy • $hh:$mn';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<VaultService>(
      builder: (context, vault, _) {
        final pending = vault.pendingUnlock;
        final size = MediaQuery.of(context).size;
        final isCompact = size.width < 390;

        if (pending == null) {
          return Scaffold(
            backgroundColor: const Color(0xFF07080C),
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              centerTitle: true,
              title: const Text(
                'Déblocage en cours',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            body: const Center(
              child: Text(
                'Aucune demande de déblocage en cours.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          );
        }

        final remaining = pending.remaining(DateTime.now());
        final finished = remaining == Duration.zero;

        return Scaffold(
          backgroundColor: const Color(0xFF07080C),
          body: Stack(
            children: [
              const _PendingScreenBackground(),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        isCompact ? 8 : 10,
                        4,
                        isCompact ? 8 : 10,
                        0,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 21,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Déblocage en cours',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isCompact ? 15.4 : 15.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  'Demande de déblocage anticipé',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: isCompact ? 10.4 : 10.8,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 44),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          isCompact ? 14 : 16,
                          8,
                          isCompact ? 14 : 16,
                          18,
                        ),
                        child: Column(
                          children: [
                            _GlassPanel(
                              radius: 24,
                              padding: EdgeInsets.fromLTRB(
                                isCompact ? 14 : 15,
                                isCompact ? 14 : 15,
                                isCompact ? 14 : 15,
                                isCompact ? 14 : 15,
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    width: isCompact ? 48 : 52,
                                    height: isCompact ? 48 : 52,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color:
                                          Colors.white.withValues(alpha: 0.10),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.12),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          blurRadius: 16,
                                          color: const Color(0xFF6C63FF)
                                              .withValues(alpha: 0.18),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.hourglass_top_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Demande en attente',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: isCompact ? 15.8 : 16.4,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Votre demande de déblocage anticipé est en cours. Vous pouvez encore l’annuler pendant la période d’attente.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.72),
                                      fontSize: isCompact ? 11.1 : 11.5,
                                      height: 1.36,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _GlassMiniCard(
                                    padding:
                                        EdgeInsets.all(isCompact ? 12 : 13),
                                    child: Column(
                                      children: [
                                        _line(
                                          'Montant demandé',
                                          VaultService.fmtFcfa(pending.amount),
                                          compact: isCompact,
                                        ),
                                        const SizedBox(height: 7),
                                        _line(
                                          'Pénalité',
                                          '${VaultService.fmtPercent(pending.penaltyRate)}  (-${VaultService.fmtFcfa(pending.penaltyAmount)})',
                                          valueColor: const Color(0xFFFF9F9F),
                                          compact: isCompact,
                                        ),
                                        const SizedBox(height: 7),
                                        _line(
                                          'Montant net',
                                          VaultService.fmtFcfa(
                                              pending.netAmount),
                                          valueColor: const Color(0xFF77F2A3),
                                          compact: isCompact,
                                        ),
                                        const SizedBox(height: 7),
                                        _line(
                                          'Demandé le',
                                          _formatDateTime(pending.requestedAt),
                                          compact: isCompact,
                                        ),
                                        const SizedBox(height: 7),
                                        _line(
                                          'Déblocage prévu',
                                          _formatDateTime(pending.unlockAt),
                                          compact: isCompact,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _GlassMiniCard(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isCompact ? 12 : 14,
                                      vertical: isCompact ? 12 : 14,
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          'Temps restant',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.62),
                                            fontSize: isCompact ? 10.8 : 11.2,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            _format(remaining),
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: isCompact ? 22 : 24,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!finished) ...[
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      height: isCompact ? 40 : 42,
                                      child: OutlinedButton(
                                        onPressed:
                                            vault.busy ? null : _cancelRequest,
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(
                                            color: Color(0xFFFF6B6B),
                                            width: 1.3,
                                          ),
                                          backgroundColor:
                                              const Color(0x33FF4D4D),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: vault.busy
                                            ? const SizedBox(
                                                width: 16,
                                                height: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.redAccent,
                                                ),
                                              )
                                            : Text(
                                                'Annuler la demande',
                                                style: TextStyle(
                                                  color:
                                                      const Color(0xFFFF7A7A),
                                                  fontSize:
                                                      isCompact ? 11.8 : 12.2,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ],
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
        );
      },
    );
  }

  Widget _line(
    String label,
    String value, {
    Color? valueColor,
    required bool compact,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: compact ? 11.2 : 11.6,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? Colors.white,
              fontSize: compact ? 11.4 : 11.8,
              fontWeight: FontWeight.w800,
              height: 1.22,
            ),
          ),
        ),
      ],
    );
  }
}

class _PendingScreenBackground extends StatelessWidget {
  const _PendingScreenBackground();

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
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF7B61FF).withValues(alpha: 0.28),
              boxShadow: [
                BoxShadow(
                  blurRadius: 100,
                  spreadRadius: 14,
                  color: const Color(0xFF7B61FF).withValues(alpha: 0.30),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 170,
          right: -70,
          child: Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF4A6CFF).withValues(alpha: 0.20),
              boxShadow: [
                BoxShadow(
                  blurRadius: 95,
                  spreadRadius: 12,
                  color: const Color(0xFF4A6CFF).withValues(alpha: 0.22),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: -90,
          left: -30,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF3E37FF).withValues(alpha: 0.18),
              boxShadow: [
                BoxShadow(
                  blurRadius: 90,
                  spreadRadius: 12,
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

class _GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  const _GlassPanel({
    required this.child,
    required this.padding,
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.11),
                Colors.white.withValues(alpha: 0.045),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: 18,
                offset: const Offset(0, 10),
                color: Colors.black.withValues(alpha: 0.20),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GlassMiniCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const _GlassMiniCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: const Color(0xCC0E1120),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
