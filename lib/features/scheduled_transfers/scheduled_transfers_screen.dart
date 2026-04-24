import 'package:flutter/material.dart';

import 'package:distribpay/features/dashboard/widgets/dashboard_overlay_shared.dart';
import 'package:distribpay/features/scheduled_transfers/schedule_action_overlay.dart';
import 'package:distribpay/features/scheduled_transfers/scheduled_transfer_api_service.dart';
import 'package:distribpay/features/scheduled_transfers/scheduled_transfer_detail_sheet.dart';

class ScheduledTransfersScreen extends StatefulWidget {
  const ScheduledTransfersScreen({super.key});

  @override
  State<ScheduledTransfersScreen> createState() =>
      _ScheduledTransfersScreenState();
}

class _ScheduledTransfersScreenState extends State<ScheduledTransfersScreen> {
  static const Color _bg = Color(0xFF111C2A);
  static const Color _bgTop = Color(0xFF18263A);
  static const Color _bgBottom = Color(0xFF101A28);

  static const Color _card = Color(0xFF182434);
  static const Color _cardSoft = Color(0xFF213248);
  static const Color _cardSoft2 = Color(0xFF263B55);

  static const Color _stroke = Color(0x22FFFFFF);
  static const Color _strokeSoft = Color(0x14FFFFFF);

  static const Color _violet = Color(0xFF8F6CFF);
  static const Color _violet2 = Color(0xFF6F5BFF);
  static const Color _violetSoft = Color(0xFFA99BFF);

  static const Color _textPrimary = Colors.white;
  static const Color _textSecondary = Color(0xB3FFFFFF);

  static const int _sectionPreviewLimit = 4;

  bool _loading = true;
  bool _openingCreate = false;
  String? _error;

  String _statusFilter = '';
  List<ScheduledTransferItem> _items = const [];

  final Set<String> _expandedSections = <String>{};

  @override
  void initState() {
    super.initState();
    _loadScheduledTransfers();
  }

  Future<void> _loadScheduledTransfers() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final items = await ScheduledTransferApiService.listScheduledTransfers(
        status: _statusFilter.isEmpty ? null : _statusFilter,
        limit: 100,
      );

