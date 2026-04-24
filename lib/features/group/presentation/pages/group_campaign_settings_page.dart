import 'package:flutter/material.dart';

import '../../data/models/group_model.dart';
import '../../data/services/group_tontine_api_service.dart';

class GroupCampaignSettingsResult {
  final String campaignStart;
  final String campaignEnd;
  final int cycleDurationDays;
  final bool autoRelease;
  final String? nextBeneficiaryUserId;
  final String? nextBeneficiaryLabel;

  final int adminCommissionValue;
  final String adminCommissionType;
  final int distribPayFeePercent;
  final bool allowAdminToChangePayoutDate;

  final bool scheduleConfigured;
  final bool campaignLocked;
  final bool canEditCampaign;
  final bool canConfigureCampaign;
  final int currentCycleNumber;
  final String currentCycleStatus;
  final String currentCycleId;
  final GroupModel? updatedGroup;

  const GroupCampaignSettingsResult({
    required this.campaignStart,
    required this.campaignEnd,
    required this.cycleDurationDays,
    required this.autoRelease,
    this.nextBeneficiaryUserId,
    this.nextBeneficiaryLabel,
    required this.adminCommissionValue,
    required this.adminCommissionType,
    required this.distribPayFeePercent,
    required this.allowAdminToChangePayoutDate,
    required this.scheduleConfigured,
    required this.campaignLocked,
    required this.canEditCampaign,
    required this.canConfigureCampaign,
    required this.currentCycleNumber,
    required this.currentCycleStatus,
    required this.currentCycleId,
    this.updatedGroup,
  });
}

class GroupCampaignSettingsPage extends StatefulWidget {
  final String token;
  final GroupModel group;

  const GroupCampaignSettingsPage({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<GroupCampaignSettingsPage> createState() =>
      _GroupCampaignSettingsPageState();
}

class _GroupCampaignSettingsPageState extends State<GroupCampaignSettingsPage> {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);
  static const Color _card = Color(0xFF131C26);
  static const Color _primary = Color(0xFF4A58FF);
  static const Color _green = Color(0xFF16C47F);
  static const Color _gold = Color(0xFFFFB020);
  static const Color _muted = Color(0xFF9AA4B2);

  final TextEditingController _campaignStartController =
      TextEditingController();
  final TextEditingController _campaignEndController = TextEditingController();
  final TextEditingController _cycleCountController = TextEditingController();

  final TextEditingController _adminCommissionValueController =
      TextEditingController();
  final TextEditingController _distribPayFeePercentController =
      TextEditingController();

  bool _autoRelease = true;
  bool _saving = false;

  String _adminCommissionType = 'FIXED';
  bool _allowAdminToChangePayoutDate = true;

  String? _nextBeneficiaryUserId;
  String? _nextBeneficiaryLabel;

  bool get _campaignLocked {
    if (widget.group.campaignLocked) {
      return true;
    }

    if (widget.group.currentCycleStatus.isNotEmpty &&
        const ['OPEN', 'READY', 'RELEASING']
            .contains(widget.group.currentCycleStatus.trim().toUpperCase())) {
      return true;
    }

    if (widget.group.currentCycleId.trim().isNotEmpty) {
      return true;
    }

    if (widget.group.scheduleConfigured &&
        widget.group.currentCycleNumber > 0) {
      return true;
    }

    return false;
  }

  bool get _canEditCampaign {
    if (!widget.group.isAdmin) {
      return false;
    }

    if (widget.group.canEditCampaign) {
      return true;
    }

    return !_campaignLocked;
  }

  bool get _canEditDistribPayFee => false;

  @override
  void initState() {
    super.initState();

    final releaseMode = (widget.group.releaseMode ?? '').trim().toUpperCase();
    _autoRelease = releaseMode != 'MANUAL';

    _prefillFromGroup();
  }

  @override
  void dispose() {
    _campaignStartController.dispose();
    _campaignEndController.dispose();
    _cycleCountController.dispose();
    _adminCommissionValueController.dispose();
    _distribPayFeePercentController.dispose();
    super.dispose();
  }

  void _prefillFromGroup() {
    final start = widget.group.tontineStartDate;
    final end = widget.group.tontineEndDate;

    if (start != null && start.trim().isNotEmpty) {
      _campaignStartController.text = _normalizeDateForUi(start);
    }

    if (end != null && end.trim().isNotEmpty) {
      _campaignEndController.text = _normalizeDateForUi(end);
    }

    final initialCycleCount =
        (widget.group.cycleCount != null && widget.group.cycleCount! > 0)
            ? widget.group.cycleCount!
            : _extractActiveMembers().length;

    _cycleCountController.text =
        initialCycleCount > 0 ? initialCycleCount.toString() : '1';

    _nextBeneficiaryUserId = widget.group.firstBeneficiaryUserId;

    if ((_nextBeneficiaryUserId ?? '').isNotEmpty) {
      final members = _extractActiveMembers();
      for (final member in members) {
        if (member.userId == _nextBeneficiaryUserId) {
          _nextBeneficiaryLabel = _memberLabel(member);
          break;
        }
      }
    }

    if ((_nextBeneficiaryUserId ?? '').isEmpty) {
      final members = _extractActiveMembers();
      if (members.isNotEmpty) {
        _nextBeneficiaryUserId = members.first.userId;
        _nextBeneficiaryLabel = _memberLabel(members.first);
      }
    }

    _adminCommissionType =
        widget.group.adminCommissionType.trim().toUpperCase() == 'PERCENT'
            ? 'PERCENT'
            : 'FIXED';

    _adminCommissionValueController.text =
        widget.group.adminCommissionValue.toString();

    _distribPayFeePercentController.text =
        widget.group.distribPayFeePercent.toString();

    _allowAdminToChangePayoutDate = widget.group.allowAdminToChangePayoutDate;
  }

  String _normalizeDateForUi(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return '';

    if (RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(value)) {
      return value;
    }

    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;

    return _formatDate(parsed);
  }

  String _formatDate(DateTime value) {
    final dd = value.day.toString().padLeft(2, '0');
    final mm = value.month.toString().padLeft(2, '0');
    final yyyy = value.year.toString();
    return '$dd/$mm/$yyyy';
  }

  DateTime? _parseUiDate(String value) {
    final raw = value.trim();
    final match = RegExp(r'^(\d{2})\/(\d{2})\/(\d{4})$').firstMatch(raw);
    if (match == null) return null;

    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);

    final dt = DateTime(year, month, day);
    if (dt.day != day || dt.month != month || dt.year != year) {
      return null;
    }

    return dt;
  }

