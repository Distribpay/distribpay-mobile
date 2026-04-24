import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'kyc_selfie_screen.dart';
import 'kyc_start_screen.dart';

class KycDocumentScreen extends StatefulWidget {
  final KycDraft draft;
  const KycDocumentScreen({super.key, required this.draft});

  @override
  State<KycDocumentScreen> createState() => _KycDocumentScreenState();
}

class _KycDocumentScreenState extends State<KycDocumentScreen> {
  static const _docTypes = <String>[
    'CPI',
    'Carte d’identité biométrique',
    'CNI',
    'Passeport',
    'Permis',
  ];

  String? _selectedDocType;
  late final TextEditingController _docNumber;

  String? _frontPath;
  String? _backPath;

  @override
  void initState() {
    super.initState();

    _selectedDocType = (widget.draft.docType?.trim().isNotEmpty == true)
        ? widget.draft.docType!.trim()
        : null;

    _docNumber = TextEditingController(text: widget.draft.docNumber);
    _frontPath = widget.draft.docFrontPath;
    _backPath = widget.draft.docBackPath;

    _docNumber.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _docNumber.removeListener(_refresh);
    _docNumber.dispose();
    super.dispose();
  }

  bool get _valid {
    final typeOk = (_selectedDocType ?? '').trim().isNotEmpty;
    final numOk = _docNumber.text.trim().length >= 4;
    final frontOk = _hasRealFile(_frontPath);
    final backOk = _hasRealFile(_backPath);
    return typeOk && numOk && frontOk && backOk;
  }

  bool _hasRealFile(String? path) {
    if (path == null || path.trim().isEmpty) return false;
    return File(path).existsSync();
  }

  Future<void> _pickFront() async {
    final path = await _pickImageFile();
    if (path == null) return;

    setState(() => _frontPath = path);
    _toast("Recto importé ✅");
  }

  Future<void> _pickBack() async {
    final path = await _pickImageFile();
    if (path == null) return;

    setState(() => _backPath = path);
    _toast("Verso importé ✅");
  }

  Future<String?> _pickImageFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowMultiple: false,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      );

      if (result == null || result.files.isEmpty) return null;

      final file = result.files.first;
      final path = file.path?.trim();

      if (path == null || path.isEmpty) {
        _toast("Impossible de lire ce fichier.");
        return null;
      }

      final lower = path.toLowerCase();
      final ok = lower.endsWith('.jpg') ||
          lower.endsWith('.jpeg') ||
          lower.endsWith('.png') ||
          lower.endsWith('.webp');

      if (!ok) {
        _toast("Type de fichier non supporté (jpeg/png/webp uniquement)");
        return null;
      }

      return path;
    } catch (_) {
      _toast("Impossible de sélectionner le fichier.");
      return null;
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  void _next() {
    if (!_valid) return;

    final next = widget.draft.copyWith(
      docType: _selectedDocType!.trim(),
      docNumber: _docNumber.text.trim(),
      docFrontPath: _frontPath,
      docBackPath: _backPath,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => KycSelfieScreen(draft: next),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final frontDone = _hasRealFile(_frontPath);
    final backDone = _hasRealFile(_backPath);

    const bg = Color(0xFF0A0F1E);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        title: const Text(
          "KYC • Pièce d’identité",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16.6,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
        children: [
          const _BlueProgressHero(
            title: "Pièce d’identité",
            subtitle: "Ajoute ton document officiel",
            progress: 0.50,
            icon: Icons.badge_rounded,
          ),
          const SizedBox(height: 10),
          _DocTypePicker(
            value: _selectedDocType,
            items: _docTypes,
            onChanged: (v) => setState(() => _selectedDocType = v),
          ),
          const SizedBox(height: 10),
          _Field(
            label: "Numéro du document",
            hint: "Ex: 1234 5678 9012",
            controller: _docNumber,
            keyboardType: TextInputType.text,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _UploadCard(
                  title: "Recto",
                  subtitle: frontDone ? "Ajouté" : "Importer",
                  isDone: frontDone,
                  onTap: _pickFront,
                  icon: Icons.document_scanner_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _UploadCard(
                  title: "Verso",
                  subtitle: backDone ? "Ajouté" : "Importer",
                  isDone: backDone,
                  onTap: _pickBack,
                  icon: Icons.document_scanner_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _ChecklistCard(
            title: "Progression",
            items: [
              _ChecklistItem(
                title: "Document sélectionné",
                done: (_selectedDocType ?? '').trim().isNotEmpty,
              ),
              _ChecklistItem(
                title: "Numéro saisi",
                done: _docNumber.text.trim().length >= 4,
              ),
              _ChecklistItem(
                title: "Recto importé",
                done: frontDone,
              ),
              _ChecklistItem(
                title: "Verso importé",
                done: backDone,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5EA2FF),
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    const Color(0xFF5EA2FF).withValues(alpha: 0.30),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _valid ? _next : null,
              child: const Text(
                "Continuer",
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
}

class _BlueProgressHero extends StatelessWidget {
  final String title;
  final String subtitle;
  final double progress;
  final IconData icon;

  const _BlueProgressHero({
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.icon,
  });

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
            Color(0xFF0F1830),
            Color(0xFF162544),
            Color(0xFF1B335A),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 84),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.4,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.84),
                      fontSize: 11.5,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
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
                    value: progress,
                    strokeWidth: 5,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF8FC2FF)),
                  ),
                ),
                Container(
                  height: 50,
                  width: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DocTypePicker extends StatelessWidget {
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _DocTypePicker({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1E2A3D)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: const Color(0xFF111827),
          hint: Text(
            "Choisir un document",
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 12.4,
            ),
          ),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          items: items
              .map(
                (e) => DropdownMenuItem<String>(
                  value: e,
                  child: Text(
                    e,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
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
            fontSize: 11.8,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13.2,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.32),
              fontSize: 12.2,
            ),
            filled: true,
            fillColor: const Color(0xFF111827),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF1E2A3D)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF1E2A3D)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Color(0xFF5EA2FF),
                width: 1.15,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _UploadCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isDone;
  final VoidCallback onTap;
  final IconData icon;

  const _UploadCard({
    required this.title,
    required this.subtitle,
    required this.isDone,
    required this.onTap,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        height: 104,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDone ? const Color(0xFF5EA2FF) : const Color(0xFF1E2A3D),
            width: 1.1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isDone ? Icons.check_circle_rounded : icon,
              color: isDone ? const Color(0xFF5EA2FF) : Colors.white70,
              size: 22,
            ),
            const SizedBox(height: 7),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12.8,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.60),
                fontWeight: FontWeight.w600,
                fontSize: 10.8,
              ),
            ),
          ],
        ),
      ),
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
              fontWeight: FontWeight.w800,
              fontSize: 13.2,
            ),
          ),
          const SizedBox(height: 7),
          ...items.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    e.done
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: e.done
                        ? const Color(0xFF5EA2FF)
                        : const Color(0xFF4A556B),
                    size: 16,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      e.title,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 11.6,
                        fontWeight: FontWeight.w600,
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
