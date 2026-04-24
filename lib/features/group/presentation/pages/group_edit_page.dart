import 'package:flutter/material.dart';

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/api/api_exception.dart';
import 'package:distribpay/shared/widgets/app_loader.dart';

import '../../data/models/group_model.dart';

class GroupEditPage extends StatefulWidget {
  final String token;
  final GroupModel group;

  const GroupEditPage({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  State<GroupEditPage> createState() => _GroupEditPageState();
}

class _GroupEditPageState extends State<GroupEditPage> {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _notesController;
  late final TextEditingController _summaryController;
  late final TextEditingController _rulesController;
  late final TextEditingController _maxMembersController;

  late String _joinMode;
  late bool _linkActive;
  late bool _autoCloseWhenFull;
  late int _minApprovals;
  late int _otpValidityMinutes;

  bool _loadingDefaults = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: _safeText(widget.group.name));
    _descriptionController = TextEditingController(
      text: _safeNullableText(widget.group.description),
    );
    _notesController = TextEditingController();
    _summaryController = TextEditingController();
    _rulesController = TextEditingController();
    _maxMembersController = TextEditingController();

    _joinMode = 'LINK_ONLY';
    _linkActive = true;
    _autoCloseWhenFull = true;
    _minApprovals = 3;
    _otpValidityMinutes = 10;

    _loadCurrentGroupDetails();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    _summaryController.dispose();
    _rulesController.dispose();
    _maxMembersController.dispose();
    super.dispose();
  }

