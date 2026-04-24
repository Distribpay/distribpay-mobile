import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'kyc_review_submit_screen.dart';
import 'kyc_start_screen.dart';

class KycSelfieScreen extends StatefulWidget {
  final KycDraft draft;
  const KycSelfieScreen({super.key, required this.draft});

  @override
  State<KycSelfieScreen> createState() => _KycSelfieScreenState();
}

class _KycSelfieScreenState extends State<KycSelfieScreen> {
  String? _selfiePath;

  @override
  void initState() {
    super.initState();
    _selfiePath = widget.draft.selfiePath;
  }

  bool get _valid => _hasRealFile(_selfiePath);

  bool _hasRealFile(String? path) {
    if (path == null || path.trim().isEmpty) return false;
    return File(path).existsSync();
  }

  Future<void> _takeSelfiePlaceholder() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowMultiple: false,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      );

      if (result == null || result.files.isEmpty) return;

      final path = result.files.first.path?.trim();
      if (path == null || path.isEmpty) {
        _toast("Impossible de lire ce fichier.");
        return;
      }

      final lower = path.toLowerCase();
      final ok = lower.endsWith('.jpg') ||
          lower.endsWith('.jpeg') ||
          lower.endsWith('.png') ||
          lower.endsWith('.webp');

      if (!ok) {
        _toast("Type de fichier non supporté (jpeg/png/webp uniquement)");
        return;
      }

      setState(() => _selfiePath = path);
      _toast("Selfie importé ✅");
    } catch (_) {
      _toast("Impossible de sélectionner le selfie.");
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
      selfiePath: _selfiePath,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => KycReviewSubmitScreen(draft: next),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final done = _hasRealFile(_selfiePath);

    const bg = Color(0xFF0A0F1E);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        title: const Text(
          "KYC • Selfie",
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
            title: "Selfie",
            subtitle: "Vérifie ton identité avec un selfie clair",
            progress: 0.75,
            icon: Icons.camera_alt_rounded,
          ),
          const SizedBox(height: 10),
          _ProgressRow(done: done),
          const SizedBox(height: 10),
          _SelfieCard(
            isDone: done,
            onTap: _takeSelfiePlaceholder,
          ),
          const SizedBox(height: 10),
          const _TipsCard(
            items: [
              "Fond propre et bien éclairé",
              "Visage bien visible et centré",
              "Pas de filtre ni d’ombre forte",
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

class _ProgressRow extends StatelessWidget {
  final bool done;

  const _ProgressRow({required this.done});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E2A3D)),
      ),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            color: done ? const Color(0xFF5EA2FF) : const Color(0xFF4A556B),
            size: 18,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              done
                  ? "Selfie ajouté avec succès"
                  : "Ajoute un selfie propre pour continuer",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.6,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelfieCard extends StatelessWidget {
  final bool isDone;
  final VoidCallback onTap;

  const _SelfieCard({required this.isDone, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDone ? const Color(0xFF5EA2FF) : const Color(0xFF1E2A3D),
            width: 1.1,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDone ? Icons.check_circle_rounded : Icons.camera_alt_rounded,
                color: isDone ? const Color(0xFF5EA2FF) : Colors.white70,
                size: 34,
              ),
              const SizedBox(height: 10),
              Text(
                isDone ? "Selfie ajouté" : "Importer un selfie",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isDone
                    ? "Tu peux reprendre si nécessaire"
                    : "Appuie pour choisir une image",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.60),
                  fontWeight: FontWeight.w600,
                  fontSize: 11.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipsCard extends StatelessWidget {
  final List<String> items;
  const _TipsCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1724),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E2A3D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Conseils",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 7),
          ...items.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  const Icon(
                    Icons.check,
                    color: Color(0xFF8FC2FF),
                    size: 15,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      e,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.70),
                        fontWeight: FontWeight.w600,
                        fontSize: 11.5,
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
