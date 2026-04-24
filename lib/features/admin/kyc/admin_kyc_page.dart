import 'package:flutter/material.dart';

import 'admin_kyc_api_service.dart';

class AdminKycPage extends StatefulWidget {
  const AdminKycPage({super.key});

  @override
  State<AdminKycPage> createState() => _AdminKycPageState();
}

class _AdminKycPageState extends State<AdminKycPage> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final items = await AdminKycApiService.fetchPendingKyc();
      if (!mounted) return;

      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = AdminKycApiService.cleanError(e);
      });
    }
  }

  Future<void> _approve(String userId, String fullName) async {
    if (_busy) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Approuver le KYC'),
        content: Text('Confirmer la validation du dossier de "$fullName" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Approuver'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _busy = true);

    try {
      await AdminKycApiService.approveKyc(userId);

      if (!mounted) return;
      _toast('KYC approuvé avec succès.');
      await _load();
    } catch (e) {
      if (!mounted) return;
      _toast(AdminKycApiService.cleanError(e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _reject(String userId, String fullName) async {
    if (_busy) return;

    final controller = TextEditingController();

    final reason = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Rejeter le KYC'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Indique le motif de rejet pour "$fullName".'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Motif du rejet',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Rejeter'),
          ),
        ],
      ),
    );

    if (reason == null) return;
    if (reason.trim().isEmpty) {
      _toast('Le motif de rejet est requis.');
      return;
    }

    setState(() => _busy = true);

    try {
      await AdminKycApiService.rejectKyc(
        userId: userId,
        reason: reason,
      );

      if (!mounted) return;
      _toast('KYC rejeté avec succès.');
      await _load();
    } catch (e) {
      if (!mounted) return;
      _toast(AdminKycApiService.cleanError(e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _toast(String msg) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  String _value(dynamic v, {String fallback = '-'}) {
    final s = (v ?? '').toString().trim();
    return s.isEmpty ? fallback : s;
  }

  String _docTypeLabel(String value) {
    switch (value.trim().toUpperCase()) {
      case 'CIB':
        return 'Carte biométrique';
      case 'CNI':
        return 'CNI';
      case 'CPI':
        return 'CPI';
      case 'PASSPORT':
        return 'Passeport';
      case 'PERMIS':
        return 'Permis';
      default:
        return value.trim().isEmpty ? '-' : value.trim();
    }
  }

  Widget _buildImagePreview(String? url, String label) {
    final value = _value(url, fallback: '');
    if (value.isEmpty || value == '-') {
      return Container(
        height: 90,
        decoration: BoxDecoration(
          color: const Color(0xFF17181C),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        alignment: Alignment.center,
        child: Text(
          '$label indisponible',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 11.5,
          ),
        ),
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _openImage(value, label),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 90,
          color: const Color(0xFF17181C),
          child: Image.network(
            value,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) {
              return Center(
                child: Text(
                  'Image non chargeable',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.60),
                    fontSize: 11.5,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openImage(String url, String label) async {
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF101114),
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Impossible de charger cette image.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Fermer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0F0F12);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('Admin • KYC en attente'),
        actions: [
          IconButton(
            onPressed: _loading || _busy ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 180),
                            Center(
                              child: Text(
                                'Aucun dossier KYC en attente.',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
                          itemCount: _items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, index) {
                            final item = _items[index];
                            final userId = _value(item['userId'], fallback: '');
                            final fullName = _value(
                              item['full_name'],
                              fallback: 'Utilisateur',
                            );
                            final contact = _value(item['contact']);
                            final status = _value(item['status']);
                            final kyc =
                                Map<String, dynamic>.from(item['kyc'] ?? {});
                            final docType =
                                _docTypeLabel(_value(kyc['doc_type']));
                            final docNumber = _value(kyc['doc_number']);
                            final submittedAt = _value(kyc['submittedAt']);
                            final docFrontUrl =
                                _value(kyc['doc_front_url'], fallback: '');
                            final docBackUrl =
                                _value(kyc['doc_back_url'], fallback: '');
                            final selfieUrl =
                                _value(kyc['selfie_url'], fallback: '');

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFF17181C),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.07),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          fullName,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFB020)
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          status.toUpperCase(),
                                          style: const TextStyle(
                                            color: Color(0xFFFFB020),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  _InfoLine(label: 'User ID', value: userId),
                                  const SizedBox(height: 6),
                                  _InfoLine(label: 'Contact', value: contact),
                                  const SizedBox(height: 6),
                                  _InfoLine(label: 'Document', value: docType),
                                  const SizedBox(height: 6),
                                  _InfoLine(label: 'Numéro', value: docNumber),
                                  const SizedBox(height: 6),
                                  _InfoLine(
                                    label: 'Soumis le',
                                    value: submittedAt,
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildImagePreview(
                                          docFrontUrl,
                                          'Recto',
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _buildImagePreview(
                                          docBackUrl,
                                          'Verso',
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _buildImagePreview(
                                          selfieUrl,
                                          'Selfie',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: (_busy || userId.isEmpty)
                                              ? null
                                              : () => _reject(userId, fullName),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                const Color(0xFFFF6B6B),
                                            side: const BorderSide(
                                              color: Color(0xFFFF6B6B),
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                          ),
                                          child: const Text('Rejeter'),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: (_busy || userId.isEmpty)
                                              ? null
                                              : () =>
                                                  _approve(userId, fullName),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color(0xFF5EA2FF),
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                          ),
                                          child: const Text('Approuver'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 11.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