  String _safeText(String? value, {String fallback = ''}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _safeNullableText(String? value, {String fallback = ''}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _cleanError(Object error) {
    if (error is ApiException) {
      final code = (error.code ?? '').trim().toUpperCase();
      final message = error.message.trim();

      switch (code) {
        case 'UNAUTHENTICATED':
          return 'Votre session a expiré. Veuillez vous reconnecter.';
        case 'FORBIDDEN':
          return 'Vous n’êtes pas autorisé à modifier ce groupe.';
        case 'GROUP_NOT_FOUND':
          return 'Groupe introuvable.';
        case 'INVALID_MAX_MEMBERS':
          return message.isNotEmpty
              ? message
              : 'Le nombre maximum de membres est invalide.';
        case 'GROUP_VALIDATION_FAILED':
          return message.isNotEmpty ? message : 'Validation du groupe échouée.';
        case 'GROUP_UPDATE_FAILED':
          return 'Impossible de modifier le groupe.';
      }

      if (message.isNotEmpty) return message;
    }

    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    if (raw == 'SESSION_EXPIRED') {
      return 'Votre session a expiré. Veuillez vous reconnecter.';
    }

    return raw.isEmpty ? 'Une erreur est survenue.' : raw;
  }

  Future<void> _loadCurrentGroupDetails() async {
    try {
      final data = await ApiClient.get(
        '/groups/${widget.group.groupId}',
        token: widget.token,
      );

      final rawGroup = data['group'];
      final groupMap = rawGroup is Map<String, dynamic>
          ? rawGroup
          : Map<String, dynamic>.from(rawGroup is Map ? rawGroup : {});

      final rawInvite = groupMap['invite'];
      final invite = rawInvite is Map<String, dynamic>
          ? rawInvite
          : Map<String, dynamic>.from(rawInvite is Map ? rawInvite : {});

      final rawSecurity = groupMap['security'];
      final security = rawSecurity is Map<String, dynamic>
          ? rawSecurity
          : Map<String, dynamic>.from(rawSecurity is Map ? rawSecurity : {});

      final rawRules = groupMap['rules'];
      final rules = rawRules is Map<String, dynamic>
          ? rawRules
          : Map<String, dynamic>.from(rawRules is Map ? rawRules : {});

      final rawLimits = groupMap['limits'];
      final limits = rawLimits is Map<String, dynamic>
          ? rawLimits
          : Map<String, dynamic>.from(rawLimits is Map ? rawLimits : {});

      if (!mounted) return;

      setState(() {
        _nameController.text = _safeText(
          groupMap['name']?.toString(),
          fallback: widget.group.name,
        );

        _descriptionController.text = _safeNullableText(
          groupMap['description']?.toString(),
          fallback: widget.group.description ?? '',
        );

        _notesController.text = _safeNullableText(
          groupMap['notes']?.toString(),
          fallback: '',
        );

        _summaryController.text = _safeNullableText(
          rules['summary']?.toString(),
          fallback: '',
        );

        _rulesController.text = _safeNullableText(
          rules['rulesText']?.toString(),
          fallback: '',
        );

        _joinMode = _safeText(
          invite['joinMode']?.toString(),
          fallback: 'LINK_ONLY',
        );

        _linkActive = invite['linkActive'] == true;
        _autoCloseWhenFull = invite['autoCloseWhenFull'] != false;

        final minApprovals = int.tryParse('${security['minApprovals'] ?? 3}');
        _minApprovals = minApprovals == null || minApprovals < 1
            ? 3
            : minApprovals.clamp(1, 5);

        final otpMinutes =
            int.tryParse('${security['otpValidityMinutes'] ?? 10}');
        _otpValidityMinutes =
            otpMinutes == null || otpMinutes < 1 ? 10 : otpMinutes.clamp(5, 30);

        _maxMembersController.text =
            '${limits['maxMembers'] ?? widget.group.maxMembers ?? 2}';

        _loadingDefaults = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loadingDefaults = false;
      });
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      final maxMembersRaw = _maxMembersController.text.trim();
      final maxMembers = int.tryParse(maxMembersRaw);

      if (maxMembers == null || maxMembers < 2 || maxMembers > 500) {
        throw Exception(
          'Le nombre maximal de membres doit être compris entre 2 et 500.',
        );
      }

      final payload = <String, dynamic>{
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'notes': _notesController.text.trim(),
        'maxMembers': maxMembers,
        'invite': {
          'joinMode': _joinMode,
          'linkActive': _linkActive,
          'autoCloseWhenFull': _autoCloseWhenFull,
        },
        'security': {
          'minApprovals': _minApprovals,
          'otpValidityMinutes': _otpValidityMinutes,
        },
        'rules': {
          'summary': _summaryController.text.trim(),
          'rulesText': _rulesController.text.trim(),
        },
      };

      debugPrint('PATCH GROUP PAYLOAD = $payload');

      final data = await ApiClient.patch(
        '/groups/${widget.group.groupId}',
        token: widget.token,
        body: payload,
      );

      final updatedGroupJson = data['group'] is Map<String, dynamic>
          ? data['group'] as Map<String, dynamic>
          : Map<String, dynamic>.from(data);

      final updatedGroup = GroupModel.fromJson(updatedGroupJson);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Groupe modifié avec succès.'),
        ),
      );

      Navigator.of(context).pop(updatedGroup);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_cleanError(e)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.78),
      ),
      hintStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.34),
      ),
      filled: true,
      fillColor: const Color(0xFF131C26),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: Color(0xFF4A7BFF),
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: Color(0xFFE53935),
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: Color(0xFFE53935),
        ),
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
            fontSize: 14.6,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.64),
            fontSize: 11.2,
            height: 1.3,
          ),
        ),
      ],
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = _loadingDefaults || _saving;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'Modifier le groupe',
          style: TextStyle(
            fontSize: 17.2,
            fontWeight: FontWeight.w800,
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
          child: busy
              ? const AppLoader()
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    children: [
                      _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle(
                              'Informations générales',
                              'Mettez à jour le nom, la description et quelques paramètres de base.',
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _nameController,
                              style: const TextStyle(color: Colors.white),
                              decoration: _inputDecoration(
                                'Nom du groupe',
                                hint: 'Ex: Tontine Agla Premium',
                              ),
                              validator: (value) {
                                final v = value?.trim() ?? '';
                                if (v.isEmpty) {
                                  return 'Le nom du groupe est requis.';
                                }
                                if (v.length < 3) {
                                  return 'Le nom doit contenir au moins 3 caractères.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _descriptionController,
                              style: const TextStyle(color: Colors.white),
                              minLines: 2,
                              maxLines: 3,
                              decoration: _inputDecoration(
                                'Description',
                                hint: 'Décris brièvement le groupe',
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _notesController,
                              style: const TextStyle(color: Colors.white),
                              minLines: 2,
                              maxLines: 3,
                              decoration: _inputDecoration(
                                'Notes internes',
                                hint: 'Notes administratives',
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _maxMembersController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: Colors.white),
                              decoration: _inputDecoration(
                                'Nombre maximal de membres',
                                hint: 'Ex: 2',
                              ),
                              validator: (value) {
                                final raw = value?.trim() ?? '';
                                if (raw.isEmpty) {
                                  return 'Le nombre maximal de membres est requis.';
                                }

                                final parsed = int.tryParse(raw);
                                if (parsed == null) {
                                  return 'Entrez un nombre valide.';
                                }

                                if (parsed < 2) {
                                  return 'Le minimum est 2 membres.';
                                }

                                if (parsed > 500) {
                                  return 'Le maximum autorisé est 500 membres.';
                                }

                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle(
                              'Invitation',
                              'Réglez le mode d’adhésion et l’état du lien du groupe.',
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              initialValue: _joinMode,
                              dropdownColor: const Color(0xFF131C26),
                              style: const TextStyle(color: Colors.white),
                              decoration: _inputDecoration('Mode d’adhésion'),
                              items: const [
                                DropdownMenuItem(
                                  value: 'LINK_ONLY',
                                  child: Text('Par lien'),
                                ),
                                DropdownMenuItem(
                                  value: 'INVITE_ONLY',
                                  child: Text('Sur invitation'),
                                ),
                                DropdownMenuItem(
                                  value: 'CLOSED',
                                  child: Text('Fermé'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() => _joinMode = value);
                              },
                            ),
                            const SizedBox(height: 10),
                            SwitchListTile(
                              value: _linkActive,
                              onChanged: (value) {
                                setState(() => _linkActive = value);
                              },
                              contentPadding: EdgeInsets.zero,
                              activeThumbColor: const Color(0xFF4A7BFF),
                              title: const Text(
                                'Lien actif',
                                style: TextStyle(color: Colors.white),
                              ),
                              subtitle: Text(
                                'Autoriser le lien d’adhésion à fonctionner.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.62),
                                  fontSize: 11.2,
                                ),
                              ),
                            ),
                            SwitchListTile(
                              value: _autoCloseWhenFull,
                              onChanged: (value) {
                                setState(() => _autoCloseWhenFull = value);
                              },
                              contentPadding: EdgeInsets.zero,
                              activeThumbColor: const Color(0xFF4A7BFF),
                              title: const Text(
                                'Fermeture automatique si complet',
                                style: TextStyle(color: Colors.white),
                              ),
                              subtitle: Text(
                                'Désactive automatiquement le lien quand le groupe est plein.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.62),
                                  fontSize: 11.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle(
                              'Sécurité',
                              'Ajustez les validations minimales et la durée OTP.',
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<int>(
                              initialValue: _minApprovals,
                              dropdownColor: const Color(0xFF131C26),
                              style: const TextStyle(color: Colors.white),
                              decoration: _inputDecoration(
                                'Nombre minimum d’approbations',
                              ),
                              items: const [1, 2, 3, 4, 5]
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text('$e'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() => _minApprovals = value);
                              },
                            ),
                            DropdownButtonFormField<int>(
                              initialValue: _minApprovals,
                              dropdownColor: const Color(0xFF131C26),
                              style: const TextStyle(color: Colors.white),
                              decoration: _inputDecoration(
                                'Nombre minimum d’approbations',
                              ),
                              items: const [1, 2, 3, 4, 5]
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text('$e'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() => _minApprovals = value);
                              },
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<int>(
                              initialValue: _otpValidityMinutes,
                              dropdownColor: const Color(0xFF131C26),
                              style: const TextStyle(color: Colors.white),
                              decoration: _inputDecoration(
                                'Validité OTP (minutes)',
                              ),
                              items: const [5, 10, 15, 20, 30]
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text('$e min'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() => _otpValidityMinutes = value);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle(
                              'Règles du groupe',
                              'Mettez à jour le résumé et les règles affichées aux membres.',
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _summaryController,
                              style: const TextStyle(color: Colors.white),
                              minLines: 2,
                              maxLines: 3,
                              decoration: _inputDecoration(
                                'Résumé',
                                hint: 'Résumé court des règles',
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _rulesController,
                              style: const TextStyle(color: Colors.white),
                              minLines: 4,
                              maxLines: 6,
                              decoration: _inputDecoration(
                                'Texte des règles',
                                hint: 'Règles internes du groupe',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4A7BFF),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Enregistrer les modifications',
                            style: TextStyle(
                              fontSize: 13.2,
                              fontWeight: FontWeight.w800,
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
