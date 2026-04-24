import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/features/profile/kyc/kyc_start_screen.dart';

import '../providers/group_create_provider.dart';

class GroupCreatePage extends ConsumerStatefulWidget {
  const GroupCreatePage({super.key});

  @override
  ConsumerState<GroupCreatePage> createState() => _GroupCreatePageState();
}

class _GroupCreatePageState extends ConsumerState<GroupCreatePage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _descriptionCtrl;
  late final TextEditingController _maxMembersCtrl;
  late final TextEditingController _contributionAmountCtrl;
  late final TextEditingController _payoutAmountCtrl;

  @override
  void initState() {
    super.initState();
    final state = ref.read(groupCreateProvider);

    _nameCtrl = TextEditingController(text: state.name);
    _descriptionCtrl = TextEditingController(text: state.description);
    _maxMembersCtrl = TextEditingController(text: state.maxMembers);
    _contributionAmountCtrl =
        TextEditingController(text: state.contributionAmount);
    _payoutAmountCtrl = TextEditingController(text: state.payoutAmount);

    _nameCtrl.addListener(() {
      ref.read(groupCreateProvider.notifier).setName(_nameCtrl.text);
    });
    _descriptionCtrl.addListener(() {
      ref
          .read(groupCreateProvider.notifier)
          .setDescription(_descriptionCtrl.text);
    });
    _maxMembersCtrl.addListener(() {
      ref
          .read(groupCreateProvider.notifier)
          .setMaxMembers(_maxMembersCtrl.text);
    });
    _contributionAmountCtrl.addListener(() {
      ref
          .read(groupCreateProvider.notifier)
          .setContributionAmount(_contributionAmountCtrl.text);
    });
    _payoutAmountCtrl.addListener(() {
      ref
          .read(groupCreateProvider.notifier)
          .setPayoutAmount(_payoutAmountCtrl.text);
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descriptionCtrl.dispose();
    _maxMembersCtrl.dispose();
    _contributionAmountCtrl.dispose();
    _payoutAmountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPayoutDate() async {
    final notifier = ref.read(groupCreateProvider.notifier);
    final state = ref.read(groupCreateProvider);

    final now = DateTime.now();
    final initialDate = state.payoutDate ?? now.add(const Duration(days: 7));

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 3650)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked == null || !mounted) return;

    notifier.setPayoutDate(
      DateTime(
        picked.year,
        picked.month,
        picked.day,
        12,
        0,
        0,
      ),
    );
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
                        'Veuillez effectuer votre vérification KYC afin de pouvoir créer un groupe.',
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

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    final notifier = ref.read(groupCreateProvider.notifier);
    final state = ref.read(groupCreateProvider);

    if (state.payoutDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez choisir une date de décaissement'),
        ),
      );
      return;
    }

    try {
      final createdGroup = await notifier.submit();

      if (!mounted) return;

      final groupNameFromApi = createdGroup['name']?.toString().trim() ?? '';
      final groupName =
          groupNameFromApi.isNotEmpty ? groupNameFromApi : state.name.trim();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Groupe "$groupName" créé avec succès'),
        ),
      );

      Navigator.pop<Map<String, dynamic>>(context, createdGroup);
    } catch (e) {
      if (!mounted) return;

      if (notifier.isKycError(e)) {
        await _showKycRequiredSheet();
        return;
      }

      final message = notifier.cleanError(e);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: $message'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(groupCreateProvider);
    final notifier = ref.read(groupCreateProvider.notifier);

    const bg = Color(0xFF0F0F12);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('Créer un groupe'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
            children: [
              const _CreateHeroCard(),
              const SizedBox(height: 12),
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionHeader(
                      title: 'Informations générales',
                      subtitle:
                          'Définissez l’identité et la structure du groupe.',
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: state.groupType,
                      decoration: const InputDecoration(
                        labelText: 'Type de groupe',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'TONTINE',
                          child: Text('Tontine'),
                        ),
                        DropdownMenuItem(
                          value: 'COLLECTIVE',
                          child: Text('Collectif'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        notifier.setGroupType(value);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Nom du groupe',
                        hintText: 'Ex: Tontine Quartier Agla',
                      ),
                      validator: (value) =>
                          notifier.requiredText(value, label: 'Nom du groupe'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descriptionCtrl,
                      minLines: 2,
                      maxLines: 3,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText:
                            'Décrivez brièvement l’objectif ou les règles du groupe',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionHeader(
                      title: 'Paramètres financiers',
                      subtitle: 'Fixez les montants et la taille du groupe.',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _maxMembersCtrl,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Nombre maximum de membres',
                      ),
                      validator: notifier.maxMembersValidator,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _contributionAmountCtrl,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Montant de contribution (FCFA)',
                      ),
                      validator: (value) => notifier.positiveIntValidator(
                        value,
                        label: 'Montant de contribution',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _payoutAmountCtrl,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Montant à décaisser par cycle (FCFA)',
                      ),
                      validator: (value) => notifier.positiveIntValidator(
                        value,
                        label: 'Montant par cycle',
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: _pickPayoutDate,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1C1C1E),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_rounded,
                              color: Colors.white70,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                notifier.formatDate(state.payoutDate),
                                style: TextStyle(
                                  color: state.payoutDate == null
                                      ? Colors.white54
                                      : Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Colors.white54,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const _HintsCard(),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: state.submitting ? null : _submit,
                  child: state.submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Créer le groupe',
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
    );
  }
}

class _CreateHeroCard extends StatelessWidget {
  const _CreateHeroCard();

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
              Icons.groups_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Nouveau groupe DistribPay',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Configurez votre groupe, ses membres et ses montants avant la mise en service.',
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

class _HintsCard extends StatelessWidget {
  const _HintsCard();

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
            'Conseils',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 10),
          _HintLine(text: 'Choisissez un nom clair et identifiable.'),
          SizedBox(height: 7),
          _HintLine(
            text: 'Définissez un montant cohérent avec le nombre de membres.',
          ),
          SizedBox(height: 7),
          _HintLine(
            text: 'Sélectionnez une date future pour le payout initial.',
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
