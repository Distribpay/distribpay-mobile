import 'package:flutter/material.dart';

import '../../data/models/group_model.dart';
import 'group_campaign_settings_page.dart';
import 'group_sensitive_zone_page.dart';

class GroupSettingsPage extends StatefulWidget {
  final String token;
  final GroupModel group;

  const GroupSettingsPage({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<GroupSettingsPage> createState() => _GroupSettingsPageState();
}

class _GroupSettingsPageState extends State<GroupSettingsPage> {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);
  static const Color _card = Color(0xFF131C26);
  static const Color _primary = Color(0xFF4A58FF);
  static const Color _green = Color(0xFF16C47F);
  static const Color _red = Color(0xFFE53935);
  static const Color _gold = Color(0xFFFFB020);

  late GroupModel _group;

  bool get _isAdmin {
    return (_group.myRole ?? '').trim().toUpperCase() == 'ADMIN';
  }

  bool get _campaignLocked {
    if (_group.campaignLocked == true) return true;

    final status = _group.currentCycleStatus.trim().toUpperCase();
    if (const ['OPEN', 'READY', 'RELEASING'].contains(status)) {
      return true;
    }

    if (_group.currentCycleId.trim().isNotEmpty) {
      return true;
    }

    if (_group.scheduleConfigured && _group.currentCycleNumber > 0) {
      return true;
    }

    return false;
  }

  @override
  void initState() {
    super.initState();
    _group = widget.group;
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: _green,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  String _normalizeDateForUi(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return '-';

    if (RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(value)) {
      return value;
    }

    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;

    final dd = parsed.day.toString().padLeft(2, '0');
    final mm = parsed.month.toString().padLeft(2, '0');
    final yyyy = parsed.year.toString();
    return '$dd/$mm/$yyyy';
  }

  String _resolveBeneficiaryLabel(GroupModel group, String? beneficiaryUserId) {
    final targetId = (beneficiaryUserId ?? '').trim();
    if (targetId.isEmpty) return 'Non défini';

    for (final member in group.members) {
      if (member.userId == targetId) {
        final fullName = (member.fullName ?? '').trim();
        if (fullName.isNotEmpty) return fullName;

        final combined =
            '${member.firstName ?? ''} ${member.lastName ?? ''}'.trim();
        if (combined.isNotEmpty) return combined;

        final publicId = (member.publicId ?? '').trim();
        if (publicId.isNotEmpty) return publicId;
      }
    }

    return targetId;
  }

  Future<void> _openCampaignSettings() async {
    final result = await Navigator.push<GroupCampaignSettingsResult>(
      context,
      MaterialPageRoute(
        builder: (_) => GroupCampaignSettingsPage(
          token: widget.token,
          group: _group,
        ),
      ),
    );

    if (!mounted || result == null) return;

    final mergedGroup = result.updatedGroup ??
        _group.copyWith(
          tontineStartDate: result.campaignStart,
          tontineEndDate: result.campaignEnd,
          cycleCount: result.cycleDurationDays,
          releaseMode: result.autoRelease ? 'AUTO' : 'MANUAL',
          autoDisbursementEnabled: result.autoRelease,
          firstBeneficiaryUserId: result.nextBeneficiaryUserId,
          adminCommissionValue: result.adminCommissionValue,
          adminCommissionType: result.adminCommissionType,
          distribPayFeePercent: result.distribPayFeePercent,
          allowAdminToChangePayoutDate: result.allowAdminToChangePayoutDate,
          scheduleConfigured: result.scheduleConfigured,
          campaignLocked: result.campaignLocked,
          canEditCampaign: result.canEditCampaign,
          canConfigureCampaign: result.canConfigureCampaign,
          currentCycleNumber: result.currentCycleNumber,
          currentCycleStatus: result.currentCycleStatus,
          currentCycleId: result.currentCycleId,
        );

    setState(() {
      _group = mergedGroup;
    });

    final beneficiaryLabel = (result.nextBeneficiaryLabel ?? '').trim().isEmpty
        ? _resolveBeneficiaryLabel(
            _group,
            result.nextBeneficiaryUserId ?? _group.firstBeneficiaryUserId,
          )
        : result.nextBeneficiaryLabel!.trim();

    final commissionLabel = _group.adminCommissionType == 'PERCENT'
        ? '${_group.adminCommissionValue}%'
        : '${_group.adminCommissionValue} FCFA';

    _showSuccess(
      'Campagne enregistrée · '
      'Début ${_normalizeDateForUi(_group.tontineStartDate)} · '
      'Fin ${_normalizeDateForUi(_group.tontineEndDate)} · '
      'Cycles ${_group.cycleCount ?? 0} · '
      'Mode ${_group.autoDisbursementEnabled ? 'automatique' : 'manuel'} · '
      'Bénéficiaire $beneficiaryLabel · '
      'Commission admin $commissionLabel · '
      'DistribPay ${_group.distribPayFeePercent}%',
    );
  }

  void _openThemeSettings() {
    _showInfo('Sous-page "Thème des groupes" à brancher ensuite.');
  }

  void _openRequestsSettings() {
    _showInfo('Sous-page "Gestion des demandes" à brancher ensuite.');
  }

  Future<void> _openSensitiveSettings() async {
    if (!_isAdmin) {
      _showInfo(
        'Seul l’administrateur peut accéder à la zone sensible du groupe.',
      );
      return;
    }

    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => GroupSensitiveZonePage(
          token: widget.token,
          group: _group,
        ),
      ),
    );

    if (!mounted || deleted != true) return;

    _showSuccess('Le groupe a été supprimé définitivement.');

    Navigator.of(context).pop(true);
  }

