import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:distribpay/core/api/api_exception.dart';

import '../../data/models/group_financial_event_model.dart';
import '../../data/models/group_journal_event_model.dart';
import '../../data/models/group_model.dart';
import '../../data/services/group_journal_api_service.dart';
import 'group_journal_state.dart';

class GroupJournalParams {
  final String token;
  final GroupModel group;

  const GroupJournalParams({
    required this.token,
    required this.group,
  });

  @override
  bool operator ==(Object other) {
    return other is GroupJournalParams &&
        other.token == token &&
        other.group.groupId == group.groupId;
  }

  @override
  int get hashCode => Object.hash(token, group.groupId);
}

final groupJournalProvider = StateNotifierProvider.autoDispose
    .family<GroupJournalNotifier, GroupJournalState, GroupJournalParams>(
  (ref, params) => GroupJournalNotifier(
    token: params.token,
    group: params.group,
    api: GroupJournalApiService(),
  )..load(),
);

class GroupJournalNotifier extends StateNotifier<GroupJournalState> {
  final String token;
  final GroupModel group;
  final GroupJournalApiService api;

  GroupJournalNotifier({
    required this.token,
    required this.group,
    required this.api,
  }) : super(const GroupJournalState());

  String cleanError(Object error) {
    if (error is ApiException) {
      final code = (error.code ?? '').trim().toUpperCase();
      final message = error.message.trim();

      switch (code) {
        case 'UNAUTHENTICATED':
        case 'SESSION_EXPIRED':
          return 'Votre session a expiré. Veuillez vous reconnecter.';
        case 'FORBIDDEN':
          return 'Vous n’avez pas accès à ce journal.';
        case 'GROUP_NOT_FOUND':
          return 'Groupe introuvable.';
      }

      if (message.isNotEmpty) {
        return message;
      }
    }

    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    return raw.isEmpty ? 'Impossible de charger le journal du groupe.' : raw;
  }

  void setTab(GroupJournalTab tab) {
    if (state.activeTab == tab) return;

    state = state.copyWith(
      activeTab: tab,
      clearError: true,
    );
  }

  int _businessCompare(GroupJournalEventModel a, GroupJournalEventModel b) {
    final aTime = (a.eventAt ?? a.createdAt)?.millisecondsSinceEpoch ?? 0;
    final bTime = (b.eventAt ?? b.createdAt)?.millisecondsSinceEpoch ?? 0;

    if (aTime != bTime) {
      return bTime.compareTo(aTime);
    }

    return b.eventId.compareTo(a.eventId);
  }

  int _financialCompare(
    GroupFinancialEventModel a,
    GroupFinancialEventModel b,
  ) {
    final aTime = (a.eventAt ?? a.createdAt)?.millisecondsSinceEpoch ?? 0;
    final bTime = (b.eventAt ?? b.createdAt)?.millisecondsSinceEpoch ?? 0;

    if (aTime != bTime) {
      return bTime.compareTo(aTime);
    }

    return b.financialEventId.compareTo(a.financialEventId);
  }

  List<GroupJournalEventModel> _normalizeBusinessItems(
    List<GroupJournalEventModel> items,
  ) {
    final map = <String, GroupJournalEventModel>{};

    for (final item in items) {
      final key = item.eventId.trim();
      if (key.isEmpty) continue;
      map[key] = item;
    }

    final normalized = map.values.toList()..sort(_businessCompare);
    return normalized;
  }

  List<GroupFinancialEventModel> _normalizeFinancialItems(
    List<GroupFinancialEventModel> items,
  ) {
    final map = <String, GroupFinancialEventModel>{};

    for (final item in items) {
      final key = item.financialEventId.trim();
      if (key.isEmpty) continue;
      map[key] = item;
    }

    final normalized = map.values.toList()..sort(_financialCompare);
    return normalized;
  }

  Future<void> load() async {
    state = state.copyWith(
      loading: true,
      loadingMore: false,
      clearError: true,
      clearBusinessNextCursor: true,
      clearFinancialNextCursor: true,
    );

    try {
      final business = await api.getJournalPage(
        token: token,
        groupId: group.groupId,
        limit: 20,
      );

      final financial = await api.getFinancialJournalPage(
        token: token,
        groupId: group.groupId,
        limit: 20,
      );

      state = state.copyWith(
        loading: false,
        businessItems: _normalizeBusinessItems(business.items),
        financialItems: _normalizeFinancialItems(financial.items),
        businessNextCursor: business.nextCursor,
        financialNextCursor: financial.nextCursor,
        businessHasMore: business.hasMore,
        financialHasMore: financial.hasMore,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        loadingMore: false,
        error: cleanError(e),
      );
    }
  }

  Future<void> refresh() async {
    await load();
  }

  Future<void> loadMoreBusiness() async {
    if (state.loading || state.loadingMore) return;
    if (!state.businessHasMore || state.businessNextCursor == null) return;

    state = state.copyWith(
      loadingMore: true,
      clearError: true,
    );

    try {
      final page = await api.getJournalPage(
        token: token,
        groupId: group.groupId,
        limit: 20,
        before: state.businessNextCursor,
      );

      final merged = _normalizeBusinessItems([
        ...state.businessItems,
        ...page.items,
      ]);

      state = state.copyWith(
        loadingMore: false,
        businessItems: merged,
        businessNextCursor: page.nextCursor,
        businessHasMore: page.hasMore,
      );
    } catch (e) {
      state = state.copyWith(
        loadingMore: false,
        error: cleanError(e),
      );
    }
  }

  Future<void> loadMoreFinancial() async {
    if (state.loading || state.loadingMore) return;
    if (!state.financialHasMore || state.financialNextCursor == null) return;

    state = state.copyWith(
      loadingMore: true,
      clearError: true,
    );

    try {
      final page = await api.getFinancialJournalPage(
        token: token,
        groupId: group.groupId,
        limit: 20,
        before: state.financialNextCursor,
      );

      final merged = _normalizeFinancialItems([
        ...state.financialItems,
        ...page.items,
      ]);

      state = state.copyWith(
        loadingMore: false,
        financialItems: merged,
        financialNextCursor: page.nextCursor,
        financialHasMore: page.hasMore,
      );
    } catch (e) {
      state = state.copyWith(
        loadingMore: false,
        error: cleanError(e),
      );
    }
  }
}
