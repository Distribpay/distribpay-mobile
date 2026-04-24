// lib/features/funds/confirm_unlock_pin_screen.dart
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';

import 'package:distribpay/core/ui/light_screen.dart';
import 'package:distribpay/features/funds/unlock_pending_screen.dart';
import 'package:distribpay/features/funds/vault/vault_service.dart';

class ConfirmUnlockPinScreen extends StatefulWidget {
  final int amount;
  final double penaltyRate;
  final int penaltyAmount;
  final int netAmount;

  const ConfirmUnlockPinScreen({
    super.key,
    required this.amount,
    required this.penaltyRate,
    required this.penaltyAmount,
    required this.netAmount,
  });

  @override
  State<ConfirmUnlockPinScreen> createState() => _ConfirmUnlockPinScreenState();
}

class _ConfirmUnlockPinScreenState extends State<ConfirmUnlockPinScreen>
    with SingleTickerProviderStateMixin {
  static const int _pinLength = 5;

  static const String _kLockUntilBase = 'vault_pin_lock_until';
  static const String _kFailedAttemptsBase = 'vault_pin_failed_attempts';

  static const int _maxAttemptsUi = 3;
  static const int _uiLockSeconds = 30;

  final TextEditingController _pinController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  bool _isSubmitting = false;
  bool _isLocked = false;
  int _lockRemaining = 0;
  Timer? _lockTimer;

  int _failedAttempts = 0;
  String? _error;

  late final AnimationController _shakeController;
  late final Animation<double> _shakeT;

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  late String _kLockUntil;
  late String _kFailedAttempts;

  @override
  void initState() {
    super.initState();

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _shakeT = CurvedAnimation(
      parent: _shakeController,
      curve: Curves.easeOut,
    );

    _pinController.addListener(() {
      if (!mounted) return;
      setState(() {});
      final text = _pinController.text;
      if (!_isLocked && !_isSubmitting && text.length == _pinLength) {
        _confirmUnlock();
      }
    });

    _boot();
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    _pinController.dispose();
    _focusNode.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    await _initScopedKeys();
    await _loadAttempts();
    await _checkPersistentLock();

    if (!mounted) return;
    Future.microtask(() => _focusNode.requestFocus());
  }

  Future<void> _initScopedKeys() async {
    final userId = (await _storage.read(key: 'user_id'))?.trim();
    final contact = (await _storage.read(key: 'contact_normalized'))?.trim();

    final scope = (userId != null && userId.isNotEmpty)
        ? userId
        : (contact != null && contact.isNotEmpty)
            ? contact
            : 'default';

    _kLockUntil = '${_kLockUntilBase}_$scope';
    _kFailedAttempts = '${_kFailedAttemptsBase}_$scope';
  }

  Future<void> _loadAttempts() async {
    final prefs = await SharedPreferences.getInstance();
    _failedAttempts = prefs.getInt(_kFailedAttempts) ?? 0;
  }

  Future<void> _saveAttempts(int value) async {
    final prefs = await SharedPreferences.getInstance();
    _failedAttempts = value;
    await prefs.setInt(_kFailedAttempts, value);
  }

  Future<void> _persistLock(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    final until =
        DateTime.now().add(Duration(seconds: seconds)).millisecondsSinceEpoch;
    await prefs.setInt(_kLockUntil, until);
  }

  Future<void> _clearLock() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kLockUntil);
  }

  Future<void> _checkPersistentLock() async {
    final prefs = await SharedPreferences.getInstance();
    final lockUntilMillis = prefs.getInt(_kLockUntil);
    if (lockUntilMillis == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    if (now < lockUntilMillis) {
      final remaining = ((lockUntilMillis - now) / 1000).ceil();
      _startLockCountdown(remaining);
    } else {
      await _clearLock();
      await _saveAttempts(0);

      if (!mounted) return;
      setState(() {
        _isLocked = false;
        _lockRemaining = 0;
        _error = null;
      });
    }
  }

  void _startLockCountdown(int seconds) {
    if (!mounted) return;

    setState(() {
      _isLocked = true;
      _lockRemaining = seconds;
      _error = null;
    });

    _lockTimer?.cancel();
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_lockRemaining <= 1) {
        timer.cancel();
        await _clearLock();
        await _saveAttempts(0);

        if (!mounted) return;
        setState(() {
          _isLocked = false;
          _lockRemaining = 0;
          _error = null;
        });

        _focusNode.requestFocus();
        return;
      }

      setState(() => _lockRemaining--);
    });
  }

  String _mapVaultUnlockError(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    if (raw.contains('TOKEN_MISSING')) {
      return 'Session expirée. Reconnectez-vous.';
    }
    if (raw.contains('Montant invalide')) {
      return 'Montant invalide.';
    }
    if (raw.contains('Le montant dépasse le solde flexible disponible')) {
      return 'Le montant dépasse le solde flexible disponible.';
    }
    if (raw.contains('Une demande de déblocage est déjà en cours')) {
      return 'Une demande de déblocage est déjà en cours.';
    }
    if (raw.contains('Aucun blocage flexible disponible')) {
      return 'Aucun blocage flexible disponible pour ce montant.';
    }
    if (raw.contains('PIN_REQUIRED')) {
      return 'Code PIN requis.';
    }
    if (raw.contains('INVALID_PIN')) {
      return 'Code PIN invalide.';
    }
    if (raw.contains('PIN_LOCKED') || raw.contains('ACCOUNT_LOCKED')) {
      return 'Trop de tentatives. Réessayez plus tard.';
    }
    if (raw.contains('REQUEST_TIMEOUT')) {
      return 'Le serveur met trop de temps à répondre.';
    }
    if (raw.contains('NO_INTERNET')) {
      return 'Pas de connexion Internet.';
    }

    return 'Impossible d’initier le déblocage pour le moment.';
  }

  Future<void> _onSuccess(String pin) async {
    final navigator = Navigator.of(context, rootNavigator: true);

    try {
      await context.read<VaultService>().requestFlexibleUnlock(
            amount: widget.amount,
            pin: pin,
          );
    } catch (e) {
      if (!mounted) return;

      final message = _mapVaultUnlockError(e);

      final isInvalidPin = message == 'Code PIN invalide.';
      final isLockedPin = message == 'Trop de tentatives. Réessayez plus tard.';

      if (isInvalidPin) {
        await _onFailure(message: message);
        return;
      }

      if (isLockedPin) {
        await _persistLock(_uiLockSeconds);
        _startLockCountdown(_uiLockSeconds);
        return;
      }

      setState(() {
        _error = message;
      });

      _pinController.clear();
      _focusNode.requestFocus();
      return;
    }

    await _saveAttempts(0);
    await _clearLock();
    _lockTimer?.cancel();

    if (!mounted) return;

    navigator.pop(true);

    Future.microtask(() {
      navigator.push(
        MaterialPageRoute(
          builder: (_) => const UnlockPendingScreen(),
        ),
      );
    });
  }

  Future<void> _onFailure({String? message}) async {
    final next = _failedAttempts + 1;
    await _saveAttempts(next);

    if (!mounted) return;

    _pinController.clear();
    _shakeController.forward(from: 0);

    final hasVibrator = await Vibration.hasVibrator() ?? false;
    if (hasVibrator) {
      Vibration.vibrate(duration: 120);
    }

    if (next >= _maxAttemptsUi) {
      await _persistLock(_uiLockSeconds);
      _startLockCountdown(_uiLockSeconds);
      return;
    }

    setState(() {
      _error = message ?? 'Code PIN incorrect ($next/$_maxAttemptsUi)';
    });

    _focusNode.requestFocus();
  }

  Future<void> _confirmUnlock() async {
    if (_isSubmitting || _isLocked) return;

    final pin = _pinController.text.trim();
    if (!RegExp(r'^\d{5}$').hasMatch(pin)) return;

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await _onSuccess(pin);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = _pinController.text.length == _pinLength;

    return LightScreen(
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline,
                size: 44,
                color: Color(0xFF5F9CFF),
              ),
              const SizedBox(height: 10),
              const Text(
                'Entrez votre code PIN',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Déblocage demandé : ${VaultService.fmtFcfa(widget.amount)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black.withValues(alpha: 0.65),
                  fontSize: 13.2,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              AnimatedBuilder(
                animation: _shakeController,
                builder: (context, child) {
                  final t = _shakeT.value;
                  final offset = sin(t * pi * 8) * (1 - t) * 10;
                  return Transform.translate(
                    offset: Offset(offset, 0),
                    child: child,
                  );
                },
                child: TextField(
                  focusNode: _focusNode,
                  controller: _pinController,
                  enabled: !_isLocked && !_isSubmitting,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(_pinLength),
                  ],
                  obscureText: true,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 18,
                    letterSpacing: 10,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: '•••••',
                    hintStyle: TextStyle(
                      color: Colors.black.withValues(alpha: 0.35),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF4F6FA),
                    errorText:
                        _isLocked ? 'Réessayez dans $_lockRemaining s' : _error,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (_) => _confirmUnlock(),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: (!_isLocked && !_isSubmitting && isComplete)
                      ? _confirmUnlock
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF46D37A),
                    disabledBackgroundColor:
                        const Color(0xFF46D37A).withValues(alpha: 0.30),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isLocked ? 'Verrouillé' : 'Confirmer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