  Widget _settingsMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    required VoidCallback onTap,
    bool isDanger = false,
    bool enabled = true,
    Widget? badge,
  }) {
    final effectiveAccent =
        enabled ? accent : Colors.white.withValues(alpha: 0.38);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        splashColor: Colors.white.withValues(alpha: 0.04),
        highlightColor: Colors.white.withValues(alpha: 0.02),
        child: Opacity(
          opacity: enabled ? 1 : 0.72,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDanger
                    ? effectiveAccent.withValues(alpha: 0.24)
                    : Colors.white.withValues(alpha: 0.06),
              ),
              boxShadow: [
                BoxShadow(
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                  color: Colors.black.withValues(alpha: 0.10),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: effectiveAccent.withValues(alpha: 0.14),
                  ),
                  child: Icon(
                    icon,
                    color: effectiveAccent,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: isDanger
                              ? effectiveAccent
                              : Colors.white.withValues(
                                  alpha: enabled ? 1 : 0.78,
                                ),
                          fontSize: 13.4,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.64),
                          fontSize: 11,
                          height: 1.30,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: 8),
                  badge,
                ],
                const SizedBox(width: 10),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withValues(alpha: 0.70),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _campaignStateBadge() {
    if (_campaignLocked) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: _gold.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: _gold.withValues(alpha: 0.30),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 14,
              color: _gold,
            ),
            SizedBox(width: 4),
            Text(
              'Verrouillée',
              style: TextStyle(
                color: _gold,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _green.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: _green.withValues(alpha: 0.30),
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.edit_outlined,
            size: 14,
            color: _green,
          ),
          SizedBox(width: 4),
          Text(
            'Modifiable',
            style: TextStyle(
              color: _green,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groupName =
        _group.name.trim().isEmpty ? 'Groupe' : _group.name.trim();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'Paramètres du groupe',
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
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final contentWidth =
                  constraints.maxWidth > 430 ? 430.0 : constraints.maxWidth;

              return Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: contentWidth,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF12214A),
                              Color(0xFF2747C7),
                              Color(0xFF627DFF),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                              color: const Color(0xFF2747C7).withValues(
                                alpha: 0.18,
                              ),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              groupName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Centralisez ici la configuration du groupe, la campagne de tontine, les préférences visuelles et les demandes sensibles.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 11.4,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (!_isAdmin) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Text(
                            'Vous consultez les paramètres du groupe. Seul l’administrateur peut modifier la campagne de tontine.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 11.2,
                              height: 1.35,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (_isAdmin && _campaignLocked) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _gold.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _gold.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Text(
                            'La campagne de ce groupe est actuellement verrouillée car un cycle est déjà en cours ou planifié.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.84),
                              fontSize: 11.2,
                              height: 1.35,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      _GroupInfoCard(group: _group),
                      const SizedBox(height: 12),
                      _settingsMenuTile(
                        icon: Icons.calendar_month_rounded,
                        title: 'Campagne de tontine',
                        subtitle: !_isAdmin
                            ? 'Consultation disponible. Modification réservée à l’administrateur.'
                            : _campaignLocked
                                ? 'Campagne enregistrée et verrouillée pour ce groupe.'
                                : 'Dates, cycles, bénéficiaire, décaissement et frais.',
                        accent: _primary,
                        onTap: _openCampaignSettings,
                        enabled: true,
                        badge: _campaignStateBadge(),
                      ),
                      const SizedBox(height: 10),
                      _settingsMenuTile(
                        icon: Icons.palette_outlined,
                        title: 'Thème des groupes',
                        subtitle:
                            'Choisir un thème d’affichage pour vos groupes.',
                        accent: _primary,
                        onTap: _openThemeSettings,
                      ),
                      const SizedBox(height: 10),
                      _settingsMenuTile(
                        icon: Icons.assignment_outlined,
                        title: 'Gestion des demandes',
                        subtitle:
                            'Retrait, signalement, support et demandes encadrées.',
                        accent: _green,
                        onTap: _openRequestsSettings,
                      ),
                      const SizedBox(height: 10),
                      _settingsMenuTile(
                        icon: Icons.warning_amber_rounded,
                        title: 'Zone sensible',
                        subtitle: _isAdmin
                            ? 'Suppression définitive du groupe et actions irréversibles.'
                            : 'Accès réservé à l’administrateur du groupe.',
                        accent: _red,
                        onTap: _openSensitiveSettings,
                        isDanger: true,
                        enabled: _isAdmin,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GroupInfoCard extends StatefulWidget {
  final GroupModel group;

  const _GroupInfoCard({
    required this.group,
  });

  @override
  State<_GroupInfoCard> createState() => _GroupInfoCardState();
}

class _GroupInfoCardState extends State<_GroupInfoCard> {
  bool _expanded = false;

  String _safeText(String value, {String fallback = '-'}) {
    final v = value.trim();
    return v.isEmpty ? fallback : v;
  }

  String _safeNullableText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _prettyType(String value) {
    switch (value.trim().toUpperCase()) {
      case 'TONTINE':
        return 'Tontine';
      case 'COLLECTIVE':
        return 'Collectif';
      default:
        return value;
    }
  }

  String _prettyRole(String value) {
    switch (value.trim().toUpperCase()) {
      case 'ADMIN':
        return 'Admin';
      case 'SECRETARY':
        return 'Secrétaire';
      case 'SUB_SECRETARY':
        return 'Sous-secrétaire';
      case 'MEMBER':
        return 'Membre';
      default:
        return value;
    }
  }

  String _prettyStatus(String value) {
    switch (value.trim().toUpperCase()) {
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

  Color _statusColor(String value) {
    switch (value.trim().toUpperCase()) {
      case 'ACTIVE':
        return const Color(0xFF16C47F);
      case 'FILLING':
        return const Color(0xFFFFB020);
      case 'DRAFT':
        return const Color(0xFF9E9E9E);
      case 'SUSPENDED':
        return const Color(0xFFE53935);
      case 'CLOSED':
      case 'ARCHIVED':
        return const Color(0xFF7A7A7A);
      default:
        return const Color(0xFF7C5CFF);
    }
  }

  String _formatAmount(num value) {
    final raw = value.toInt().toString();
    return raw.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;

    final groupId = _safeText(group.groupId);
    final type = _prettyType(_safeNullableText(group.type));
    final role = _prettyRole(_safeNullableText(group.myRole));
    final rawStatus = _safeNullableText(group.status);
    final status = _prettyStatus(rawStatus);
    final statusColor = _statusColor(rawStatus);
    final membersValue = '${group.memberCount}/${group.maxMembers}';
    final contributionValue = '${_formatAmount(group.contributionAmount)} FCFA';
    final balanceValue = '${_formatAmount(group.totalBalance)} FCFA';

    final releaseModeRaw =
        _safeNullableText(group.releaseMode, fallback: 'AUTO');
    final releaseMode =
        releaseModeRaw.toUpperCase() == 'MANUAL' ? 'Manuel' : 'Automatique';

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            offset: const Offset(0, 6),
            color: Colors.black.withValues(alpha: 0.10),
          ),
        ],
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                setState(() {
                  _expanded = !_expanded;
                });
              },
              borderRadius: BorderRadius.circular(20),
              splashColor: Colors.white.withValues(alpha: 0.04),
              highlightColor: Colors.white.withValues(alpha: 0.02),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 44,
                      width: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF4A58FF).withValues(alpha: 0.14),
                      ),
                      child: const Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFF7E8BFF),
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Informations du groupe',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Retrouvez ici les informations principales du groupe avant de modifier ses paramètres.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.64),
                              fontSize: 11,
                              height: 1.30,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Colors.white.withValues(alpha: 0.70),
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: _expanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                children: [
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _GroupInfoMiniTile(
                          label: 'ID groupe',
                          value: groupId,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _GroupInfoMiniTile(
                          label: 'Type',
                          value: type,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _GroupInfoMiniTile(
                          label: 'Mon rôle',
                          value: role,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _GroupInfoMiniTile(
                          label: 'Statut',
                          value: status,
                          valueColor: statusColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _GroupInfoMiniTile(
                          label: 'Membres',
                          value: membersValue,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _GroupInfoMiniTile(
                          label: 'Décaissement',
                          value: releaseMode,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _GroupInfoMiniTile(
                          label: 'Cotisation',
                          value: contributionValue,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _GroupInfoMiniTile(
                          label: 'Solde groupe',
                          value: balanceValue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _GroupInfoMiniTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _GroupInfoMiniTile({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.56),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: valueColor ?? Colors.white,
              fontSize: 11.8,
              fontWeight: FontWeight.w700,
              height: 1.18,
            ),
          ),
        ],
      ),
    );
  }
}
