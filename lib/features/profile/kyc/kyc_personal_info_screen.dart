import 'package:flutter/material.dart';
import 'kyc_start_screen.dart';
import 'kyc_document_screen.dart';

class KycPersonalInfoScreen extends StatefulWidget {
  final KycDraft draft;
  const KycPersonalInfoScreen({super.key, required this.draft});

  @override
  State<KycPersonalInfoScreen> createState() => _KycPersonalInfoScreenState();
}

class _KycPersonalInfoScreenState extends State<KycPersonalInfoScreen> {
  late final TextEditingController _name;
  late final TextEditingController _birth;
  late final TextEditingController _nationality;
  late final TextEditingController _address;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.draft.fullName);
    _birth = TextEditingController(text: widget.draft.birthDate);
    _nationality = TextEditingController(text: widget.draft.nationality);
    _address = TextEditingController(text: widget.draft.address);

    _name.addListener(_refresh);
    _birth.addListener(_refresh);
    _nationality.addListener(_refresh);
    _address.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _name.removeListener(_refresh);
    _birth.removeListener(_refresh);
    _nationality.removeListener(_refresh);
    _address.removeListener(_refresh);

    _name.dispose();
    _birth.dispose();
    _nationality.dispose();
    _address.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      _birth.text.trim().isNotEmpty &&
      _nationality.text.trim().isNotEmpty &&
      _address.text.trim().isNotEmpty;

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
          "KYC • Infos personnelles",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16.2,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
        children: [
          const _StepHeroCard(
            title: "Informations personnelles",
            subtitle: "Renseigne les informations d’identité du titulaire",
            progress: 0.25,
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 8),
          const _StepHeader(
            title: "Étape 1 / 4",
            subtitle: "Renseigne tes informations personnelles",
          ),
          const SizedBox(height: 8),
          _Field(
            label: "Nom & Prénoms",
            hint: "Ex: Béssan Laurent Tossa",
            controller: _name,
          ),
          const SizedBox(height: 7),
          _Field(
            label: "Date de naissance",
            hint: "Ex: 12/08/1997",
            controller: _birth,
            keyboardType: TextInputType.datetime,
          ),
          const SizedBox(height: 7),
          _Field(
            label: "Nationalité",
            hint: "Ex: Béninoise",
            controller: _nationality,
          ),
          const SizedBox(height: 7),
          _Field(
            label: "Adresse (Ville / Quartier)",
            hint: "Ex: Cotonou, Agla",
            controller: _address,
          ),
          const SizedBox(height: 8),
          _ChecklistCard(
            title: "Progression",
            items: [
              _ChecklistItem(
                title: "Nom et prénoms renseignés",
                done: _name.text.trim().isNotEmpty,
              ),
              _ChecklistItem(
                title: "Date de naissance renseignée",
                done: _birth.text.trim().isNotEmpty,
              ),
              _ChecklistItem(
                title: "Nationalité renseignée",
                done: _nationality.text.trim().isNotEmpty,
              ),
              _ChecklistItem(
                title: "Adresse renseignée",
                done: _address.text.trim().isNotEmpty,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 47,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5EA2FF),
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    const Color(0xFF5EA2FF).withValues(alpha: 0.30),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _valid
                  ? () {
                      final next = widget.draft.copyWith(
                        fullName: _name.text.trim(),
                        birthDate: _birth.text.trim(),
                        nationality: _nationality.text.trim(),
                        address: _address.text.trim(),
                      );

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => KycDocumentScreen(draft: next),
                        ),
                      );
                    }
                  : null,
              child: const Text(
                "Continuer",
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepHeroCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final double progress;
  final IconData icon;

  const _StepHeroCard({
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
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.84),
                      fontSize: 10.8,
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
                      valueColor:
                          const AlwaysStoppedAnimation(Color(0xFF8FC2FF)),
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
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF8FC2FF)),
                  ),
                ),
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  child: Icon(icon, color: Colors.white, size: 21),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const _StepHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1E2A3D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.6,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 11.0,
              fontWeight: FontWeight.w600,
              height: 1.24,
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  const _Field({
    required this.label,
    this.hint,
    required this.controller,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.76),
            fontSize: 11.1,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 12.6,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.32),
              fontSize: 11.8,
            ),
            filled: true,
            fillColor: const Color(0xFF111827),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0xFF1E2A3D)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: Color(0xFF1E2A3D)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: Color(0xFF5EA2FF),
                width: 1.1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChecklistItem {
  final String title;
  final bool done;

  const _ChecklistItem({
    required this.title,
    required this.done,
  });
}

class _ChecklistCard extends StatelessWidget {
  final String title;
  final List<_ChecklistItem> items;

  const _ChecklistCard({
    required this.title,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12.6,
            ),
          ),
          const SizedBox(height: 6),
          ...items.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  Icon(
                    e.done
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: e.done
                        ? const Color(0xFF5EA2FF)
                        : const Color(0xFF4A556B),
                    size: 15,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      e.title,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 10.9,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
