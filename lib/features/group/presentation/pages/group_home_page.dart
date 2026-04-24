import 'package:flutter/material.dart';

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/features/profile/kyc/kyc_start_screen.dart';
import 'package:distribpay/shared/widgets/app_error_view.dart';
import 'package:distribpay/shared/widgets/app_loader.dart';

import '../../data/models/group_model.dart';
import '../providers/group_home_provider.dart';
import '../widgets/group_card.dart';
import 'group_create_page.dart';
import 'group_details_page.dart';
import 'group_join_page.dart';

class GroupHomePage extends ConsumerStatefulWidget {
  const GroupHomePage({super.key});

  @override
  ConsumerState<GroupHomePage> createState() => _GroupHomePageState();
}

class _GroupHomePageState extends ConsumerState<GroupHomePage> {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);

  List<String> _pinnedOrder = [];
  bool _loadingPinned = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await _loadPinnedOrder();
      await ref.read(groupHomeProvider.notifier).bootstrap(force: true);
    });
  }

  Future<void> _loadPinnedOrder() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('group_home_pinned_order_v1');

    if (!mounted) return;

    if (raw == null || raw.trim().isEmpty) {
      setState(() {
        _pinnedOrder = [];
        _loadingPinned = false;
      });
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        setState(() {
          _pinnedOrder = decoded
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
          _loadingPinned = false;
        });
        return;
      }
    } catch (_) {}

    setState(() {
      _pinnedOrder = [];
      _loadingPinned = false;
    });
  }

  Future<void> _savePinnedOrder() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'group_home_pinned_order_v1',
      jsonEncode(_pinnedOrder),
    );
  }

  bool _isVisibleGroup(GroupModel group) {
    final status = group.status.trim().toUpperCase();
    return status != 'DELETED' && status != 'ARCHIVED';
  }

  List<GroupModel> _visibleGroups(List<GroupModel> groups) {
    return groups.where(_isVisibleGroup).toList();
  }

  List<GroupModel> _sortGroupsByPin(List<GroupModel> groups) {
    final pinnedIndex = <String, int>{};

    for (int i = 0; i < _pinnedOrder.length; i++) {
      pinnedIndex[_pinnedOrder[i]] = i;
    }

    final pinned = <GroupModel>[];
    final others = <GroupModel>[];

    for (final group in groups) {
      if (pinnedIndex.containsKey(group.groupId)) {
        pinned.add(group);
      } else {
        others.add(group);
      }
    }

    pinned.sort((a, b) {
      final aIndex = pinnedIndex[a.groupId] ?? 999999;
      final bIndex = pinnedIndex[b.groupId] ?? 999999;
      return aIndex.compareTo(bIndex);
    });

    return [...pinned, ...others];
  }

  Future<void> _showPinDialog(GroupModel group) async {
    final controller = TextEditingController();

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Épingler ce groupe'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Position souhaitée',
              hintText: 'Ex: 1',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () async {
                _pinnedOrder.remove(group.groupId);
                await _savePinnedOrder();
                if (!mounted) return;
                Navigator.of(dialogContext).pop(-1);
              },
              child: const Text('Désépingler'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = int.tryParse(controller.text.trim());
                if (value == null || value < 1) return;
                Navigator.of(dialogContext).pop(value);
              },
              child: const Text('Valider'),
            ),
          ],
        );
      },
    );

    if (result == null) return;

    if (result == -1) {
      if (!mounted) return;
      setState(() {});
      return;
    }

    _pinnedOrder.remove(group.groupId);

    final targetIndex = result - 1;
    final safeIndex = targetIndex < 0
        ? 0
        : (targetIndex > _pinnedOrder.length
            ? _pinnedOrder.length
            : targetIndex);

    _pinnedOrder.insert(safeIndex, group.groupId);

    await _savePinnedOrder();

    if (!mounted) return;
    setState(() {});
  }

  List<GroupModel> _tontineGroups(List<GroupModel> groups) {
    return groups
        .where((g) => g.type.trim().toUpperCase() == 'TONTINE')
        .toList();
  }

  List<GroupModel> _communityGroups(List<GroupModel> groups) {
    return groups
        .where((g) => g.type.trim().toUpperCase() != 'TONTINE')
        .toList();
  }

  int _activeGroupsCount(List<GroupModel> groups) {
    return groups
        .where((g) => g.status.trim().toUpperCase() == 'ACTIVE')
        .length;
  }

  int _fillingGroupsCount(List<GroupModel> groups) {
    return groups
        .where((g) => g.status.trim().toUpperCase() == 'FILLING')
        .length;
  }

  int _draftGroupsCount(List<GroupModel> groups) {
    return groups.where((g) => g.status.trim().toUpperCase() == 'DRAFT').length;
  }

  int _totalMembersAcrossGroups(List<GroupModel> groups) {
    int sum = 0;
    for (final group in groups) {
      sum += group.memberCount;
    }
    return sum;
  }

  GroupModel? _priorityGroup(List<GroupModel> groups) {
    for (final group in groups) {
      if (group.status.trim().toUpperCase() == 'FILLING') {
        return group;
      }
    }

    for (final group in groups) {
      if (group.status.trim().toUpperCase() == 'ACTIVE') {
        return group;
      }
    }

    return groups.isEmpty ? null : groups.first;
  }

  Future<void> _openGroupDetails(GroupModel group) async {
    if (!_isVisibleGroup(group)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ce groupe n’est plus disponible.'),
        ),
      );
      await ref.read(groupHomeProvider.notifier).refreshGroupsOnly();
      return;
    }

    final state = ref.read(groupHomeProvider);
    final token = state.token;

    if (token == null || token.trim().isEmpty) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupDetailsPage(
          token: token,
          group: group,
        ),
      ),
    );

    if (!mounted) return;
    await ref.read(groupHomeProvider.notifier).refreshGroupsOnly();
  }

  Future<void> _openKycFlow() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const KycStartScreen(),
      ),
    );

    if (!mounted) return;
    await ref.read(groupHomeProvider.notifier).bootstrap(force: true);
  }

  Future<void> _onCreateGroup() async {
    final state = ref.read(groupHomeProvider);

    if (!state.isKycApproved) {
      await _showKycRequiredSheet();
      return;
    }

    final createdResult = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => const GroupCreatePage(),
      ),
    );

    if (!mounted) return;

    final notifier = ref.read(groupHomeProvider.notifier);
    final createdGroup = notifier.extractCreatedGroup(createdResult);

    if (createdGroup != null) {
      notifier.prependOrReplaceGroup(createdGroup);
      await _openGroupDetails(createdGroup);
      return;
    }

    if (createdResult == true) {
      await notifier.refreshGroupsOnly();
    }
  }

  Future<void> _onJoinGroup() async {
    final joinedResult = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => const GroupJoinPage(),
      ),
    );

    if (!mounted) return;

    final notifier = ref.read(groupHomeProvider.notifier);
    final joinedGroup = notifier.extractCreatedGroup(joinedResult);

    if (joinedGroup != null) {
      notifier.prependOrReplaceGroup(joinedGroup);
      await _openGroupDetails(joinedGroup);
      return;
    }

    if (joinedResult == true) {
      await notifier.refreshGroupsOnly();
    }
  }

  void _openGroupsRules() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Règles et conditions d’utilisation des groupes DistribPay à brancher ensuite.',
        ),
      ),
    );
  }

  Future<void> _showKycRequiredSheet() {
    final state = ref.read(groupHomeProvider);
    final prettyStatus =
        ref.read(groupHomeProvider.notifier).prettyKycStatus(state.kycStatus);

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
                  color: const Color(0xFF16202B),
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
                          fontSize: 15.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Veuillez effectuer votre vérification KYC afin de pouvoir créer un groupe.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.74),
                          fontSize: 12,
                          height: 1.32,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Statut actuel : $prettyStatus',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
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
                              fontSize: 12.6,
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
                          style: TextStyle(fontSize: 11.8),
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

  Widget _buildGroupedList(List<GroupModel> groups) {
    if (groups.isEmpty) {
      return _EmptyGroupsCard(
        onCreateGroup: _onCreateGroup,
        onJoinGroup: _onJoinGroup,
      );
    }

    final tontineGroups = _tontineGroups(groups);
    final communityGroups = _communityGroups(groups);

    final children = <Widget>[];

    if (tontineGroups.isNotEmpty) {
      children.add(
        const _GroupCategoryHeader(
          title: 'Tontines',
          subtitle: 'Vos groupes de tontine actifs ou en préparation.',
        ),
      );
      children.add(const SizedBox(height: 8));

      for (final group in tontineGroups) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onLongPress: () => _showPinDialog(group),
              child: GroupCard(
                group: group,
                onTap: () => _openGroupDetails(group),
              ),
            ),
          ),
        );
      }
    }

    if (communityGroups.isNotEmpty) {
      if (children.isNotEmpty) {
        children.add(const SizedBox(height: 8));
      }

      children.add(
        const _GroupCategoryHeader(
          title: 'Famille & communauté',
          subtitle: 'Groupes collectifs, familiaux ou communautaires.',
        ),
      );
      children.add(const SizedBox(height: 8));

      for (final group in communityGroups) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onLongPress: () => _showPinDialog(group),
              child: GroupCard(
                group: group,
                onTap: () => _openGroupDetails(group),
              ),
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(groupHomeProvider);

    final groups = _sortGroupsByPin(_visibleGroups(state.groups));
    final priorityGroup = _priorityGroup(groups);

    final groupsWithoutPriority = priorityGroup == null
        ? groups
        : groups.where((g) => g.groupId != priorityGroup.groupId).toList();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Mes groupes',
          style: TextStyle(
            fontSize: 17.2,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: state.isLoading || _loadingPinned
          ? const AppLoader()
          : state.error != null
              ? AppErrorView(
                  message: state.error!,
                  onRetry: () => ref
                      .read(groupHomeProvider.notifier)
                      .bootstrap(force: true),
                )
              : RefreshIndicator(
                  onRefresh: () =>
                      ref.read(groupHomeProvider.notifier).refreshGroupsOnly(),
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _bgTop,
                          _bgBottom,
                          _bgBottom,
                        ],
                        stops: [0.0, 0.24, 1.0],
                      ),
                    ),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
                      children: [
                        _HeroGroupBanner(
                          onCreateGroup: _onCreateGroup,
                        ),
                        const SizedBox(height: 10),
                        _HomeStatsStrip(
                          totalGroups: groups.length,
                          tontines: _tontineGroups(groups).length,
                          collectives: _communityGroups(groups).length,
                          activeGroups: _activeGroupsCount(groups),
                        ),
                        const SizedBox(height: 10),
                        _QuickActionsRow(
                          onCreateGroup: _onCreateGroup,
                          onJoinGroup: _onJoinGroup,
                        ),
                        if (!state.isKycApproved) ...[
                          const SizedBox(height: 10),
                          _KycNoticeCard(
                            onPressed: _openKycFlow,
                          ),
                        ],
                        if (priorityGroup != null) ...[
                          const SizedBox(height: 14),
                          const _SectionTitle(
                            title: 'Action recommandée',
                            subtitle:
                                'Le groupe le plus prioritaire à suivre en ce moment.',
                          ),
                          const SizedBox(height: 8),
                          _RecommendedActionCard(
                            group: priorityGroup,
                            onTap: () => _openGroupDetails(priorityGroup),
                          ),
                        ],
                        const SizedBox(height: 14),
                        _ActivityOverviewCard(
                          fillingCount: _fillingGroupsCount(groups),
                          draftCount: _draftGroupsCount(groups),
                          totalMembers: _totalMembersAcrossGroups(groups),
                        ),
                        const SizedBox(height: 14),
                        const _SectionTitle(
                          title: 'Mes groupes',
                          subtitle:
                              'Retrouvez ici vos groupes actifs, en cours de remplissage ou en brouillon.',
                        ),
                        const SizedBox(height: 8),
                        _buildGroupedList(groupsWithoutPriority),
                        const SizedBox(height: 14),
                        const _SectionTitle(
                          title: 'Comment ça marche',
                          subtitle:
                              'Créez votre groupe, invitez les membres, puis suivez les cycles et les contributions.',
                        ),
                        const SizedBox(height: 8),
                        const _HowItWorksCard(),
                        const SizedBox(height: 14),
                        _GroupsFooterCard(
                          onTap: _openGroupsRules,
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
    );
  }
}

