import 'dart:io';

import 'package:flutter/material.dart';

import 'package:distribpay/core/api/api_exception.dart';
import 'package:distribpay/core/auth/auto_login_service.dart';

import 'kyc_api_service.dart';
import 'kyc_start_screen.dart';

class KycReviewSubmitScreen extends StatefulWidget {
  final KycDraft draft;

  const KycReviewSubmitScreen({
    super.key,
    required this.draft,
  });

  @override
  State<KycReviewSubmitScreen> createState() => _KycReviewSubmitScreenState();
}

class _KycReviewSubmitScreenState extends State<KycReviewSubmitScreen> {
  bool _submitting = false;

  String get _docType => widget.draft.docType ?? '';
  String? get _frontPath => widget.draft.docFrontPath;
  String? get _backPath => widget.draft.docBackPath;
  String? get _selfiePath => widget.draft.selfiePath;

  bool _hasRealFile(String? path) {
    if (path == null || path.trim().isEmpty) return false;
    return File(path).existsSync();
  }

  bool get _valid {
    final infoOk = widget.draft.fullName.trim().isNotEmpty &&
        widget.draft.birthDate.trim().isNotEmpty &&
        widget.draft.nationality.trim().isNotEmpty &&
        widget.draft.address.trim().isNotEmpty;

    final docOk = _docType.trim().isNotEmpty;
    final frontOk = _hasRealFile(_frontPath);
    final backOk = _hasRealFile(_backPath);
    final selfieOk = _hasRealFile(_selfiePath);

    return infoOk && docOk && frontOk && backOk && selfieOk;
  }

  Future<void> _submit() async {
    if (!_valid) {
      _toast("Dossier incomplet. Retourne en arrière pour compléter.");
      return;
    }

    setState(() => _submitting = true);

    try {
      final result = await KycApiService.submitKyc(
        fullName: widget.draft.fullName,
        birthDate: widget.draft.birthDate,
        nationality: widget.draft.nationality,
        address: widget.draft.address,
        docType: _docType,
        docNumber: widget.draft.docNumber,
        docFrontPath: _frontPath!,
        docBackPath: _backPath!,
        selfiePath: _selfiePath!,
      );

      final returnedStatus =
          (result['status']?.toString().trim().toLowerCase() ?? 'pending');

      await AutoLoginService.setKycStatus(returnedStatus);
      await AutoLoginService.setKycRestricted(true);
      await AutoLoginService.setKycVerified(returnedStatus == 'approved');

      if (!mounted) return;

      setState(() => _submitting = false);

      await _showSuccessDialog();

      if (!mounted) return;
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;

      setState(() => _submitting = false);
      _toast(_cleanError(e));
    }
  }

