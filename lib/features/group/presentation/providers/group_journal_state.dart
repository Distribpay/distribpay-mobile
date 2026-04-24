import '../../data/models/group_financial_event_model.dart';
import '../../data/models/group_journal_event_model.dart';

enum GroupJournalTab {
  business,
  financial,
}

class GroupJournalState {
  final bool loading;
  final bool loadingMore;
  final String? error;
  final GroupJournalTab activeTab;

  final List<GroupJournalEventModel> businessItems;
  final List<GroupFinancialEventModel> financialItems;

  final DateTime? businessNextCursor;
  final DateTime? financialNextCursor;

  final bool businessHasMore;
  final bool financialHasMore;

  const GroupJournalState({
    this.loading = true,
    this.loadingMore = false,
    this.error,
    this.activeTab = GroupJournalTab.business,
    this.businessItems = const <GroupJournalEventModel>[],
    this.financialItems = const <GroupFinancialEventModel>[],
    this.businessNextCursor,
    this.financialNextCursor,
    this.businessHasMore = false,
    this.financialHasMore = false,
  });

  GroupJournalState copyWith({
    bool? loading,
    bool? loadingMore,
    String? error,
    bool clearError = false,
    GroupJournalTab? activeTab,
    List<GroupJournalEventModel>? businessItems,
    List<GroupFinancialEventModel>? financialItems,
    DateTime? businessNextCursor,
    bool clearBusinessNextCursor = false,
    DateTime? financialNextCursor,
    bool clearFinancialNextCursor = false,
    bool? businessHasMore,
    bool? financialHasMore,
  }) {
    return GroupJournalState(
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      error: clearError ? null : (error ?? this.error),
      activeTab: activeTab ?? this.activeTab,
      businessItems: businessItems ?? this.businessItems,
      financialItems: financialItems ?? this.financialItems,
      businessNextCursor: clearBusinessNextCursor
          ? null
          : (businessNextCursor ?? this.businessNextCursor),
      financialNextCursor: clearFinancialNextCursor
          ? null
          : (financialNextCursor ?? this.financialNextCursor),
      businessHasMore: businessHasMore ?? this.businessHasMore,
      financialHasMore: financialHasMore ?? this.financialHasMore,
    );
  }
}