class _HeroGroupBanner extends StatelessWidget {
  final VoidCallback onCreateGroup;

  const _HeroGroupBanner({
    required this.onCreateGroup,
  });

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
            Color(0xFF10183C),
            Color(0xFF1B2463),
            Color(0xFF4A58FF),
          ],
        ),
        boxShadow: const [
          BoxShadow(
            blurRadius: 16,
            offset: Offset(0, 8),
            color: Color(0x26000000),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'DistribPay Group',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.80),
              fontSize: 10.8,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Créez, gérez et\nsuivez vos groupes',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.12,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Tontines, groupes collectifs, cycles, contributions et avances en un seul endroit.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              fontSize: 11.5,
              height: 1.32,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: onCreateGroup,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF202020),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Créer un groupe',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeStatsStrip extends StatelessWidget {
  final int totalGroups;
  final int tontines;
  final int collectives;
  final int activeGroups;

  const _HomeStatsStrip({
    required this.totalGroups,
    required this.tontines,
    required this.collectives,
    required this.activeGroups,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF16202B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        children: [
          Expanded(
              child: _MiniStatTile(label: 'Groupes', value: '$totalGroups')),
          const SizedBox(width: 8),
          Expanded(child: _MiniStatTile(label: 'Tontines', value: '$tontines')),
          const SizedBox(width: 8),
          Expanded(
              child: _MiniStatTile(label: 'Collectifs', value: '$collectives')),
          const SizedBox(width: 8),
          Expanded(
              child: _MiniStatTile(label: 'Actifs', value: '$activeGroups')),
        ],
      ),
    );
  }
}

