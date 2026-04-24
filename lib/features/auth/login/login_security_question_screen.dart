// lib/features/auth/login/login_security_question_screen.dart

import 'package:flutter/material.dart';

import 'package:distribpay/core/auth/auto_login_service.dart';
import 'package:distribpay/core/device/device_service.dart';

import 'login_pin_screen.dart';
import 'services/login_api_service.dart';

class LoginSecurityQuestionScreen extends StatefulWidget {
  final String contact;
  final String fullName;
  final String securityQuestion;

  const LoginSecurityQuestionScreen({
    super.key,
    required this.contact,
    required this.fullName,
    required this.securityQuestion,
  });

  @override
  State<LoginSecurityQuestionScreen> createState() =>
      _LoginSecurityQuestionScreenState();
}

class _LoginSecurityQuestionScreenState
    extends State<LoginSecurityQuestionScreen> {
  final TextEditingController _answerController = TextEditingController();
  final FocusNode _answerFocusNode = FocusNode();

  static const int _maxAttempts = 3;
  int _attemptsUsed = 0;

  bool _isVerifying = false;
  bool _isBlocked = false;

  String? _verifiedFullName;

  bool get _hasQuestion => widget.securityQuestion.trim().isNotEmpty;
  int get _attemptsLeft =>
      (_maxAttempts - _attemptsUsed).clamp(0, _maxAttempts);
  bool get _canSubmit => _hasQuestion && !_isBlocked && !_isVerifying;

  @override
  void dispose() {
    _answerController.dispose();
    _answerFocusNode.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool error = true}) {
    if (!mounted) return;

    final scheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: error ? scheme.error : scheme.primary,
        content: Text(
          message,
          style: TextStyle(
            color: error ? scheme.onError : scheme.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  String _normalizeAnswer(String answer) {
    return answer.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  String _extractErrorCode(Object e) {
    final s = e.toString();

    final m1 = RegExp(r'Exception\(([^)]+)\)').firstMatch(s);
    if (m1 != null) return (m1.group(1) ?? s).trim();

    final m2 = RegExp(r'Exception:\s*(.+)$').firstMatch(s);
    if (m2 != null) return (m2.group(1) ?? s).trim();

    return s.trim();
  }

  bool _isInvalidAnswerError(String code) {
    final c = code.toUpperCase();

    return c.contains('SECURITY_ANSWER_INVALID') ||
        c.contains('INVALID_SECURITY_ANSWER') ||
        c.contains('WRONG_SECURITY_ANSWER') ||
        c.contains('SECURITY_ANSWER_INCORRECT');
  }

  String _mapError(String code) {
    final c = code.toUpperCase();

    if (c.contains('VERIFY_SECURITY_BAD_REQUEST')) {
      return 'Données invalides.';
    }

    if (c.contains('VERIFY_SECURITY_UNAUTHENTICATED') ||
        c.contains('UNAUTHENTICATED')) {
      return 'Session invalide. Reprenez la connexion.';
    }

    if (c.contains('VERIFY_SECURITY_NOT_FOUND') ||
        c.contains('ACCOUNT_NOT_FOUND') ||
        c.contains('USER_NOT_FOUND')) {
      return 'Compte introuvable.';
    }

    if (c.contains('VERIFY_SECURITY_RATE_LIMITED')) {
      return 'Trop de tentatives, réessayez plus tard.';
    }

    if (c.contains('SECURITY_SETUP_REQUIRED') ||
        c.contains('SECURITY_QUESTION_MISSING')) {
      return 'Question de sécurité non configurée. Contactez le support ou configurez-la depuis un appareil déjà reconnu.';
    }

    if (_isInvalidAnswerError(c)) {
      return 'Réponse incorrecte.';
    }

    if (c.contains('ACCOUNT_LOCKED')) {
      return 'Compte temporairement bloqué.';
    }

    if (c.contains('NO_INTERNET')) {
      return 'Pas de connexion internet.';
    }

    if (c.contains('REQUEST_TIMEOUT')) {
      return 'Temps de réponse dépassé.';
    }

    return 'Vérification impossible.';
  }

  void _handleInvalidAnswer() {
    _attemptsUsed++;

    if (_attemptsUsed >= _maxAttempts) {
      setState(() {
        _isBlocked = true;
        _isVerifying = false;
      });

      _showMessage('Trop de tentatives incorrectes. Réessayez plus tard.');
      return;
    }

    _answerController.clear();

    setState(() {
      _isVerifying = false;
    });

    _showMessage(
      'Réponse incorrecte — ${_maxAttempts - _attemptsUsed} essai(s) restant(s)',
    );
  }

  Future<void> _verifyAnswer() async {
    if (!_canSubmit) return;

    if (!_hasQuestion) {
      _showMessage('Aucune question de sécurité disponible pour ce compte.');
      return;
    }

    final answer = _normalizeAnswer(_answerController.text);

    if (answer.isEmpty) {
      _showMessage('Veuillez saisir une réponse.');
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _isVerifying = true);

    try {
      final device = await DeviceService.getDevicePayload();

      final data = await LoginApiService.verifySecurityAnswer(
        contact: widget.contact,
        answer: answer,
        device: device,
      );

      if (!mounted) return;

      String fullName = widget.fullName;
      final user = data['user'];
      if (user is Map) {
        final fn = (user['first_name'] ?? '').toString().trim();
        final ln = (user['last_name'] ?? '').toString().trim();
        final merged = ('$fn $ln').trim();

        if (merged.isNotEmpty) {
          fullName = merged;
        } else {
          final alt = (user['full_name'] ?? user['display_name'] ?? '')
              .toString()
              .trim();
          if (alt.isNotEmpty) fullName = alt;
        }
      }

      await AutoLoginService.saveContact(widget.contact);
      await AutoLoginService.saveFullName(fullName);
      await AutoLoginService.setDeviceRecognized(false);

      setState(() {
        _verifiedFullName = fullName;
        _isVerifying = false;
      });

      await Future.delayed(const Duration(milliseconds: 180));
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => LoginPinScreen(
            contact: widget.contact,
            fullName: _verifiedFullName ?? widget.fullName,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      final code = _extractErrorCode(e);

      if (_isInvalidAnswerError(code)) {
        _handleInvalidAnswer();
        return;
      }

      setState(() => _isVerifying = false);
      _showMessage(_mapError(code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isCompact = size.width < 390;

    final bool isVerified = _verifiedFullName != null;
    final displayName = (_verifiedFullName ?? widget.fullName).trim();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FD),
      body: Stack(
        children: [
          const _PremiumAuthBackground(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 16 : 20,
                  8,
                  isCompact ? 16 : 20,
                  18,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ScreenTopBar(
                        onBack: () => Navigator.of(context).maybePop(),
                      ),
                      SizedBox(height: isCompact ? 12 : 16),
                      _ProgressHeader(isCompact: isCompact),
                      SizedBox(height: isCompact ? 16 : 20),
                      _MainCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: _HeroIcon(isCompact: isCompact),
                            ),
                            SizedBox(height: isCompact ? 14 : 16),
                            Text(
                              isVerified
                                  ? 'Identité confirmée'
                                  : 'Vérification requise',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF121826),
                                letterSpacing: -0.25,
                                fontSize: isCompact ? 20 : 22,
                              ),
                            ),
                            if (displayName.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                displayName,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: const Color(0xFF344054),
                                  fontWeight: FontWeight.w700,
                                  fontSize: isCompact ? 13.8 : 14.6,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              _hasQuestion
                                  ? 'Répondez à votre question de sécurité pour continuer.'
                                  : 'Aucune question de sécurité n’est disponible pour ce compte.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: const Color(0xFF667085),
                                fontWeight: FontWeight.w500,
                                height: 1.45,
                                fontSize: isCompact ? 12.5 : 13.2,
                              ),
                            ),
                            SizedBox(height: isCompact ? 18 : 20),
                            if (!isVerified) ...[
                              _QuestionCard(
                                question: _hasQuestion
                                    ? widget.securityQuestion.trim()
                                    : 'Question de sécurité indisponible',
                              ),
                              SizedBox(height: isCompact ? 14 : 16),
                              _AnswerField(
                                controller: _answerController,
                                focusNode: _answerFocusNode,
                                enabled: _canSubmit,
                                onSubmitted: (_) => _verifyAnswer(),
                              ),
                              const SizedBox(height: 12),
                              if (_hasQuestion && !_isBlocked)
                                _AttemptsPill(
                                  text: '$_attemptsLeft essai(s) restant(s)',
                                  icon: Icons.timer_outlined,
                                ),
                              if (_isBlocked)
                                const _InlineErrorPill(
                                  text:
                                      'Accès temporairement bloqué pour votre sécurité.',
                                ),
                              SizedBox(height: isCompact ? 18 : 20),
                              _PrimaryCtaButton(
                                enabled: _canSubmit,
                                loading: _isVerifying,
                                label: 'Continuer',
                                onPressed: _verifyAnswer,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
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

class _ScreenTopBar extends StatelessWidget {
  final VoidCallback onBack;

  const _ScreenTopBar({
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _TopBackButton(onTap: onBack),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.95),
            ),
          ),
          child: const Text(
            'Étape 2/3',
            style: TextStyle(
              color: Color(0xFF344054),
              fontWeight: FontWeight.w700,
              fontSize: 12.2,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  final bool isCompact;

  const _ProgressHeader({
    required this.isCompact,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'Sécurité',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF101828),
            fontWeight: FontWeight.w800,
            fontSize: 28,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Activation • Vérification de connexion',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF667085),
            fontWeight: FontWeight.w600,
            fontSize: isCompact ? 12.4 : 12.8,
          ),
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: const Color(0xFFDCE5F7),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF8FB0FF),
                          Color(0xFF5D7CFA),
                        ],
                      ),
                    ),
                  ),
                ),
                const Expanded(
                  flex: 1,
                  child: SizedBox.expand(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MainCard extends StatelessWidget {
  final Widget child;

  const _MainCard({
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.98),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 28,
            offset: const Offset(0, 16),
            color: const Color(0xFF5C7CFA).withValues(alpha: 0.08),
          ),
          const BoxShadow(
            blurRadius: 18,
            offset: Offset(0, 8),
            color: Color(0x12000000),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _HeroIcon extends StatelessWidget {
  final bool isCompact;

  const _HeroIcon({
    required this.isCompact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: isCompact ? 66 : 74,
      height: isCompact ? 66 : 74,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE2EBFF),
            Color(0xFFC9D8FF),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.95),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 18,
            offset: const Offset(0, 10),
            color: const Color(0xFF8FA8FF).withValues(alpha: 0.22),
          ),
        ],
      ),
      child: Icon(
        Icons.shield_outlined,
        size: isCompact ? 30 : 34,
        color: const Color(0xFF5E7DFF),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final String question;

  const _QuestionCard({
    required this.question,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF9FBFF),
            Color(0xFFF2F6FF),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFDCE6F6),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF0FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.help_outline_rounded,
              color: Color(0xFF6482FF),
              size: 21,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Question de sécurité',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF667085),
              fontWeight: FontWeight.w700,
              fontSize: 12.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            question,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontWeight: FontWeight.w800,
              fontSize: 15.3,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnswerField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;

  const _AnswerField({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      textInputAction: TextInputAction.done,
      style: const TextStyle(
        color: Color(0xFF111827),
        fontSize: 14.2,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        labelText: 'Votre réponse',
        labelStyle: const TextStyle(
          color: Color(0xFF667085),
          fontWeight: FontWeight.w600,
          fontSize: 12.8,
        ),
        hintText: 'Entrez votre réponse',
        hintStyle: const TextStyle(
          color: Color(0xFF98A2B3),
          fontWeight: FontWeight.w500,
          fontSize: 13.1,
        ),
        prefixIcon: Container(
          margin: const EdgeInsets.only(left: 10, right: 8),
          child: const Icon(
            Icons.edit_note_rounded,
            color: Color(0xFF6482FF),
            size: 21,
          ),
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 0,
          minHeight: 0,
        ),
        filled: true,
        fillColor: const Color(0xFFF8FAFF),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Color(0xFFE1E8F5),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Color(0xFFE1E8F5),
            width: 1.1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Color(0xFF6482FF),
            width: 1.5,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Color(0xFFEAECEF),
            width: 1.0,
          ),
        ),
      ),
      onSubmitted: onSubmitted,
    );
  }
}

class _AttemptsPill extends StatelessWidget {
  final String text;
  final IconData icon;

  const _AttemptsPill({
    required this.text,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F6FC),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFFE2E8F3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: const Color(0xFF667085),
            ),
            const SizedBox(width: 7),
            Text(
              text,
              style: const TextStyle(
                color: Color(0xFF667085),
                fontWeight: FontWeight.w700,
                fontSize: 12.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineErrorPill extends StatelessWidget {
  final String text;

  const _InlineErrorPill({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD4D4)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFD92D20),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFFD92D20),
                fontWeight: FontWeight.w700,
                fontSize: 12.4,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryCtaButton extends StatelessWidget {
  final bool enabled;
  final bool loading;
  final String label;
  final VoidCallback onPressed;

  const _PrimaryCtaButton({
    required this.enabled,
    required this.loading,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: enabled
                ? const [
                    Color(0xFF7DA0FF),
                    Color(0xFF5F7CFA),
                  ]
                : [
                    const Color(0xFF7DA0FF).withValues(alpha: 0.38),
                    const Color(0xFF5F7CFA).withValues(alpha: 0.38),
                  ],
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                    color: const Color(0xFF5F7CFA).withValues(alpha: 0.22),
                  ),
                ]
              : null,
        ),
        child: ElevatedButton(
          onPressed: enabled ? onPressed : null,
          style: ElevatedButton.styleFrom(
            elevation: 0,
            shadowColor: Colors.transparent,
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _TopBackButton extends StatelessWidget {
  final VoidCallback onTap;

  const _TopBackButton({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.82),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: const SizedBox(
          width: 42,
          height: 42,
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF111827),
            size: 18,
          ),
        ),
      ),
    );
  }
}

class _PremiumAuthBackground extends StatelessWidget {
  const _PremiumAuthBackground();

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
                Color(0xFFF8FAFF),
                Color(0xFFF4F7FD),
              ],
            ),
          ),
        ),
        Positioned(
          top: -140,
          left: -90,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF93A7FF).withValues(alpha: 0.18),
              boxShadow: [
                BoxShadow(
                  blurRadius: 120,
                  spreadRadius: 14,
                  color: const Color(0xFF93A7FF).withValues(alpha: 0.22),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 160,
          right: -100,
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFC7BAFF).withValues(alpha: 0.15),
              boxShadow: [
                BoxShadow(
                  blurRadius: 105,
                  spreadRadius: 10,
                  color: const Color(0xFFC7BAFF).withValues(alpha: 0.18),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          bottom: -90,
          left: -55,
          child: Container(
            width: 230,
            height: 230,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFB9D5FF).withValues(alpha: 0.14),
              boxShadow: [
                BoxShadow(
                  blurRadius: 95,
                  spreadRadius: 8,
                  color: const Color(0xFFB9D5FF).withValues(alpha: 0.16),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
