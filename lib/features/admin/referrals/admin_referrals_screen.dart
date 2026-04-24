import 'package:flutter/material.dart';

import 'package:distribpay/core/api/api_client.dart';

class AdminReferralsScreen extends StatefulWidget {
  const AdminReferralsScreen({super.key});

  @override
  State<AdminReferralsScreen> createState() => _AdminReferralsScreenState();
}

class _AdminReferralsScreenState extends State<AdminReferralsScreen> {
  bool _loading = true;
  String? _error;

  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _items = [];

  String _statusFilter = '';

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  String _fmtFcfa(dynamic value) {
    final n = value is num ? value.toInt() : int.tryParse('$value') ?? 0;

    final s = n.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );

    return '$s FCFA';
  }

  String _safeText(dynamic value, {String fallback = '—'}) {
    final v = '${value ?? ''}'.trim();
    return v.isEmpty ? fallback : v;
  }

  String _userName(Map<String, dynamic>? user) {
    if (user == null) return 'Utilisateur';

    final full = _safeText(user['full_name'], fallback: '');
    if (full.isNotEmpty) return full;

    final first = _safeText(user['first_name'], fallback: '');
    final last = _safeText(user['last_name'], fallback: '');

    final name = [first, last].where((e) => e.isNotEmpty).join(' ').trim();

    return name.isEmpty ? 'Utilisateur' : name;
  }

  Future<void> _loadAll() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final summary = await ApiClient.get('/admin/referrals/summary');

      final query = _statusFilter.trim().isEmpty
          ? '/admin/referrals?limit=50'
          : '/admin/referrals?limit=50&status=$_statusFilter';

      final list = await ApiClient.get(query);

      final rawItems = list['items'];

      final items = rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : <Map<String, dynamic>>[];

      if (!mounted) return;

      setState(() {
        _summary = Map<String, dynamic>.from(summary);
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _updateStatus(String referralId, String status) async {
    try {
      await ApiClient.patch(
        '/admin/referrals/$referralId/status',
        body: {
          'status': status,
          'adminNote': 'Mise à jour depuis admin DistribPay',
        },
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Statut changé : $status')),
      );

      await _loadAll();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'REWARDED':
        return const Color(0xFF4ADE80);
      case 'QUALIFIED':
        return const Color(0xFF60A5FA);
      case 'PENDING':
        return const Color(0xFFFBBF24);
      case 'BLOCKED':
      case 'CANCELLED':
        return const Color(0xFFFF6B6B);
      case 'CAP_REACHED':
        return const Color(0xFFA78BFA);
      default:
        return Colors.white70;
    }
  }

  Widget _summaryCard() {
    final statuses = _summary['statuses'] is Map
        ? Map<String, dynamic>.from(_summary['statuses'])
        : <String, dynamic>{};

    final rewards = _summary['rewards'] is Map
        ? Map<String, dynamic>.from(_summary['rewards'])
        : <String, dynamic>{};

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF15181D),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Résumé parrainage',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatChip(
                label: 'Total',
                value: '${_summary['totalReferrals'] ?? 0}',
              ),
              _StatChip(
                label: 'En attente',
                value: '${statuses['pending'] ?? 0}',
              ),
              _StatChip(
                label: 'Qualifiés',
                value: '${statuses['qualified'] ?? 0}',
              ),
              _StatChip(
                label: 'Récompensés',
                value: '${statuses['rewarded'] ?? 0}',
              ),
              _StatChip(
                label: 'Bloqués',
                value: '${statuses['blocked'] ?? 0}',
              ),
              _StatChip(
                label: 'Codes actifs',
                value: '${_summary['activeCodes'] ?? 0}',
              ),
              _StatChip(
                label: 'Total payé',
                value: _fmtFcfa(rewards['totalAmount']),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filters() {
    const statuses = [
      '',
      'PENDING',
      'QUALIFIED',
      'REWARDED',
      'CAP_REACHED',
      'BLOCKED',
      'CANCELLED',
    ];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemBuilder: (_, index) {
          final status = statuses[index];
          final selected = _statusFilter == status;

          return ChoiceChip(
            selected: selected,
            label: Text(status.isEmpty ? 'Tous' : status),
            onSelected: (_) {
              setState(() => _statusFilter = status);
              _loadAll();
            },
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemCount: statuses.length,
      ),
    );
  }

  Widget _referralCard(Map<String, dynamic> item) {
    final id = _safeText(item['_id'], fallback: '');
    final status = _safeText(item['status'], fallback: 'PENDING');

    final referrer = item['referrer'] is Map
        ? Map<String, dynamic>.from(item['referrer'])
        : null;

    final referee = item['referee'] is Map
        ? Map<String, dynamic>.from(item['referee'])
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF15181D),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.card_giftcard_rounded, color: Colors.white70),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_userName(referrer)} → ${_userName(referee)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.4,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: _statusColor(status).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: _statusColor(status),
                    fontSize: 10.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _InfoLine(
            label: 'Parrain',
            value:
                '${_userName(referrer)} • ${_safeText(referrer?['dp_id'] ?? referrer?['public_id'])}',
          ),
          const SizedBox(height: 5),
          _InfoLine(
            label: 'Filleul',
            value:
                '${_userName(referee)} • ${_safeText(referee?['dp_id'] ?? referee?['public_id'])}',
          ),
          const SizedBox(height: 5),
          _InfoLine(
            label: 'Transaction',
            value: _safeText(item['firstQualifiedTransactionReference']),
          ),
          const SizedBox(height: 5),
          _InfoLine(
            label: 'Montant',
            value: _fmtFcfa(item['firstQualifiedTransactionAmount']),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      id.isEmpty ? null : () => _updateStatus(id, 'BLOCKED'),
                  child: const Text('Bloquer'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed:
                      id.isEmpty ? null : () => _updateStatus(id, 'QUALIFIED'),
                  child: const Text('Qualifier'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F12),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0F12),
        title: const Text('Admin parrainage'),
        actions: [
          IconButton(
            onPressed: _loadAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadAll,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            _summaryCard(),
            const SizedBox(height: 12),
            _filters(),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF21191B),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Color(0xFFFF9A9A)),
                ),
              )
            else if (_items.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF15181D),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Aucun parrainage trouvé.',
                  style: TextStyle(color: Colors.white70),
                ),
              )
            else
              ..._items.map(_referralCard),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;

  const _StatChip({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 96),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 10.6,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.4,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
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
      children: [
        SizedBox(
          width: 88,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.50),
              fontSize: 11.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.84),
              fontSize: 11.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