class _MiniStatTile extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStatTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 10.1,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  final VoidCallback onCreateGroup;
  final VoidCallback onJoinGroup;

  const _QuickActionsRow({
    required this.onCreateGroup,
    required this.onJoinGroup,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionCard(
            icon: Icons.add_circle_outline_rounded,
            title: 'Créer',
            subtitle: 'Nouveau groupe',
            onTap: onCreateGroup,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.link_rounded,
            title: 'Rejoindre',
            subtitle: 'Lien ou code',
            onTap: onJoinGroup,
          ),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF16202B),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: Colors.white.withValues(alpha: 0.04),
        highlightColor: Colors.white.withValues(alpha: 0.02),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
            boxShadow: const [
              BoxShadow(
                blurRadius: 10,
                offset: Offset(0, 4),
                color: Color(0x12000000),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 10.8,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KycNoticeCard extends StatelessWidget {
  final VoidCallback onPressed;

  const _KycNoticeCard({
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF16202B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFFFB020).withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFFB020).withValues(alpha: 0.14),
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: Color(0xFFFFB020),
              size: 17,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Vérification KYC requise',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'La création de groupe nécessite une vérification KYC validée.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontSize: 11,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 7),
                TextButton(
                  onPressed: onPressed,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: const Color(0xFFFFB020),
                    minimumSize: const Size(0, 26),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Vérifier mon identité',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 11.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendedActionCard extends StatelessWidget {
  final GroupModel group;
  final VoidCallback onTap;

  const _RecommendedActionCard({
    required this.group,
    required this.onTap,
  });

  String _prettyStatus(String value) {
    switch (value.trim().toUpperCase()) {
      case 'ACTIVE':
        return 'Actif';
      case 'FILLING':
        return 'Remplissage';
      case 'DRAFT':
        return 'Brouillon';
      case 'SUSPENDED':
        return 'Suspendu';
      case 'CLOSED':
        return 'Fermé';
      case 'ARCHIVED':
        return 'Archivé';
      default:
        return value;
    }
  }

  Color _statusColor(String value) {
    switch (value.trim().toUpperCase()) {
      case 'ACTIVE':
        return const Color(0xFF16C47F);
      case 'FILLING':
        return const Color(0xFFFFB020);
      case 'DRAFT':
        return const Color(0xFF9E9E9E);
      case 'SUSPENDED':
        return const Color(0xFFE53935);
      case 'CLOSED':
      case 'ARCHIVED':
        return const Color(0xFF7A7A7A);
      default:
        return const Color(0xFF7C5CFF);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _prettyStatus(group.status);
    final statusColor = _statusColor(group.status);
    final membersLabel = '${group.memberCount}/${group.maxMembers} membres';

    return Material(
      color: const Color(0xFF16202B),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        splashColor: Colors.white.withValues(alpha: 0.04),
        highlightColor: Colors.white.withValues(alpha: 0.02),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: statusColor.withValues(alpha: 0.14),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: statusColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name.trim().isEmpty ? 'Groupe' : group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      membersLabel,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.66),
                        fontSize: 10.8,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 10.4,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Colors.white.withValues(alpha: 0.72),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityOverviewCard extends StatelessWidget {
  final int fillingCount;
  final int draftCount;
  final int totalMembers;

  const _ActivityOverviewCard({
    required this.fillingCount,
    required this.draftCount,
    required this.totalMembers,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF16202B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vue d’ensemble',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Suivez rapidement les éléments qui demandent votre attention.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.64),
              fontSize: 10.9,
              height: 1.28,
            ),
          ),
          const SizedBox(height: 12),
          _ActivityItem(
            icon: Icons.hourglass_bottom_rounded,
            title: '$fillingCount groupe(s) en remplissage',
            subtitle:
                'Complétez les membres requis pour lancer automatiquement les cycles.',
          ),
          const SizedBox(height: 10),
          _ActivityItem(
            icon: Icons.edit_note_rounded,
            title: '$draftCount groupe(s) en brouillon',
            subtitle:
                'Finalisez la configuration pour rendre ces groupes opérationnels.',
          ),
          const SizedBox(height: 10),
          _ActivityItem(
            icon: Icons.groups_2_rounded,
            title: '$totalMembers membre(s) au total',
            subtitle:
                'Votre écosystème groupe continue de grandir sur DistribPay.',
          ),
        ],
      ),
    );
  }
}

class _ActivityItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _ActivityItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 36,
          width: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.05),
          ),
          child: Icon(
            icon,
            color: Colors.white.withValues(alpha: 0.86),
            size: 18,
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
                  fontSize: 12.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.64),
                  fontSize: 10.8,
                  height: 1.28,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({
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
            fontSize: 14.2,
            fontWeight: FontWeight.w800,
            height: 1.15,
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
    );
  }
}

