import 'package:flutter/material.dart';

import '../../data/models/group_model.dart';
import '../../data/services/group_tontine_api_service.dart';

class GroupFeesSettingsResult {
  final int adminCommissionValue;
  final String adminCommissionType;
  final int distribPayFeePercent;
  final bool allowAdminToChangePayoutDate;

  const GroupFeesSettingsResult({
    required this.adminCommissionValue,
    required this.adminCommissionType,
    required this.distribPayFeePercent,
    required this.allowAdminToChangePayoutDate,
  });
}

class GroupFeesSettingsPage extends StatefulWidget {
  final String token;
  final GroupModel group;

  const GroupFeesSettingsPage({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<GroupFeesSettingsPage> createState() => _GroupFeesSettingsPageState();
}

class _GroupFeesSettingsPageState extends State<GroupFeesSettingsPage> {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);
  static const Color _card = Color(0xFF131C26);
  static const Color _primary = Color(0xFF4A58FF);
  static const Color _green = Color(0xFF16C47F);
  static const Color _gold = Color(0xFFFFB020);

  final TextEditingController _adminCommissionValueController =
      TextEditingController();
  final TextEditingController _distribPayFeePercentController =
      TextEditingController();

  String _adminCommissionType = 'FIXED';
  bool _allowAdminToChangePayoutDate = true;

  bool _saving = false;
  bool _saved = false;

  int _initialAdminCommissionValue = 0;
  String _initialAdminCommissionType = 'FIXED';
  int _initialDistribPayFeePercent = 1;
  bool _initialAllowAdminToChangePayoutDate = true;

  @override
  void initState() {
    super.initState();
    _prefillFromGroup();

    _adminCommissionValueController.addListener(_handleFormChanged);
    _distribPayFeePercentController.addListener(_handleFormChanged);
  }

  @override
  void dispose() {
    _adminCommissionValueController.removeListener(_handleFormChanged);
    _distribPayFeePercentController.removeListener(_handleFormChanged);
    _adminCommissionValueController.dispose();
    _distribPayFeePercentController.dispose();
    super.dispose();
  }

  void _handleFormChanged() {
    if (_saved) {
      setState(() {
        _saved = false;
      });
      return;
    }
    setState(() {});
  }

  bool get _hasChanges {
    final currentAdminCommissionValue =
        int.tryParse(_adminCommissionValueController.text.trim()) ?? 0;
    final currentDistribPayFeePercent =
        int.tryParse(_distribPayFeePercentController.text.trim()) ?? 0;

    return currentAdminCommissionValue != _initialAdminCommissionValue ||
        _adminCommissionType != _initialAdminCommissionType ||
        currentDistribPayFeePercent != _initialDistribPayFeePercent ||
        _allowAdminToChangePayoutDate != _initialAllowAdminToChangePayoutDate;
  }

  void _prefillFromGroup() {
    _initialAdminCommissionValue = widget.group.adminCommissionValue;
    _initialAdminCommissionType =
        widget.group.adminCommissionType.trim().toUpperCase() == 'PERCENT'
            ? 'PERCENT'
            : 'FIXED';
    _initialDistribPayFeePercent = widget.group.distribPayFeePercent;
    _initialAllowAdminToChangePayoutDate =
        widget.group.allowAdminToChangePayoutDate;

    _adminCommissionValueController.text =
        _initialAdminCommissionValue.toString();
    _distribPayFeePercentController.text =
        _initialDistribPayFeePercent.toString();
    _adminCommissionType = _initialAdminCommissionType;
    _allowAdminToChangePayoutDate = _initialAllowAdminToChangePayoutDate;
  }

  List<GroupMemberModel> _extractActiveMembers() {
    return widget.group.members
        .where((member) => member.active && member.userId.trim().isNotEmpty)
        .toList();
  }

  List<String> _buildBeneficiaryOrderUserIds() {
    final configured = widget.group.beneficiaryOrderUserIds
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (configured.isNotEmpty) {
      return configured;
    }

    return _extractActiveMembers().map((e) => e.userId.trim()).toList();
  }

  String _resolveFirstBeneficiaryUserId(List<String> orderedIds) {
    final configured = (widget.group.firstBeneficiaryUserId ?? '').trim();
    if (configured.isNotEmpty) {
      return configured;
    }

    if (orderedIds.isNotEmpty) {
      return orderedIds.first;
    }

    return '';
  }

  DateTime? _parseAnyDate(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return null;

    final isoParsed = DateTime.tryParse(value);
    if (isoParsed != null) return isoParsed;

    final match = RegExp(r'^(\d{2})\/(\d{2})\/(\d{4})$').firstMatch(value);
    if (match == null) return null;

    final day = int.tryParse(match.group(1)!);
    final month = int.tryParse(match.group(2)!);
    final year = int.tryParse(match.group(3)!);

    if (day == null || month == null || year == null) return null;

    final dt = DateTime(year, month, day);
    if (dt.day != day || dt.month != month || dt.year != year) {
      return null;
    }

    return dt;
  }

  String _resolveStartDateIso() {
    final raw = (widget.group.tontineStartDate ?? '').trim();
    if (raw.isEmpty) {
      throw Exception(
        'La campagne doit être configurée avant d’enregistrer les frais.',
      );
    }

    final parsed = _parseAnyDate(raw);
    if (parsed == null) {
      throw Exception('Date de début de campagne invalide.');
    }

    final normalized = DateTime(parsed.year, parsed.month, parsed.day);
    return normalized.toUtc().toIso8601String();
  }

  String _resolveEndDateIso() {
    final raw = (widget.group.tontineEndDate ?? '').trim();
    if (raw.isEmpty) {
      throw Exception(
        'La campagne doit être configurée avant d’enregistrer les frais.',
      );
    }

    final parsed = _parseAnyDate(raw);
    if (parsed == null) {
      throw Exception('Date de fin de campagne invalide.');
    }

    final normalized = DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
      23,
      59,
      59,
      999,
    );
    return normalized.toUtc().toIso8601String();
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
          duration: const Duration(milliseconds: 1100),
        ),
      );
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
            enabled: !_saving,
            style: const TextStyle(
              color: Colors.white,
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
                borderSide: BorderSide(
                  color: _primary,
                ),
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
    if (_saving || !_hasChanges) return;

    final adminCommissionValue =
        int.tryParse(_adminCommissionValueController.text.trim());
    final distribPayFeePercent =
        int.tryParse(_distribPayFeePercentController.text.trim());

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

    final beneficiaryOrderUserIds = _buildBeneficiaryOrderUserIds();
    final firstBeneficiaryUserId =
        _resolveFirstBeneficiaryUserId(beneficiaryOrderUserIds);

    if (beneficiaryOrderUserIds.isEmpty || firstBeneficiaryUserId.isEmpty) {
      _showInfo(
        'Configurez d’abord la campagne de tontine avant d’enregistrer les frais.',
      );
      return;
    }

    final contributionAmount = widget.group.contributionAmount;
    if (contributionAmount <= 0) {
      _showInfo('Montant de cotisation introuvable sur le groupe.');
      return;
    }

    final payoutAmountPerCycle = widget.group.payoutAmountPerCycle > 0
        ? widget.group.payoutAmountPerCycle
        : contributionAmount * beneficiaryOrderUserIds.length;

    if (payoutAmountPerCycle <= 0) {
      _showInfo('Montant de décaissement invalide.');
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      await GroupTontineApiService.configureTontine(
        token: widget.token,
        groupId: widget.group.groupId,
        startDateIso: _resolveStartDateIso(),
        endDateIso: _resolveEndDateIso(),
        firstBeneficiaryUserId: firstBeneficiaryUserId,
        beneficiaryOrderUserIds: beneficiaryOrderUserIds,
        releaseMode: (widget.group.releaseMode ?? 'AUTO').trim().toUpperCase(),
        contributionAmount: contributionAmount,
        payoutAmountPerCycle: payoutAmountPerCycle,
        cycleCount: widget.group.cycleCount,
        autoDisbursementEnabled: widget.group.autoDisbursementEnabled,
        allowAdminToChangePayoutDate: _allowAdminToChangePayoutDate,
        rotationType: 'MANUAL',
        adminCommissionValue: adminCommissionValue,
        adminCommissionType: _adminCommissionType,
        distribPayFeePercent: distribPayFeePercent,
        reminderDaysBefore: const [3, 1],
      );

      final result = GroupFeesSettingsResult(
        adminCommissionValue: adminCommissionValue,
        adminCommissionType: _adminCommissionType,
        distribPayFeePercent: distribPayFeePercent,
        allowAdminToChangePayoutDate: _allowAdminToChangePayoutDate,
      );

      setState(() {
        _initialAdminCommissionValue = adminCommissionValue;
        _initialAdminCommissionType = _adminCommissionType;
        _initialDistribPayFeePercent = distribPayFeePercent;
        _initialAllowAdminToChangePayoutDate = _allowAdminToChangePayoutDate;
        _saved = true;
        _saving = false;
      });

      _showSuccess('Frais enregistrés avec succès.');

      await Future.delayed(const Duration(milliseconds: 850));

      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showInfo(
        e.toString().replaceFirst('Exception: ', '').trim(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupName =
        widget.group.name.trim().isEmpty ? 'Groupe' : widget.group.name.trim();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'Frais et commissions',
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
                              Color(0xFF3A2B00),
                              Color(0xFF9A6B00),
                              Color(0xFFFFB020),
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
                              'Définissez les frais financiers et les règles de gestion liées à la tontine.',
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
                      _sectionTitle(
                        'Commission administrateur',
                        'Choisissez le mode de commission et la valeur appliquée.',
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
                              onChanged: _saving
                                  ? null
                                  : (value) {
                                      if (value == null) return;
                                      setState(() {
                                        _adminCommissionType = value;
                                        _saved = false;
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
                        'Définissez le pourcentage appliqué par la plateforme.',
                      ),
                      const SizedBox(height: 10),
                      _textFieldTile(
                        label: 'Frais DistribPay (%)',
                        controller: _distribPayFeePercentController,
                        hint: 'Ex: 1',
                        keyboardType: TextInputType.number,
                        suffix: Icon(
                          Icons.percent_rounded,
                          color: Colors.white.withValues(alpha: 0.70),
                          size: 18,
                        ),
                      ),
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
                          onChanged: _saving
                              ? null
                              : (value) {
                                  setState(() {
                                    _allowAdminToChangePayoutDate = value;
                                    _saved = false;
                                  });
                                },
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_saved)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _green.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _green.withValues(alpha: 0.24),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: _green,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Les frais ont bien été enregistrés.',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    fontSize: 11.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: (_saving || !_hasChanges) ? null : _save,
                            icon: _saving
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined, size: 18),
                            label: Text(
                              _saving
                                  ? 'Enregistrement...'
                                  : 'Enregistrer les frais',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primary,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor:
                                  _primary.withValues(alpha: 0.45),
                              disabledForegroundColor:
                                  Colors.white.withValues(alpha: 0.75),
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