  Future<void> _showSuccessDialog() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 22),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF101A31),
                  Color(0xFF162847),
                  Color(0xFF1F3F75),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
              boxShadow: [
                BoxShadow(
                  blurRadius: 26,
                  offset: const Offset(0, 14),
                  color: Colors.black.withValues(alpha: 0.34),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 68,
                  width: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF7AB8FF).withValues(alpha: 0.16),
                    border: Border.all(
                      color: const Color(0xFF7AB8FF).withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    color: Color(0xFF9CCBFF),
                    size: 34,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Dossier envoyé',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Nous avons bien reçu tes informations KYC.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.84),
                    fontSize: 13.2,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFFFFB020).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color:
                                const Color(0xFFFFB020).withValues(alpha: 0.30),
                          ),
                        ),
                        child: const Text(
                          'EN COURS',
                          style: TextStyle(
                            color: Color(0xFFFFC45A),
                            fontSize: 11.2,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Ton dossier est maintenant en analyse.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.80),
                            fontSize: 12.2,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tu recevras une notification dès que la validation sera terminée.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF162847),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Compris',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _cleanError(Object error) {
    if (error is ApiException) {
      final code = (error.code ?? '').trim().toUpperCase();
      final msg = error.message.trim();

      switch (code) {
        case 'UNSUPPORTED_FILE_TYPE':
          return 'Type de fichier non supporté (jpeg/png/webp uniquement)';
        case 'FILE_TOO_LARGE':
          return 'Fichier trop volumineux';
        case 'KYC_ALREADY_PENDING':
          return 'Ton KYC est déjà en cours de traitement.';
        case 'KYC_ALREADY_APPROVED':
          return 'Ton compte est déjà vérifié.';
        case 'MISSING_FIELD':
          return msg.isNotEmpty ? msg : 'Un champ requis manque.';
        case 'UPLOAD_FAILED':
          return 'Échec de l’envoi des fichiers KYC.';
      }

      if (msg.isNotEmpty &&
          msg != 'HTTP_ERROR_${error.statusCode}' &&
          msg != 'Erreur serveur') {
        return msg;
      }
    }

    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    switch (raw) {
      case 'NO_INTERNET':
        return 'Pas de connexion internet.';
      case 'REQUEST_TIMEOUT':
        return 'La requête a expiré.';
      case 'SESSION_EXPIRED':
        return 'Votre session a expiré. Reconnectez-vous.';
      case 'Document recto introuvable.':
      case 'Document verso introuvable.':
      case 'Selfie introuvable.':
      case 'Type de fichier non supporté (jpeg/png/webp uniquement)':
        return raw;
      default:
        return raw.isEmpty ? 'Échec de la soumission KYC.' : raw;
    }
  }

  void _toast(String msg) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0A0F1E);
    const card = Color(0xFF111827);
    const card2 = Color(0xFF0F1724);
    const border = Color(0xFF1E2A3D);
    const accent = Color(0xFF5EA2FF);

    final infoDone = widget.draft.fullName.trim().isNotEmpty &&
        widget.draft.birthDate.trim().isNotEmpty &&
        widget.draft.nationality.trim().isNotEmpty &&
        widget.draft.address.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        titleSpacing: 0,
        title: const Text(
          "KYC • Récapitulatif",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16.6,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
        children: [
          const _ReviewHero(),
          const SizedBox(height: 10),
          _StatusCard(
            rows: [
              _StatusRow(
                label: "Infos personnelles",
                value: infoDone ? "Complété" : "Manquant",
                done: infoDone,
              ),
              _StatusRow(
                label: "Document",
                value: _docLabel(_docType),
                done: _docType.trim().isNotEmpty,
              ),
              _StatusRow(
                label: "Recto",
                value: _hasRealFile(_frontPath) ? "Ajouté" : "Manquant",
                done: _hasRealFile(_frontPath),
              ),
              _StatusRow(
                label: "Verso",
                value: _hasRealFile(_backPath) ? "Ajouté" : "Manquant",
                done: _hasRealFile(_backPath),
              ),
              _StatusRow(
                label: "Selfie",
                value: _hasRealFile(_selfiePath) ? "Ajouté" : "Manquant",
                done: _hasRealFile(_selfiePath),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Résumé rapide",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.2,
                  ),
                ),
                const SizedBox(height: 8),
                _MiniResumeLine(
                  label: "Nom",
                  value: widget.draft.fullName.trim().isEmpty
                      ? "Non renseigné"
                      : widget.draft.fullName.trim(),
                ),
                const SizedBox(height: 6),
                _MiniResumeLine(
                  label: "Naissance",
                  value: widget.draft.birthDate.trim().isEmpty
                      ? "Non renseigné"
                      : widget.draft.birthDate.trim(),
                ),
                const SizedBox(height: 6),
                _MiniResumeLine(
                  label: "Nationalité",
                  value: widget.draft.nationality.trim().isEmpty
                      ? "Non renseigné"
                      : widget.draft.nationality.trim(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const _InfoBox(
            title: "Avant envoi",
            text:
                "Vérifie que les informations sont exactes. Une fois soumis, le dossier passera en analyse avant validation définitive.",
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: card2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Container(
                  height: 38,
                  width: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.14),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.28),
                    ),
                  ),
                  child: const Icon(
                    Icons.pending_actions_rounded,
                    color: Color(0xFF5EA2FF),
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _valid
                        ? "Ton dossier est prêt à être soumis."
                        : "Certaines informations sont encore manquantes.",
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 11.9,
                      fontWeight: FontWeight.w700,
                      height: 1.28,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                disabledBackgroundColor: accent.withValues(alpha: 0.30),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      "Soumettre",
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.8,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  static String _docLabel(String t) {
    final v = t.trim();
    if (v.isEmpty) return "Non choisi";

    switch (v) {
      case 'Carte d’identité biométrique':
        return 'Carte biométrique';
      default:
        return v;
    }
  }
}

class _ReviewHero extends StatelessWidget {
  const _ReviewHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF101A31),
            Color(0xFF162847),
            Color(0xFF1E3A67),
          ],
        ),
        border: Border.all(
          color: Colors.white24,
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Récapitulatif du dossier",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Vérifie tes informations avant l’envoi final",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 72,
            width: 72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 72,
                  width: 72,
                  child: CircularProgressIndicator(
                    value: 1,
                    strokeWidth: 5,
                    backgroundColor: Color(0x26FFFFFF),
                    valueColor: AlwaysStoppedAnimation(Color(0xFF7AB8FF)),
                  ),
                ),
                Container(
                  height: 50,
                  width: 50,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x221D9BFF),
                  ),
                  child: Icon(
                    Icons.description_outlined,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusRow {
  final String label;
  final String value;
  final bool done;

  _StatusRow({
    required this.label,
    required this.value,
    required this.done,
  });
}

class _StatusCard extends StatelessWidget {
  final List<_StatusRow> rows;

  const _StatusCard({
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF1E2A3D)),
      ),
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            _StatusTile(row: rows[i]),
            if (i != rows.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                color: Colors.white.withValues(alpha: 0.05),
              ),
          ],
        ],
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  final _StatusRow row;

  const _StatusTile({required this.row});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Icon(
        row.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
        color: row.done ? const Color(0xFF5EA2FF) : const Color(0xFF4A556B),
        size: 20,
      ),
      title: Text(
        row.label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 12.8,
        ),
      ),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 120),
        child: Text(
          row.value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.right,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.68),
            fontWeight: FontWeight.w700,
            fontSize: 12.1,
          ),
        ),
      ),
    );
  }
}

class _MiniResumeLine extends StatelessWidget {
  final String label;
  final String value;

  const _MiniResumeLine({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 86,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.56),
              fontSize: 11.4,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String title;
  final String text;

  const _InfoBox({
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1724),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E2A3D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 12.8,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontWeight: FontWeight.w600,
              fontSize: 11.6,
              height: 1.28,
            ),
          ),
        ],
      ),
    );
  }
}