class _GroupCategoryHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _GroupCategoryHeader({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF16202B),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 10.4,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyGroupsCard extends StatelessWidget {
  final VoidCallback onCreateGroup;
  final VoidCallback onJoinGroup;

  const _EmptyGroupsCard({
    required this.onCreateGroup,
    required this.onJoinGroup,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF16202B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.06),
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Aucun groupe pour le moment',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Créez votre premier groupe ou rejoignez-en un avec un lien d’invitation.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.66),
              fontSize: 11,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton(
              onPressed: onCreateGroup,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF1A1A1A),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              child: const Text(
                'Créer mon premier groupe',
                style: TextStyle(
                  fontSize: 12.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: OutlinedButton(
              onPressed: onJoinGroup,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(
                  color: Colors.white.withValues(alpha: 0.10),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              child: const Text(
                'Rejoindre un groupe',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HowItWorksCard extends StatelessWidget {
  const _HowItWorksCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF16202B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: const Column(
        children: [
          _StepTile(
            index: '1',
            title: 'Créez votre groupe',
            subtitle: 'Définissez les règles, le montant et les paramètres.',
          ),
          SizedBox(height: 9),
          _StepTile(
            index: '2',
            title: 'Invitez les membres',
            subtitle: 'Partagez un lien ou faites rejoindre vos membres.',
          ),
          SizedBox(height: 9),
          _StepTile(
            index: '3',
            title: 'Suivez les cycles',
            subtitle: 'Consultez contributions, avances et état du groupe.',
          ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final String index;
  final String title;
  final String subtitle;

  const _StepTile({
    required this.index,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 26,
          width: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF4DA3FF).withValues(alpha: 0.16),
          ),
          child: Text(
            index,
            style: const TextStyle(
              color: Color(0xFF7AB8FF),
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.64),
                  fontSize: 10.7,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GroupsFooterCard extends StatelessWidget {
  final VoidCallback onTap;

  const _GroupsFooterCard({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF16202B),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        splashColor: Colors.white.withValues(alpha: 0.04),
        highlightColor: Colors.white.withValues(alpha: 0.02),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
            boxShadow: const [
              BoxShadow(
                blurRadius: 10,
                offset: Offset(0, 4),
                color: Color(0x12000000),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                height: 34,
                width: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  color: const Color(0xFFFFB020).withValues(alpha: 0.14),
                ),
                child: const Icon(
                  Icons.gavel_rounded,
                  color: Color(0xFFFFB020),
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Règles et conditions d’utilisation des groupes DistribPay',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.8,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: Colors.white.withValues(alpha: 0.72),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
