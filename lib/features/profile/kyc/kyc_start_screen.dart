import 'package:flutter/material.dart';

import 'package:distribpay/core/auth/auto_login_service.dart';
import 'kyc_personal_info_screen.dart';

class KycStartScreen extends StatelessWidget {
  const KycStartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0A0F1E);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        title: const Text(
          "Vérifier mon compte",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16.2,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<String>(
        future: AutoLoginService.getKycStatus(),
        builder: (context, snap) {
          final status = (snap.data ?? 'none').trim().toLowerCase();

          final isPending = status == 'pending';
          final isApproved = status == 'approved';
          final isRejected = status == 'rejected';
          final isNone = status == 'none';
          final canStart = isNone || isRejected;

          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
            children: [
              _KycHeroCard(
                title: isApproved
                    ? 'Compte vérifié'
                    : isPending
                        ? 'Vérification en cours'
                        : isRejected
                            ? 'Reprendre la vérification'
                            : 'Vérification d’identité',
                subtitle: isApproved
                    ? 'Ton identité a été validée. Ton compte bénéficie désormais d’un accès renforcé et de capacités étendues.'
                    : isPending
                        ? 'Ton dossier est en cours d’analyse par notre équipe. Tu seras notifié dès qu’une décision sera prise.'
                        : isRejected
                            ? 'Ton précédent dossier n’a pas été validé. Vérifie tes informations puis soumets une nouvelle demande.'
                            : 'Prépare tes informations personnelles, ta pièce d’identité et un selfie net pour lancer la vérification.',
                progress: isApproved
                    ? 1.0
                    : isPending
                        ? 0.72
                        : isRejected
                            ? 0.22
                            : 0.12,
                icon: isApproved
                    ? Icons.verified_user_rounded
                    : isPending
                        ? Icons.pending_actions_rounded
                        : isRejected
                            ? Icons.restart_alt_rounded
                            : Icons.shield_outlined,
              ),
              const SizedBox(height: 8),
              const _KycProgressLegend(),
              const SizedBox(height: 8),
              _KycActionTile(
                title: "Informations personnelles",
                subtitle: "Nom, date de naissance, nationalité et adresse",
                icon: Icons.person_outline_rounded,
                status: (isApproved || isPending)
                    ? KycStepState.done
                    : isRejected
                        ? KycStepState.pending
                        : KycStepState.pending,
              ),
              const SizedBox(height: 7),
              _KycActionTile(
                title: "Pièce d’identité",
                subtitle: "Document officiel + recto / verso",
                icon: Icons.badge_outlined,
                status: (isApproved || isPending)
                    ? KycStepState.done
                    : isRejected
                        ? KycStepState.pending
                        : KycStepState.pending,
              ),
              const SizedBox(height: 7),
              _KycActionTile(
                title: "Selfie de vérification",
                subtitle: "Photo nette du visage pour contrôle",
                icon: Icons.camera_alt_outlined,
                status: isApproved ? KycStepState.done : KycStepState.pending,
              ),
              const SizedBox(height: 8),
              _StatusInfoCard(status: status),
              const SizedBox(height: 8),
              if (!isApproved) const _KycHelpCard(),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 47,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isApproved
                        ? const Color(0xFF182437)
                        : const Color(0xFF5EA2FF),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        const Color(0xFF5EA2FF).withValues(alpha: 0.28),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: canStart
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => KycPersonalInfoScreen(
                                draft: const KycDraft(),
                              ),
                            ),
                          );
                        }
                      : null,
                  child: Text(
                    isApproved
                        ? "Identité déjà validée"
                        : isPending
                            ? "Dossier en cours d’analyse"
                            : isRejected
                                ? "Soumettre un nouveau dossier"
                                : "Commencer la vérification",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.1,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class KycDraft {
  final String fullName;
  final String birthDate;
  final String nationality;
  final String address;
  final String? docType;
  final String docNumber;
  final String? docFrontPath;
  final String? docBackPath;
  final String? selfiePath;

  const KycDraft({
    this.fullName = '',
    this.birthDate = '',
    this.nationality = '',
    this.address = '',
    this.docType,
    this.docNumber = '',
    this.docFrontPath,
    this.docBackPath,
    this.selfiePath,
  });

  KycDraft copyWith({
    String? fullName,
    String? birthDate,
    String? nationality,
    String? address,
    String? docType,
    String? docNumber,
    String? docFrontPath,
    String? docBackPath,
    String? selfiePath,
  }) {
    return KycDraft(
      fullName: fullName ?? this.fullName,
      birthDate: birthDate ?? this.birthDate,
      nationality: nationality ?? this.nationality,
      address: address ?? this.address,
      docType: docType ?? this.docType,
      docNumber: docNumber ?? this.docNumber,
      docFrontPath: docFrontPath ?? this.docFrontPath,
      docBackPath: docBackPath ?? this.docBackPath,
      selfiePath: selfiePath ?? this.selfiePath,
    );
  }
}

enum KycStepState { pending, done }

class _KycHeroCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final double progress;
  final IconData icon;

  const _KycHeroCard({
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F1830),
            Color(0xFF162544),
            Color(0xFF1B335A),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            offset: const Offset(0, 6),
            color: Colors.black.withValues(alpha: 0.22),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 78),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.2,
                      fontWeight: FontWeight.w800,
                      height: 1.12,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 10.8,
                      fontWeight: FontWeight.w500,
                      height: 1.28,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      valueColor: const AlwaysStoppedAnimation(
                        Color(0xFF8FC2FF),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 64,
            width: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 64,
                  width: 64,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 4.5,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    valueColor: const AlwaysStoppedAnimation(
                      Color(0xFF8FC2FF),
                    ),
                  ),
                ),
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: 21,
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

class _KycProgressLegend extends StatelessWidget {
  const _KycProgressLegend();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF1E2A3D),
        ),
      ),
      child: Row(
        children: const [
          Expanded(
            child: _LegendChip(
              label: "Étape 1",
              subtitle: "Infos",
            ),
          ),
          SizedBox(width: 7),
          Expanded(
            child: _LegendChip(
              label: "Étape 2",
              subtitle: "Document",
            ),
          ),
          SizedBox(width: 7),
          Expanded(
            child: _LegendChip(
              label: "Étape 3",
              subtitle: "Selfie",
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  final String label;
  final String subtitle;

  const _LegendChip({
    required this.label,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1625),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 10.8,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontWeight: FontWeight.w600,
              fontSize: 9.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _KycActionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final KycStepState status;

  const _KycActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final done = status == KycStepState.done;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: done ? const Color(0xFF335D97) : const Color(0xFF1E2A3D),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? const Color(0xFF13243F) : const Color(0xFF16202F),
            ),
            child: Icon(
              icon,
              color: done ? const Color(0xFF8FC2FF) : Colors.white70,
              size: 18,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.4,
                    fontWeight: FontWeight.w800,
                    height: 1.16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.58),
                    fontSize: 10.6,
                    fontWeight: FontWeight.w500,
                    height: 1.24,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            done
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: done ? const Color(0xFF5EA2FF) : const Color(0xFF4A556B),
            size: 20,
          ),
        ],
      ),
    );
  }
}

