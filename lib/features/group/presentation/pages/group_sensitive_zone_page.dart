import 'package:flutter/material.dart';

import '../../data/models/group_model.dart';
import '../../data/services/group_sensitive_api_service.dart';

class GroupSensitiveZonePage extends StatefulWidget {
  final String token;
  final GroupModel group;

  const GroupSensitiveZonePage({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<GroupSensitiveZonePage> createState() => _GroupSensitiveZonePageState();
}

class _GroupSensitiveZonePageState extends State<GroupSensitiveZonePage> {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);
  static const Color _card = Color(0xFF131C26);
  static const Color _danger = Color(0xFFE53935);
  static const Color _dangerSoft = Color(0xFFFF6B6B);

  final TextEditingController _groupNameController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();

  bool _loading = false;
  bool _showPin = false;
  bool _showConfirmPin = false;
  bool _acceptDanger = false;

  String get _expectedGroupName => widget.group.name.trim();

  bool get _isAdmin {
    return (widget.group.myRole ?? '').trim().toUpperCase() == 'ADMIN';
  }

  bool get _hasActiveCycle {
    final status = widget.group.currentCycleStatus.trim().toUpperCase();
    return const ['OPEN', 'READY', 'RELEASING'].contains(status);
  }

  bool get _hasCurrentCycleId {
    final currentCycleId = widget.group.currentCycleId.trim();
    return currentCycleId.isNotEmpty;
  }

  bool get _campaignLocked {
    return widget.group.campaignLocked == true;
  }

  bool get _canDeleteGroup {
    if (!_isAdmin) return false;
    if (_hasActiveCycle) return false;
    if (_campaignLocked) return false;
    if (widget.group.canEditCampaign == false && _hasCurrentCycleId) {
      return false;
    }
    return true;
  }

  String? get _blockingReason {
    if (!_isAdmin) {
      return 'Seul l’administrateur du groupe peut lancer une suppression définitive.';
    }

    if (_hasActiveCycle) {
      return 'Suppression impossible : un cycle est encore actif sur ce groupe.';
    }

    if (_campaignLocked) {
      return 'Suppression impossible : la campagne est verrouillée.';
    }

    if (widget.group.canEditCampaign == false && _hasCurrentCycleId) {
      return 'Suppression impossible : un cycle existe déjà sur ce groupe.';
    }

    return null;
  }

  @override
  void dispose() {
    _groupNameController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  void _showInfo(String message) {
    if (!mounted) return;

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
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: Colors.green,
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  String _normalize(String value) {
    return value.trim();
  }

  bool _isPinValid(String value) {
    final pin = value.trim();
    return RegExp(r'^\d{4,6}$').hasMatch(pin);
  }

  Future<bool> _showFinalConfirmationDialog() async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) {
            return AlertDialog(
              backgroundColor: _card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Confirmation finale',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: Text(
                'Vous êtes sur le point de supprimer définitivement le groupe "${widget.group.name}". Cette action est irréversible.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.82),
                  height: 1.4,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _danger,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Supprimer'),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  Future<void> _performDeleteRequest({
    required String typedGroupName,
    required String pin,
    required String confirmPin,
  }) async {
    final token = widget.token.trim();
    final groupId = widget.group.groupId.trim();

    if (token.isEmpty) {
      throw Exception('Session invalide. Veuillez vous reconnecter.');
    }

    if (groupId.isEmpty) {
      throw Exception('Identifiant du groupe introuvable.');
    }

    await GroupSensitiveApiService.deleteGroup(
      token: token,
      groupId: groupId,
      groupNameConfirmation: typedGroupName,
      pin: pin,
      confirmPin: confirmPin,
      reason: 'Suppression définitive depuis la zone sensible',
    );
  }

  Future<void> _deleteGroup() async {
    if (_loading) return;

    if (!_canDeleteGroup) {
      _showInfo(_blockingReason ?? 'Suppression impossible.');
      return;
    }

    final typedGroupName = _normalize(_groupNameController.text);
    final pin = _pinController.text.trim();
    final confirmPin = _confirmPinController.text.trim();

    if (typedGroupName.isEmpty) {
      _showInfo('Veuillez saisir le nom exact du groupe.');
      return;
    }

    if (typedGroupName != _expectedGroupName) {
      _showInfo('Le nom du groupe saisi ne correspond pas exactement.');
      return;
    }

    if (!_acceptDanger) {
      _showInfo(
        'Vous devez confirmer que vous comprenez le caractère irréversible de l’action.',
      );
      return;
    }

    if (!_isPinValid(pin)) {
      _showInfo('Le code PIN doit contenir 6 chiffres.');
      return;
    }

    if (!_isPinValid(confirmPin)) {
      _showInfo('La confirmation du code PIN doit contenir 6 chiffres.');
      return;
    }

    if (pin != confirmPin) {
      _showInfo('Le code PIN et sa confirmation ne correspondent pas.');
      return;
    }

    final confirmed = await _showFinalConfirmationDialog();
    if (!confirmed) return;

    setState(() {
      _loading = true;
    });

    try {
      await _performDeleteRequest(
        typedGroupName: typedGroupName,
        pin: pin,
        confirmPin: confirmPin,
      );

      if (!mounted) return;

      _showSuccess('Le groupe a été supprimé avec succès.');
      Navigator.of(context).pop(true);
    } catch (e) {
      _showInfo(
        e.toString().replaceFirst('Exception: ', '').trim(),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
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

  Widget _dangerBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _danger.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _danger.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: _dangerSoft,
            size: 24,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Suppression définitive. Cette action retire le groupe de façon irréversible. Les membres perdront l’accès, et le groupe ne pourra plus être rouvert.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.90),
                fontSize: 11.8,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _blockingCard() {
    final reason = _blockingReason;
    if (reason == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.orange.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            color: Colors.orange,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              reason,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.88),
                fontSize: 11.6,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _textFieldTile({
    required String label,
    required TextEditingController controller,
    required String hint,
    bool obscureText = false,
    Widget? suffix,
    TextInputType keyboardType = TextInputType.text,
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
            obscureText: obscureText,
            keyboardType: keyboardType,
            enabled: enabled,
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
              focusedBorder: OutlineInputBorder(
                borderRadius: const BorderRadius.all(Radius.circular(12)),
                borderSide:
                    BorderSide(color: _dangerSoft.withValues(alpha: 0.95)),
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

  Widget _readOnlyInfoTile({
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dangerPoint({
    required IconData icon,
    required String title,
    required String subtitle,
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
              color: _danger.withValues(alpha: 0.12),
            ),
            child: Icon(
              icon,
              color: _dangerSoft,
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
        ],
      ),
    );
  }

  Widget _groupSnapshotCard() {
    final currentCycleStatusRaw = widget.group.currentCycleStatus.trim();
    final currentCycleStatus =
        currentCycleStatusRaw.isEmpty ? '-' : currentCycleStatusRaw;

    final roleRaw = (widget.group.myRole ?? '').trim();
    final roleLabel = roleRaw.isEmpty ? '-' : roleRaw;

    final campaignLocked = _campaignLocked ? 'Oui' : 'Non';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'État actuel du groupe',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          _metaLine('Groupe', widget.group.name),
          _metaLine('ID', widget.group.groupId),
          _metaLine('Mon rôle', roleLabel),
          _metaLine('Cycle courant', currentCycleStatus),
          _metaLine('Campagne verrouillée', campaignLocked),
        ],
      ),
    );
  }

  Widget _metaLine(String label, String value) {
    final safeValue = value.trim().isEmpty ? '-' : value.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.58),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              safeValue,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _checkboxDanger() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: CheckboxListTile(
        value: _acceptDanger,
        onChanged: !_canDeleteGroup
            ? null
            : (value) {
                setState(() {
                  _acceptDanger = value == true;
                });
              },
        activeColor: _danger,
        checkColor: Colors.white,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: const Text(
          'Je comprends que cette action est irréversible',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          'Après validation, le groupe sera supprimé définitivement.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.62),
            fontSize: 10.8,
            height: 1.3,
          ),
        ),
      ),
    );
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
          'Zone sensible',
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
                              Color(0xFF3A1010),
                              Color(0xFF8B1E1E),
                              Color(0xFFE53935),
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
                              'Suppression définitive du groupe. Vérifiez chaque étape avant validation.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.86),
                                fontSize: 11.4,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _dangerBanner(),
                      const SizedBox(height: 16),
                      _blockingCard(),
                      if (_blockingReason != null) const SizedBox(height: 16),
                      _groupSnapshotCard(),
                      const SizedBox(height: 16),
                      _sectionTitle(
                        'Conséquences',
                        'Avant de continuer, prenez connaissance des effets directs de cette suppression.',
                      ),
                      const SizedBox(height: 10),
                      _dangerPoint(
                        icon: Icons.group_off_rounded,
                        title: 'Accès supprimé',
                        subtitle:
                            'Les membres ne pourront plus accéder au groupe après validation.',
                      ),
                      const SizedBox(height: 10),
                      _dangerPoint(
                        icon: Icons.history_toggle_off_rounded,
                        title: 'Action irréversible',
                        subtitle:
                            'Le groupe ne pourra plus être rouvert depuis l’application.',
                      ),
                      const SizedBox(height: 10),
                      _dangerPoint(
                        icon: Icons.privacy_tip_outlined,
                        title: 'Contrôle renforcé',
                        subtitle:
                            'Le nom exact du groupe et le code PIN sont requis pour confirmer.',
                      ),
                      const SizedBox(height: 16),
                      _sectionTitle(
                        'Confirmation du nom du groupe',
                        'Saisissez exactement le nom affiché du groupe pour prouver votre intention.',
                      ),
                      const SizedBox(height: 10),
                      _readOnlyInfoTile(
                        label: 'Nom exact attendu',
                        value: _expectedGroupName,
                      ),
                      const SizedBox(height: 10),
                      _textFieldTile(
                        label: 'Saisissez le nom exact du groupe',
                        controller: _groupNameController,
                        hint: 'Ex: $_expectedGroupName',
                        enabled: _canDeleteGroup && !_loading,
                      ),
                      const SizedBox(height: 16),
                      _sectionTitle(
                        'Validation PIN',
                        'Entrez votre code PIN puis confirmez-le avant la suppression.',
                      ),
                      const SizedBox(height: 10),
                      _textFieldTile(
                        label: 'Code PIN',
                        controller: _pinController,
                        hint: '6 chiffres',
                        keyboardType: TextInputType.number,
                        obscureText: !_showPin,
                        enabled: _canDeleteGroup && !_loading,
                        suffix: IconButton(
                          onPressed: !_canDeleteGroup || _loading
                              ? null
                              : () {
                                  setState(() {
                                    _showPin = !_showPin;
                                  });
                                },
                          icon: Icon(
                            _showPin
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _textFieldTile(
                        label: 'Confirmation du code PIN',
                        controller: _confirmPinController,
                        hint: 'Retapez le code PIN',
                        keyboardType: TextInputType.number,
                        obscureText: !_showConfirmPin,
                        enabled: _canDeleteGroup && !_loading,
                        suffix: IconButton(
                          onPressed: !_canDeleteGroup || _loading
                              ? null
                              : () {
                                  setState(() {
                                    _showConfirmPin = !_showConfirmPin;
                                  });
                                },
                          icon: Icon(
                            _showConfirmPin
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _checkboxDanger(),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: (_loading || !_canDeleteGroup)
                              ? null
                              : _deleteGroup,
                          icon: _loading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.delete_forever_rounded,
                                  size: 18,
                                ),
                          label: Text(
                            _loading
                                ? 'Suppression...'
                                : 'Supprimer définitivement le groupe',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _danger,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                Colors.white.withValues(alpha: 0.12),
                            disabledForegroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size.fromHeight(50),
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
