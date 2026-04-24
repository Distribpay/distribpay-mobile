import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/core/api/api_exception.dart';
import 'package:distribpay/features/profile/kyc/kyc_start_screen.dart';

import '../providers/group_join_provider.dart';

class GroupJoinPage extends ConsumerStatefulWidget {
  const GroupJoinPage({super.key});

  @override
  ConsumerState<GroupJoinPage> createState() => _GroupJoinPageState();
}

class _GroupJoinPageState extends ConsumerState<GroupJoinPage> {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _tokenCtrl = TextEditingController();

  @override
  void dispose() {
    _tokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _openKycFlow() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const KycStartScreen(),
      ),
    );
  }

  Future<void> _showKycRequiredSheet() {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      isScrollControlled: true,
      builder: (sheetContext) {
        final media = MediaQuery.of(sheetContext);
        final bottomInset = media.viewInsets.bottom;
        final bottomPadding = media.padding.bottom;

        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              12,
              12,
              bottomPadding > 0 ? bottomPadding : 12,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: media.size.height * 0.72,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF17181C),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      blurRadius: 18,
                      offset: Offset(0, 10),
                      color: Color(0x66000000),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(bottom: bottomInset),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              const Color(0xFFFFB020).withValues(alpha: 0.14),
                        ),
                        child: const Icon(
                          Icons.verified_user_rounded,
                          color: Color(0xFFFFB020),
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'KYC requis',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Veuillez effectuer votre vérification KYC afin de pouvoir rejoindre un groupe.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.74),
                          fontSize: 12.8,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () async {
                            Navigator.pop(sheetContext);
                            await _openKycFlow();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF1A1A1A),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Vérifier mon identité',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Plus tard',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _previewInvite() async {
    FocusScope.of(context).unfocus();

    final notifier = ref.read(groupJoinProvider.notifier);

    if (!_formKey.currentState!.validate()) return;
    await notifier.previewInvite(_tokenCtrl.text);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final notifier = ref.read(groupJoinProvider.notifier);
    final state = ref.read(groupJoinProvider);

    if (!_formKey.currentState!.validate()) return;

    if (state.invitePreview == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez d’abord vérifier l’invitation.'),
        ),
      );
      return;
    }

    print('=== JOIN DEBUG STATE ===');
    print(state.invitePreview);
    print('previewJoinable = ${state.previewJoinable}');
    print('acceptanceRequired = ${state.acceptanceRequired}');
    print('allPoliciesAccepted = ${state.allPoliciesAccepted}');

    if (!state.previewJoinable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cette invitation n’est pas joignable actuellement.'),
        ),
      );
      return;
    }

    try {
      final joinedGroup = await notifier.submit(_tokenCtrl.text);

      if (!mounted) return;

      final groupNameFromApi = joinedGroup['name']?.toString().trim() ?? '';
      final groupName =
          groupNameFromApi.isNotEmpty ? groupNameFromApi : 'groupe';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Vous avez rejoint "$groupName" avec succès'),
        ),
      );

      Navigator.pop<Map<String, dynamic>>(context, joinedGroup);
    } catch (e) {
      if (!mounted) return;

      if (e is ApiException &&
          ref.read(groupJoinProvider.notifier).isKycError(e)) {
        await _showKycRequiredSheet();
        return;
      }

      final message = ref.read(groupJoinProvider.notifier).cleanError(e);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $message'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(groupJoinProvider);
    final notifier = ref.read(groupJoinProvider.notifier);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'Rejoindre un groupe',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgTop, _bgBottom],
          ),
        ),
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
              children: [
                const _JoinHeroCard(),
                const SizedBox(height: 12),
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        title: 'Invitation',
                        subtitle:
                            'Collez ici un lien d’invitation ou un token reçu.',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _tokenCtrl,
                        minLines: 2,
                        maxLines: 3,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => notifier.resetPreviewAndPolicies(),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Lien ou token d’invitation',
                          labelStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                          hintText:
                              'Ex: distribpay://group/join?token=ABC123 ou ABC123',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.42),
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.04),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFF4A58FF),
                            ),
                          ),
                        ),
                        validator: notifier.tokenValidator,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton(
                          onPressed:
                              state.previewLoading ? null : _previewInvite,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: state.previewLoading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Vérifier l’invitation',
                                  style: TextStyle(
                                    fontSize: 13.2,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (state.previewError != null) ...[
                  const SizedBox(height: 12),
                  _ErrorInfoCard(message: state.previewError!),
                ],
                if (state.invitePreview != null) ...[
                  const SizedBox(height: 12),
                  _InvitePreviewCard(invite: state.invitePreview!),
                ],
                if (state.acceptanceRequired) ...[
                  const SizedBox(height: 12),
                  _SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionHeader(
                          title: 'Acceptation requise',
                          subtitle:
                              'Ce groupe exige une acceptation explicite avant adhésion.',
                        ),
                        const SizedBox(height: 10),
                        _PolicyCheckboxTile(
                          value: state.acceptRules,
                          title: 'J’accepte les règles du groupe',
                          onChanged: (v) => notifier.setAcceptRules(v ?? false),
                        ),
                        _PolicyCheckboxTile(
                          value: state.acceptUsagePolicy,
                          title:
                              'J’accepte les conditions d’utilisation du groupe',
                          onChanged: (v) =>
                              notifier.setAcceptUsagePolicy(v ?? false),
                        ),
                        _PolicyCheckboxTile(
                          value: state.acceptCodeOfConduct,
                          title: 'J’accepte le code de conduite',
                          onChanged: (v) =>
                              notifier.setAcceptCodeOfConduct(v ?? false),
                        ),
                        _PolicyCheckboxTile(
                          value: state.acceptSanctions,
                          title: 'J’accepte les règles de sanctions',
                          onChanged: (v) =>
                              notifier.setAcceptSanctions(v ?? false),
                        ),
                        _PolicyCheckboxTile(
                          value: state.acceptExitProcedure,
                          title: 'J’accepte la procédure de sortie',
                          onChanged: (v) =>
                              notifier.setAcceptExitProcedure(v ?? false),
                        ),
                        _PolicyCheckboxTile(
                          value: state.acceptExclusionProcedure,
                          title: 'J’accepte la procédure d’exclusion',
                          onChanged: (v) =>
                              notifier.setAcceptExclusionProcedure(v ?? false),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const _JoinHintsCard(),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: state.submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4A58FF),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: state.submitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Rejoindre le groupe',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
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

class _JoinHeroCard extends StatelessWidget {
  const _JoinHeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF101433),
            Color(0xFF1C2461),
            Color(0xFF4A58FF),
          ],
        ),
        boxShadow: const [
          BoxShadow(
            blurRadius: 18,
            offset: Offset(0, 8),
            color: Color(0x33000000),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.12),
            ),
            child: const Icon(
              Icons.link_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Rejoindre un groupe DistribPay',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Entrez un lien ou un token d’invitation pour accéder rapidement à votre groupe.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              fontSize: 12.2,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;

  const _SectionCard({
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF17181C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.64),
            fontSize: 12,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _InvitePreviewCard extends StatelessWidget {
  final Map<String, dynamic> invite;

  const _InvitePreviewCard({
    required this.invite,
  });

  String _safeText(dynamic value, {String fallback = '-'}) {
    final v = value?.toString().trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _prettyType(String value) {
    switch (value.toUpperCase()) {
      case 'TONTINE':
        return 'Tontine';
      case 'COLLECTIVE':
        return 'Collectif';
      default:
        return value;
    }
  }

  String _prettyStatus(String value) {
    switch (value.toUpperCase()) {
      case 'ACTIVE':
        return 'Actif';
      case 'FILLING':
        return 'Remplissage';
      case 'DRAFT':
        return 'Brouillon';
      case 'SUSPENDED':
        return 'Suspendu';
      case 'CLOSED':
        return 'Fermé';
      case 'ARCHIVED':
        return 'Archivé';
      default:
        return value;
    }
  }

  String _prettyJoinMode(String value) {
    switch (value.toUpperCase()) {
      case 'LINK_ONLY':
        return 'Par lien';
      case 'INVITE_ONLY':
        return 'Sur invitation';
      case 'CLOSED':
        return 'Fermé';
      default:
        return value.isEmpty ? 'Non défini' : value;
    }
  }

  String _prettyYesNo(bool value) {
    return value ? 'Oui' : 'Non';
  }

  @override
  Widget build(BuildContext context) {
    final groupName = _safeText(invite['name'], fallback: 'Groupe');
    final description = _safeText(invite['description'], fallback: '');
    final type = _prettyType(_safeText(invite['type'], fallback: '-'));
    final status = _prettyStatus(_safeText(invite['status'], fallback: '-'));
    final membersCount = invite['membersCount']?.toString() ?? '0';
    final maxMembers = invite['maxMembers']?.toString() ?? '0';
    final expiresAt = _safeText(
      invite['invite']?['inviteExpiresAt'] ?? invite['expiresAt'],
      fallback: 'Non défini',
    );
    final joinMode = _prettyJoinMode(
      _safeText(invite['invite']?['joinMode'] ?? invite['joinMode']),
    );
    final acceptanceRequired =
        invite['rules']?['acceptanceRequiredToJoin'] == true ||
            invite['acceptanceRequiredToJoin'] == true;
    final joinable = invite['isJoinable'] == true || invite['joinable'] == true;
    final alreadyMember = invite['alreadyMember'] == true;
    final isFull = invite['isFull'] == true;
    final expired =
        invite['invite']?['expired'] == true || invite['isExpired'] == true;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF17181C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Aperçu de l’invitation',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            groupName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.68),
                fontSize: 11.5,
                height: 1.3,
              ),
            ),
          ],
          const SizedBox(height: 12),
          _PreviewLine(label: 'Type', value: type),
          const SizedBox(height: 8),
          _PreviewLine(label: 'Statut', value: status),
          const SizedBox(height: 8),
          _PreviewLine(label: 'Membres', value: '$membersCount / $maxMembers'),
          const SizedBox(height: 8),
          _PreviewLine(label: 'Mode', value: joinMode),
          const SizedBox(height: 8),
          _PreviewLine(
            label: 'Acceptation requise',
            value: _prettyYesNo(acceptanceRequired),
          ),
          const SizedBox(height: 8),
          _PreviewLine(label: 'Joignable', value: _prettyYesNo(joinable)),
          const SizedBox(height: 8),
          _PreviewLine(
            label: 'Déjà membre',
            value: _prettyYesNo(alreadyMember),
          ),
          const SizedBox(height: 8),
          _PreviewLine(label: 'Groupe complet', value: _prettyYesNo(isFull)),
          const SizedBox(height: 8),
          _PreviewLine(
            label: 'Invitation expirée',
            value: _prettyYesNo(expired),
          ),
          const SizedBox(height: 8),
          _PreviewLine(label: 'Expire le', value: expiresAt),
        ],
      ),
    );
  }
}