class _StatusInfoCard extends StatelessWidget {
  final String status;

  const _StatusInfoCard({required this.status});

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      'approved' => 'Compte vérifié',
      'pending' => 'Vérification en cours',
      'rejected' => 'Vérification refusée',
      _ => 'Compte non vérifié',
    };

    final desc = switch (status) {
      'approved' =>
        "Ton identité a été validée. Tu peux désormais profiter d’un accès étendu aux fonctionnalités autorisées par la plateforme.",
      'pending' =>
        "Nous analysons actuellement ton dossier. Tu seras informé dès qu’une décision sera prise.",
      'rejected' =>
        "Ton précédent dossier n’a pas été validé. Vérifie soigneusement tes informations avant une nouvelle soumission.",
      _ =>
        "DistribPay demande une vérification KYC pour renforcer la sécurité, limiter la fraude et protéger les opérations financières.",
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1724),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1E2A3D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.66),
              fontSize: 10.9,
              fontWeight: FontWeight.w500,
              height: 1.28,
            ),
          ),
        ],
      ),
    );
  }
}

class _KycHelpCard extends StatelessWidget {
  const _KycHelpCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF1E2A3D),
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Pièces à prévoir",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12.4,
            ),
          ),
          SizedBox(height: 7),
          _HelpLine(text: "Nom et prénoms identiques à la pièce"),
          SizedBox(height: 5),
          _HelpLine(text: "Document d’identité valide"),
          SizedBox(height: 5),
          _HelpLine(text: "Recto / verso lisibles"),
          SizedBox(height: 5),
          _HelpLine(text: "Selfie net, sans filtre ni contre-jour"),
        ],
      ),
    );
  }
}

class _HelpLine extends StatelessWidget {
  final String text;

  const _HelpLine({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_outline_rounded,
          color: Color(0xFF7AB8FF),
          size: 14,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 10.8,
              fontWeight: FontWeight.w600,
              height: 1.22,
            ),
          ),
        ),
      ],
    );
  }
}