      if (!mounted) return;

      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = ScheduledTransferApiService.getScheduleErrorMessage(e);
        _loading = false;
      });
    }
  }

  Future<void> _openCreateOverlay() async {
    if (_openingCreate) return;

    setState(() => _openingCreate = true);

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierColor: Colors.transparent,
        builder: (_) {
          return const DashboardActionOverlayShell(
            maxWidth: 360,
            child: ScheduleActionOverlay(),
          );
        },
      );
    } finally {
      if (mounted) {
        setState(() => _openingCreate = false);
        await _loadScheduledTransfers();
      }
    }
  }

  Future<void> _openDetails(ScheduledTransferItem item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      builder: (_) => ScheduledTransferDetailSheet(
        item: item,
        onRectified: _loadScheduledTransfers,
      ),
    );
  }

  Future<void> _applyFilter(String value) async {
    setState(() {
      _statusFilter = value;
    });
    await _loadScheduledTransfers();
  }

  void _toggleSection(String key) {
    setState(() {
      if (_expandedSections.contains(key)) {
        _expandedSections.remove(key);
      } else {
        _expandedSections.add(key);
      }
    });
  }

  List<ScheduledTransferItem> _itemsByStatus(String status) {
    return _items.where((e) => e.status.trim().toUpperCase() == status).toList()
      ..sort((a, b) => b.executeAt.compareTo(a.executeAt));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        title: const Text(
          'Programmer',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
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
          child: RefreshIndicator(
            onRefresh: _loadScheduledTransfers,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: _buildHero(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: _buildFilters(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: _buildCreateButton(),
                  ),
                ),
                if (_loading)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      child: Column(
                        children: const [
                          _ScheduledTransferSkeleton(),
                          SizedBox(height: 8),
                          _ScheduledTransferSkeleton(),
                          SizedBox(height: 8),
                          _ScheduledTransferSkeleton(),
                        ],
                      ),
                    ),
                  )
                else if (_error != null && _error!.trim().isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      child: _buildErrorCard(),
                    ),
                  )
                else if (_items.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      child: _buildEmptyCard(),
                    ),
                  )
                else
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      child: Column(
                        children: [
                          _buildSection(
                            sectionKey: 'SCHEDULED',
                            title: 'Programmés',
                            icon: Icons.schedule_rounded,
                            accent: const Color(0xFF7AB8FF),
                            items: _itemsByStatus('SCHEDULED'),
                          ),
                          _buildSection(
                            sectionKey: 'EXECUTING',
                            title: 'En cours',
                            icon: Icons.sync_rounded,
                            accent: const Color(0xFFFFD166),
                            items: _itemsByStatus('EXECUTING'),
                          ),
                          _buildSection(
                            sectionKey: 'EXECUTED',
                            title: 'Exécutés',
                            icon: Icons.check_circle_outline_rounded,
                            accent: const Color(0xFF83E685),
                            items: _itemsByStatus('EXECUTED'),
                          ),
                          _buildSection(
                            sectionKey: 'FAILED',
                            title: 'Échoués',
                            icon: Icons.error_outline_rounded,
                            accent: const Color(0xFFFF8F8F),
                            items: _itemsByStatus('FAILED'),
                          ),
                          _buildSection(
                            sectionKey: 'CANCELLED',
                            title: 'Annulés',
                            icon: Icons.block_rounded,
                            accent: const Color(0xFFB7B7B7),
                            items: _itemsByStatus('CANCELLED'),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    final scheduledCount = _items
        .where((e) => e.status.trim().toUpperCase() == 'SCHEDULED')
        .length;
    final executedCount =
        _items.where((e) => e.status.trim().toUpperCase() == 'EXECUTED').length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF233A61),
            _violet.withValues(alpha: 0.38),
            const Color(0xFF1A2740),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 24,
            offset: const Offset(0, 10),
            color: _violet.withValues(alpha: 0.12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Programmez un transfert',
            style: TextStyle(
              color: _textPrimary,
              fontSize: 17.2,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Les fonds sont débités à la programmation puis exécutés automatiquement à la date prévue.',
            style: TextStyle(
              color: _textSecondary,
              fontSize: 11.6,
              height: 1.32,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MiniStatCard(
                  label: 'Programmés',
                  value: '$scheduledCount',
                  accent: const Color(0xFF7AB8FF),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStatCard(
                  label: 'Exécutés',
                  value: '$executedCount',
                  accent: const Color(0xFF83E685),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _FilterChipButton(
                    label: 'Tous',
                    active: _statusFilter.isEmpty,
                    onTap: () => _applyFilter(''),
                  ),
                  _FilterChipButton(
                    label: 'Programmés',
                    active: _statusFilter == 'SCHEDULED',
                    onTap: () => _applyFilter('SCHEDULED'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: _FilterMenuButton(
                  currentValue: _statusFilter,
                  onSelected: _applyFilter,
                ),
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _FilterChipButton(
                    label: 'Tous',
                    active: _statusFilter.isEmpty,
                    onTap: () => _applyFilter(''),
                  ),
                  _FilterChipButton(
                    label: 'Programmés',
                    active: _statusFilter == 'SCHEDULED',
                    onTap: () => _applyFilter('SCHEDULED'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _FilterMenuButton(
              currentValue: _statusFilter,
              onSelected: _applyFilter,
            ),
          ],
        );
      },
    );
  }

  Widget _buildCreateButton() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;

        return SizedBox(
          width: double.infinity,
          height: compact ? 50 : 54,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [_violet, _violet2],
              ),
              borderRadius: BorderRadius.circular(compact ? 14 : 16),
              boxShadow: [
                BoxShadow(
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                  color: _violet.withValues(alpha: 0.22),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: _openingCreate ? null : _openCreateOverlay,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 14 : 18,
                  vertical: 0,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(compact ? 14 : 16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_openingCreate)
                    const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  else
                    Icon(
                      Icons.add_rounded,
                      size: compact ? 18 : 20,
                      color: Colors.white,
                    ),
                  SizedBox(width: compact ? 8 : 10),
                  Flexible(
                    child: Text(
                      'Programmer un transfert',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 13 : 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSection({
    required String sectionKey,
    required String title,
    required IconData icon,
    required Color accent,
    required List<ScheduledTransferItem> items,
  }) {
    if (items.isEmpty) return const SizedBox.shrink();

    final expanded = _expandedSections.contains(sectionKey);
    final visibleItems =
        expanded ? items : items.take(_sectionPreviewLimit).toList();
    final hasMore = items.length > _sectionPreviewLimit;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: _card.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _stroke),
        boxShadow: [
          BoxShadow(
            blurRadius: 16,
            offset: const Offset(0, 8),
            color: Colors.black.withValues(alpha: 0.10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 34,
                width: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.14),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.22),
                  ),
                ),
                child: Icon(
                  icon,
                  size: 17,
                  color: accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _textPrimary,
                    fontSize: 14.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _cardSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _strokeSoft),
                ),
                child: Text(
                  '${items.length}',
                  style: const TextStyle(
                    color: _textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...List.generate(visibleItems.length, (index) {
            final item = visibleItems[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == visibleItems.length - 1 ? 0 : 8,
              ),
              child: _ScheduledTransferCard(
                item: item,
                onTap: () => _openDetails(item),
              ),
            );
          }),
          if (hasMore) ...[
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _toggleSection(sectionKey),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                  color: _cardSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _strokeSoft),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: _violetSoft,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      expanded
                          ? 'Voir moins'
                          : 'Voir plus (${items.length - _sectionPreviewLimit})',
                      style: const TextStyle(
                        color: _textSecondary,
                        fontSize: 11.8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _stroke,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.wifi_off_rounded,
            size: 18,
            color: Colors.white.withValues(alpha: 0.70),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _error ?? 'Erreur',
              style: const TextStyle(
                color: _textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: _loadScheduledTransfers,
            child: const Text(
              'Réessayer',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _stroke,
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 50,
            width: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _cardSoft,
            ),
            child: Icon(
              Icons.event_note_rounded,
              color: Colors.white.withValues(alpha: 0.74),
              size: 23,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Aucune programmation',
            style: TextStyle(
              color: _textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Crée un transfert programmé pour le voir apparaître ici.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.64),
              fontSize: 11.6,
              height: 1.35,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton(
              onPressed: _openCreateOverlay,
              style: ElevatedButton.styleFrom(
                backgroundColor: _violet,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Programmer un transfert',
                style: TextStyle(
                  fontSize: 12.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduledTransferCard extends StatelessWidget {
  final ScheduledTransferItem item;
  final VoidCallback onTap;

  const _ScheduledTransferCard({
    required this.item,
    required this.onTap,
  });

  static String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  static String _formatDate(DateTime dt) {
    final d = dt.toLocal();
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    final hh = d.hour.toString().padLeft(2, '0');
    final mn = d.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yyyy • $hh:$mn';
  }

  static String _statusLabel(String value) {
    switch (value.trim().toUpperCase()) {
      case 'SCHEDULED':
        return 'PROGRAMMÉ';
      case 'EXECUTED':
        return 'EXÉCUTÉ';
      case 'FAILED':
        return 'ÉCHEC';
      case 'EXECUTING':
        return 'EN COURS';
      case 'CANCELLED':
        return 'ANNULÉ';
      default:
        return value.isEmpty ? '—' : value.toUpperCase();
    }
  }

  static Color _statusColor(String value) {
    switch (value.trim().toUpperCase()) {
      case 'SCHEDULED':
        return const Color(0xFF7AB8FF);
      case 'EXECUTED':
        return const Color(0xFF83E685);
      case 'FAILED':
        return const Color(0xFFFF8F8F);
      case 'EXECUTING':
        return const Color(0xFFFFD166);
      case 'CANCELLED':
        return const Color(0xFFB7B7B7);
      default:
        return Colors.white70;
    }
  }

  @override
  Widget build(BuildContext context) {
    final destination = item.destinationType.trim().toUpperCase();
    final isDistribPay = destination == 'DISTRIBPAY';
    final isGroupTransfer = isDistribPay &&
        (item.toDpId ?? '').trim().toUpperCase().startsWith('GRP-');
    final accent = _statusColor(item.status);

    final title = item.beneficiaryName.isNotEmpty
        ? item.beneficiaryName
        : (isDistribPay
            ? (item.toDpId ?? 'Destinataire DistribPay')
            : (item.toMobileNumber ?? 'Mobile Money'));

    final subtitle = isDistribPay
        ? (item.toDpId ?? 'DistribPay')
        : (item.toMobileNumber ?? 'Mobile Money');

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 340;

        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Ink(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 12,
                vertical: compact ? 10 : 11,
              ),
              decoration: BoxDecoration(
                color: _ScheduledTransfersScreenState._cardSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: compact ? 42 : 44,
                    width: compact ? 42 : 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: isDistribPay
                            ? (isGroupTransfer
                                ? const [Color(0xFFFFB020), Color(0xFF8F6CFF)]
                                : const [Color(0xFF5FA8FF), Color(0xFF9A7CFF)])
                            : const [Color(0xFF20D6B5), Color(0xFF4DA3FF)],
                      ),
                    ),
                    child: Text(
                      isDistribPay ? (isGroupTransfer ? 'GRP' : 'DP') : 'MM',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: compact ? 10.5 : 11,
                      ),
                    ),
                  ),
                  SizedBox(width: compact ? 9 : 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (compact) ...[
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${_formatAmount(item.amount)} FCFA',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ] else ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.4,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 132,
                                ),
                                child: Text(
                                  '${_formatAmount(item.amount)} FCFA',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.60),
                            fontSize: compact ? 10.2 : 10.7,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _Pill(
                              text: _statusLabel(item.status),
                              color: accent,
                            ),
                            _Pill(
                              text: _formatDate(item.executeAt),
                              color: Colors.white70,
                              icon: Icons.schedule_rounded,
                            ),
                            if (item.rectificationChanged)
                              const _Pill(
                                text: 'RECTIFIÉ',
                                color: Color(0xFFFFD166),
                                icon: Icons.edit_rounded,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: compact ? 4 : 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: compact ? 18 : 20,
                      color: Colors.white.withValues(alpha: 0.32),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: _ScheduledTransfersScreenState._cardSoft2,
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
              color: Colors.white.withValues(alpha: 0.70),
              fontSize: 10.6,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 21,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active
                ? const Color(0xFF8F6CFF).withValues(alpha: 0.20)
                : const Color(0xFF1A293B),
            border: Border.all(
              color: active
                  ? const Color(0xFF8F6CFF).withValues(alpha: 0.28)
                  : Colors.white.withValues(alpha: 0.05),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: active
                    ? const Color(0xFFD6CBFF)
                    : Colors.white.withValues(alpha: 0.68),
                fontSize: 10.8,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterMenuButton extends StatelessWidget {
  final String currentValue;
  final Future<void> Function(String value) onSelected;

  const _FilterMenuButton({
    required this.currentValue,
    required this.onSelected,
  });

  bool get _hasHiddenFilterSelected {
    return currentValue == 'EXECUTED' ||
        currentValue == 'FAILED' ||
        currentValue == 'EXECUTING' ||
        currentValue == 'CANCELLED';
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: onSelected,
      color: const Color(0xFF182434),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          value: 'EXECUTED',
          child: Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                size: 18,
                color: currentValue == 'EXECUTED'
                    ? const Color(0xFF83E685)
                    : Colors.white70,
              ),
              const SizedBox(width: 8),
              Text(
                'Exécutés',
                style: TextStyle(
                  color: currentValue == 'EXECUTED'
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.88),
                  fontWeight: currentValue == 'EXECUTED'
                      ? FontWeight.w600
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'FAILED',
          child: Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 18,
                color: currentValue == 'FAILED'
                    ? const Color(0xFFFF8F8F)
                    : Colors.white70,
              ),
              const SizedBox(width: 8),
              Text(
                'Échoués',
                style: TextStyle(
                  color: currentValue == 'FAILED'
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.88),
                  fontWeight: currentValue == 'FAILED'
                      ? FontWeight.w600
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'EXECUTING',
          child: Row(
            children: [
              Icon(
                Icons.sync_rounded,
                size: 18,
                color: currentValue == 'EXECUTING'
                    ? const Color(0xFFFFD166)
                    : Colors.white70,
              ),
              const SizedBox(width: 8),
              Text(
                'En cours',
                style: TextStyle(
                  color: currentValue == 'EXECUTING'
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.88),
                  fontWeight: currentValue == 'EXECUTING'
                      ? FontWeight.w600
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'CANCELLED',
          child: Row(
            children: [
              Icon(
                Icons.block_rounded,
                size: 18,
                color: currentValue == 'CANCELLED'
                    ? const Color(0xFFB7B7B7)
                    : Colors.white70,
              ),
              const SizedBox(width: 8),
              Text(
                'Annulés',
                style: TextStyle(
                  color: currentValue == 'CANCELLED'
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.88),
                  fontWeight: currentValue == 'CANCELLED'
                      ? FontWeight.w600
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: _hasHiddenFilterSelected
              ? const Color(0xFF8F6CFF).withValues(alpha: 0.18)
              : const Color(0xFF1A293B),
          border: Border.all(
            color: _hasHiddenFilterSelected
                ? const Color(0xFF8F6CFF).withValues(alpha: 0.28)
                : Colors.white.withValues(alpha: 0.05),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.tune_rounded,
              size: 16,
              color: _hasHiddenFilterSelected
                  ? const Color(0xFFD6CBFF)
                  : Colors.white.withValues(alpha: 0.72),
            ),
            const SizedBox(width: 6),
            Text(
              _hasHiddenFilterSelected ? 'Filtre actif' : 'Filtres',
              style: TextStyle(
                color: _hasHiddenFilterSelected
                    ? const Color(0xFFD6CBFF)
                    : Colors.white.withValues(alpha: 0.72),
                fontSize: 10.8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color? color;
  final IconData? icon;

  const _Pill({
    required this.text,
    this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? Colors.white70;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: resolved.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: resolved.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 11.5,
              color: resolved,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: resolved,
              fontSize: 9.8,
              fontWeight: FontWeight.w700,
              height: 1.05,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduledTransferSkeleton extends StatelessWidget {
  const _ScheduledTransferSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 88,
      decoration: BoxDecoration(
        color: const Color(0xFF182434),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
    );
  }
}