class _PreviewLine extends StatelessWidget {
  final String label;
  final String value;

  const _PreviewLine({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 118,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.56),
              fontSize: 11.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.8,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _PolicyCheckboxTile extends StatelessWidget {
  final bool value;
  final String title;
  final ValueChanged<bool?> onChanged;

  const _PolicyCheckboxTile({
    required this.value,
    required this.title,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: const Color(0xFF4A58FF),
      checkColor: Colors.white,
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.8,
          fontWeight: FontWeight.w600,
          height: 1.25,
        ),
      ),
    );
  }
}

class _ErrorInfoCard extends StatelessWidget {
  final String message;

  const _ErrorInfoCard({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF2A1717),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE53935).withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFE57373),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.7,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JoinHintsCard extends StatelessWidget {
  const _JoinHintsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF17181C),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bon à savoir',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 10),
          _HintLine(
            text: 'Vous pouvez coller un lien complet ou seulement le token.',
          ),
          SizedBox(height: 7),
          _HintLine(
            text: 'Commencez par vérifier l’invitation avant de rejoindre.',
          ),
          SizedBox(height: 7),
          _HintLine(
            text:
                'Si le groupe exige une acceptation explicite, cochez toutes les validations demandées.',
          ),
        ],
      ),
    );
  }
}

class _HintLine extends StatelessWidget {
  final String text;

  const _HintLine({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.check_circle_outline_rounded,
            size: 16,
            color: Color(0xFF7AB8FF),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11.8,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