  String _toIsoStartOfDay(DateTime date) {
    final value = DateTime(date.year, date.month, date.day);
    return value.toUtc().toIso8601String();
  }

  String _toIsoEndOfDay(DateTime date) {
    final value = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
    return value.toUtc().toIso8601String();
  }

  List<GroupMemberModel> _extractActiveMembers() {
    return widget.group.members
        .where((member) => member.active && member.userId.trim().isNotEmpty)
        .toList();
  }

  String _memberLabel(GroupMemberModel member) {
    final fullName = (member.fullName ?? '').trim();
    if (fullName.isNotEmpty) return fullName;

    final combined =
        '${member.firstName ?? ''} ${member.lastName ?? ''}'.trim();
    if (combined.isNotEmpty) return combined;

    final publicId = (member.publicId ?? '').trim();
    if (publicId.isNotEmpty) return publicId;

    return 'Membre';
  }

  String _memberSubtitle(GroupMemberModel member) {
    final publicId = (member.publicId ?? '').trim();
    if (publicId.isNotEmpty) return publicId;
    return member.userId;
  }

  Widget _memberAvatar(GroupMemberModel member) {
    final label = _memberLabel(member).trim();
    final initials = label.isEmpty
        ? 'M'
        : label
            .split(RegExp(r'\s+'))
            .where((e) => e.trim().isNotEmpty)
            .take(2)
            .map((e) => e.trim()[0].toUpperCase())
            .join();

    return Container(
      height: 46,
      width: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _primary.withValues(alpha: 0.14),
      ),
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    );
  }

  List<GroupMemberModel> _buildOrderedMembers() {
    final members = _extractActiveMembers();
    if (members.isEmpty) return const [];

    final firstId = (_nextBeneficiaryUserId ?? '').trim();
    if (firstId.isEmpty) return members;

    final startIndex = members.indexWhere((m) => m.userId == firstId);
    if (startIndex < 0) return members;

    return [
      ...members.sublist(startIndex),
      ...members.sublist(0, startIndex),
    ];
  }

  List<String> _buildBeneficiaryOrderUserIds() {
    return _buildOrderedMembers().map((member) => member.userId).toList();
  }

  String _buildBeneficiaryOrderPreview() {
    final orderedMembers = _buildOrderedMembers();
    if (orderedMembers.isEmpty) {
      return 'Aucun membre actif disponible.';
    }

    return orderedMembers
        .asMap()
        .entries
        .map((entry) => '${entry.key + 1}. ${_memberLabel(entry.value)}')
        .join('\n');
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

  Future<void> _pickDate(TextEditingController controller) async {
    if (!_canEditCampaign) {
      _showInfo(
        'La campagne est verrouillée. Attendez la fin du cycle actif pour la modifier.',
      );
      return;
    }

    final now = DateTime.now();
    final initial = _parseUiDate(controller.text.trim()) ?? now;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
      helpText: 'Choisir une date',
      cancelText: 'Annuler',
      confirmText: 'Valider',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: _primary,
              surface: _card,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: _card,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null) return;

    controller.text = _formatDate(picked);
    setState(() {});
  }

  Future<void> _chooseFirstBeneficiary() async {
    if (!_canEditCampaign) {
      _showInfo(
        'Le cycle en cours verrouille la campagne. Modification indisponible pour le moment.',
      );
      return;
    }

    final members = _extractActiveMembers();

    if (members.isEmpty) {
      _showInfo('Aucun membre actif disponible.');
      return;
    }

    final result = await showModalBottomSheet<GroupMemberModel>(
      context: context,
      backgroundColor: _card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Choisir le premier bénéficiaire',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Sélectionnez le membre qui recevra le premier décaissement.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: members.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final member = members[index];
                      final selected =
                          member.userId == (_nextBeneficiaryUserId ?? '');

                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => Navigator.of(context).pop(member),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.03),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: selected
                                    ? _primary.withValues(alpha: 0.70)
                                    : Colors.white.withValues(alpha: 0.06),
                              ),
                            ),
                            child: Row(
                              children: [
                                _memberAvatar(member),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _memberLabel(member),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13.2,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _memberSubtitle(member),
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.60),
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        member.role.trim().isEmpty
                                            ? 'MEMBER'
                                            : member.role,
                                        style: TextStyle(
                                          color: selected ? _primary : _muted,
                                          fontSize: 10.8,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Icon(
                                  selected
                                      ? Icons.check_circle_rounded
                                      : Icons.chevron_right_rounded,
                                  color: selected
                                      ? _green
                                      : Colors.white.withValues(alpha: 0.55),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (result == null) return;

    setState(() {
      _nextBeneficiaryUserId = result.userId;
      _nextBeneficiaryLabel = _memberLabel(result);
    });
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.66),
            fontSize: 11.1,
            height: 1.34,
          ),
        ),
      ],
    );
  }

  Widget _textFieldTile({
    required String label,
    required TextEditingController controller,
    String hint = '',
    TextInputType keyboardType = TextInputType.text,
    Widget? suffix,
    bool readOnly = false,
    VoidCallback? onTap,
    int maxLines = 1,
    bool enabled = true,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.60),
              fontSize: 10.4,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            readOnly: readOnly,
            onTap: onTap,
            enabled: enabled,
            maxLines: maxLines,
            style: TextStyle(
              color:
                  enabled ? Colors.white : Colors.white.withValues(alpha: 0.70),
              fontSize: 12.4,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.34),
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.03),
              suffixIcon: suffix,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
                borderSide: BorderSide(color: _primary),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _readOnlyMultiLineTile({
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.60),
              fontSize: 10.4,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.4,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.14),
            ),
            child: Icon(
              icon,
              color: accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.64),
                    fontSize: 10.9,
                    height: 1.28,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing,
          ],
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (_saving) return;

    if (!_canEditCampaign) {
      _showInfo(
        'La campagne est déjà verrouillée. Attendez la fin du cycle actif.',
      );
      return;
    }

    final startRaw = _campaignStartController.text.trim();
    final endRaw = _campaignEndController.text.trim();
    final cycleCountRaw = _cycleCountController.text.trim();

    final adminCommissionValue =
        int.tryParse(_adminCommissionValueController.text.trim());
    final distribPayFeePercent =
        int.tryParse(_distribPayFeePercentController.text.trim());

    final startDate = _parseUiDate(startRaw);
    if (startDate == null) {
      _showInfo('Choisissez une date de début valide.');
      return;
    }

    final endDate = _parseUiDate(endRaw);
    if (endDate == null) {
      _showInfo('Choisissez une date de fin valide.');
      return;
    }

    if (!endDate.isAfter(startDate)) {
      _showInfo('La date de fin doit être après la date de début.');
      return;
    }

    final cycleCount = int.tryParse(cycleCountRaw);
    if (cycleCount == null || cycleCount <= 0) {
      _showInfo('Le nombre de cycles doit être un nombre valide.');
      return;
    }

    if (adminCommissionValue == null || adminCommissionValue < 0) {
      _showInfo('La commission admin doit être une valeur valide.');
      return;
    }

    if (_adminCommissionType == 'PERCENT' && adminCommissionValue > 100) {
      _showInfo('La commission admin en pourcentage ne peut pas dépasser 100.');
      return;
    }

    if (distribPayFeePercent == null || distribPayFeePercent < 0) {
      _showInfo('Le pourcentage des frais DistribPay doit être valide.');
      return;
    }

    if (distribPayFeePercent > 100) {
      _showInfo(
        'Le pourcentage des frais DistribPay ne peut pas dépasser 100.',
      );
      return;
    }

    if ((_nextBeneficiaryUserId ?? '').trim().isEmpty) {
      _showInfo('Choisissez le premier bénéficiaire.');
      return;
    }

    final beneficiaryOrderUserIds = _buildBeneficiaryOrderUserIds();

    if (beneficiaryOrderUserIds.isEmpty) {
      _showInfo('Impossible de construire l’ordre des bénéficiaires.');
      return;
    }

    if (!beneficiaryOrderUserIds.contains(_nextBeneficiaryUserId)) {
      _showInfo(
        'Le premier bénéficiaire doit aussi figurer dans l’ordre des bénéficiaires.',
      );
      return;
    }

    final contributionAmount = widget.group.contributionAmount;
    final payoutAmountPerCycle = widget.group.payoutAmountPerCycle > 0
        ? widget.group.payoutAmountPerCycle
        : contributionAmount *
            (widget.group.maxMembers > 0
                ? widget.group.maxMembers
                : beneficiaryOrderUserIds.length);

    if (contributionAmount <= 0) {
      _showInfo('Montant de cotisation introuvable sur le groupe.');
      return;
    }

    if (payoutAmountPerCycle <= 0) {
      _showInfo('Montant de décaissement invalide.');
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final response = await GroupTontineApiService.configureTontine(
        token: widget.token,
        groupId: widget.group.groupId,
        startDateIso: _toIsoStartOfDay(startDate),
        endDateIso: _toIsoEndOfDay(endDate),
        firstBeneficiaryUserId: _nextBeneficiaryUserId!,
        beneficiaryOrderUserIds: beneficiaryOrderUserIds,
        releaseMode: _autoRelease ? 'AUTO' : 'MANUAL',
        contributionAmount: contributionAmount,
        payoutAmountPerCycle: payoutAmountPerCycle,
        cycleCount: cycleCount,
        autoDisbursementEnabled: _autoRelease,
        allowAdminToChangePayoutDate: _allowAdminToChangePayoutDate,
        rotationType: 'MANUAL',
        adminCommissionValue: adminCommissionValue,
        adminCommissionType: _adminCommissionType,
        distribPayFeePercent: distribPayFeePercent,
        reminderDaysBefore: const [3, 1],
      );

      final updatedGroup = GroupModel.fromJson(response);

      if (!mounted) return;

      Navigator.of(context).pop(
        GroupCampaignSettingsResult(
          campaignStart: _formatDate(startDate),
          campaignEnd: _formatDate(endDate),
          cycleDurationDays: cycleCount,
          autoRelease: _autoRelease,
          nextBeneficiaryUserId: _nextBeneficiaryUserId,
          nextBeneficiaryLabel: _nextBeneficiaryLabel,
          adminCommissionValue: adminCommissionValue,
          adminCommissionType: _adminCommissionType,
          distribPayFeePercent: distribPayFeePercent,
          allowAdminToChangePayoutDate: _allowAdminToChangePayoutDate,
          scheduleConfigured: updatedGroup.scheduleConfigured,
          campaignLocked: updatedGroup.campaignLocked,
          canEditCampaign: updatedGroup.canEditCampaign,
          canConfigureCampaign: updatedGroup.canConfigureCampaign,
          currentCycleNumber: updatedGroup.currentCycleNumber,
          currentCycleStatus: updatedGroup.currentCycleStatus,
          currentCycleId: updatedGroup.currentCycleId,
          updatedGroup: updatedGroup,
        ),
      );
    } catch (e) {
      _showInfo(
        e.toString().replaceFirst('Exception: ', '').trim(),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupName =
        widget.group.name.trim().isEmpty ? 'Groupe' : widget.group.name.trim();

    final beneficiaryLabel = (_nextBeneficiaryLabel ?? '').trim().isEmpty
        ? 'Aucun bénéficiaire sélectionné'
        : _nextBeneficiaryLabel!.trim();

    final beneficiaryOrderPreview = _buildBeneficiaryOrderPreview();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'Campagne de tontine',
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
                              'Définissez la période de campagne, le nombre de cycles, les frais et le mode de décaissement.',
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
                      if (_campaignLocked) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _gold.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _gold.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                color: _gold,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'La campagne est verrouillée pendant le cycle en cours. Vous pourrez la modifier une fois le cycle terminé.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 11.6,
                                    height: 1.35,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      _sectionTitle(
                        'Période de campagne',
                        'La campagne délimite le début et la fin de la séquence de cycles.',
                      ),
                      const SizedBox(height: 10),
                      _textFieldTile(
                        label: 'Date de début de campagne',
                        controller: _campaignStartController,
                        hint: 'Ex: 20/04/2026',
                        readOnly: true,
                        enabled: _canEditCampaign,
                        onTap: () => _pickDate(_campaignStartController),
                        suffix: IconButton(
                          onPressed: _canEditCampaign
                              ? () => _pickDate(_campaignStartController)
                              : null,
                          icon: const Icon(
                            Icons.calendar_today_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _textFieldTile(
                        label: 'Date de fin de campagne',
                        controller: _campaignEndController,
                        hint: 'Ex: 05/09/2026',
                        readOnly: true,
                        enabled: _canEditCampaign,
                        onTap: () => _pickDate(_campaignEndController),
                        suffix: IconButton(
                          onPressed: _canEditCampaign
                              ? () => _pickDate(_campaignEndController)
                              : null,
                          icon: const Icon(
                            Icons.event_available_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _sectionTitle(
                        'Planification des cycles',
                        'Définissez ici le nombre total de cycles à exécuter pour cette campagne.',
                      ),
                      const SizedBox(height: 10),
                      _textFieldTile(
                        label: 'Nombre de cycles',
                        controller: _cycleCountController,
                        hint: 'Ex: 10',
                        keyboardType: TextInputType.number,
                        enabled: _canEditCampaign,
                      ),
                      const SizedBox(height: 16),
                      _sectionTitle(
                        'Mode de décaissement',
                        'Choisissez si le système enchaîne les cycles ou si un responsable les programme.',
                      ),
                      const SizedBox(height: 10),
                      _infoTile(
                        icon: Icons.autorenew_rounded,
                        title: 'Décaissement automatique',
                        subtitle: _autoRelease
                            ? 'Le système crée et enchaîne les cycles dans la période définie.'
                            : 'Le prochain cycle sera préparé manuellement par un responsable.',
                        accent: _autoRelease ? _green : _gold,
                        trailing: Switch(
                          value: _autoRelease,
                          activeThumbColor: _green,
                          onChanged: !_canEditCampaign
                              ? null
                              : (value) {
                                  setState(() {
                                    _autoRelease = value;
                                  });
                                },
                        ),
                      ),
                      const SizedBox(height: 16),
                      _sectionTitle(
                        'Premier bénéficiaire',
                        'Choisissez le membre qui recevra le premier décaissement.',
                      ),
                      const SizedBox(height: 10),
                      _infoTile(
                        icon: Icons.person_outline_rounded,
                        title: 'Bénéficiaire sélectionné',
                        subtitle: beneficiaryLabel,
                        accent: _primary,
                        trailing: TextButton(
                          onPressed:
                              _canEditCampaign ? _chooseFirstBeneficiary : null,
                          child: const Text('Choisir'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _sectionTitle(
                        'Ordre des bénéficiaires',
                        'L’ordre est généré automatiquement à partir des membres actifs en commençant par le premier bénéficiaire choisi.',
                      ),
                      const SizedBox(height: 10),
                      _readOnlyMultiLineTile(
                        label: 'Ordre généré',
                        value: beneficiaryOrderPreview,
                      ),
                      const SizedBox(height: 16),
                      _sectionTitle(
                        'Commission administrateur',
                        'Définissez le type et la valeur de la commission appliquée par l’administrateur du groupe.',
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Type de commission admin',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.60),
                                fontSize: 10.4,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _adminCommissionType,
                              dropdownColor: _card,
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.03),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.06),
                                  ),
                                ),
                                focusedBorder: const OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(12)),
                                  borderSide: BorderSide(color: _primary),
                                ),
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.4,
                                fontWeight: FontWeight.w700,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'FIXED',
                                  child: Text('Montant fixe'),
                                ),
                                DropdownMenuItem(
                                  value: 'PERCENT',
                                  child: Text('Pourcentage'),
                                ),
                              ],
                              onChanged: !_canEditCampaign
                                  ? null
                                  : (value) {
                                      if (value == null) return;
                                      setState(() {
                                        _adminCommissionType = value;
                                      });
                                    },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      _textFieldTile(
                        label: _adminCommissionType == 'PERCENT'
                            ? 'Valeur de la commission admin (%)'
                            : 'Valeur de la commission admin (FCFA)',
                        controller: _adminCommissionValueController,
                        hint: _adminCommissionType == 'PERCENT'
                            ? 'Ex: 5'
                            : 'Ex: 1000',
                        keyboardType: TextInputType.number,
                        enabled: _canEditCampaign,
                        suffix: Icon(
                          _adminCommissionType == 'PERCENT'
                              ? Icons.percent_rounded
                              : Icons.payments_outlined,
                          color: Colors.white.withValues(alpha: 0.70),
                          size: 18,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _sectionTitle(
                        'Frais DistribPay',
                        'Le pourcentage plateforme est piloté côté DistribPay.',
                      ),
                      const SizedBox(height: 10),
                      _textFieldTile(
                        label: 'Frais DistribPay (%)',
                        controller: _distribPayFeePercentController,
                        hint: 'Ex: 1',
                        keyboardType: TextInputType.number,
                        enabled: _canEditCampaign && _canEditDistribPayFee,
                        suffix: Icon(
                          _canEditDistribPayFee
                              ? Icons.percent_rounded
                              : Icons.lock_outline_rounded,
                          color: Colors.white.withValues(alpha: 0.70),
                          size: 18,
                        ),
                      ),
                      if (!_canEditDistribPayFee) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Ce pourcentage est défini par DistribPay et n’est pas modifiable par l’administrateur du groupe.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.58),
                            fontSize: 10.8,
                            height: 1.3,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      _sectionTitle(
                        'Souplesse de gestion',
                        'Déterminez si l’administrateur peut ajuster la date de décaissement.',
                      ),
                      const SizedBox(height: 10),
                      _infoTile(
                        icon: Icons.edit_calendar_rounded,
                        title: 'Modification de la date de décaissement',
                        subtitle: _allowAdminToChangePayoutDate
                            ? 'L’administrateur peut ajuster la date prévue du décaissement.'
                            : 'La date de décaissement reste verrouillée après configuration.',
                        accent: _allowAdminToChangePayoutDate ? _green : _gold,
                        trailing: Switch(
                          value: _allowAdminToChangePayoutDate,
                          activeThumbColor: _green,
                          onChanged: !_canEditCampaign
                              ? null
                              : (value) {
                                  setState(() {
                                    _allowAdminToChangePayoutDate = value;
                                  });
                                },
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed:
                              (_saving || !_canEditCampaign) ? null : _save,
                          icon: _saving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  _campaignLocked
                                      ? Icons.lock_outline_rounded
                                      : Icons.save_outlined,
                                  size: 18,
                                ),
                          label: Text(
                            _saving
                                ? 'Enregistrement...'
                                : _campaignLocked
                                    ? 'Campagne verrouillée'
                                    : 'Enregistrer la campagne',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: _campaignLocked
                                ? Colors.white.withValues(alpha: 0.12)
                                : _primary.withValues(alpha: 0.65),
                            disabledForegroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                        ),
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
