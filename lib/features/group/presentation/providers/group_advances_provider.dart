import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/core/api/api_exception.dart';

import '../../data/models/group_advance_model.dart';
import '../../data/models/group_model.dart';
import '../../data/repositories/group_repository.dart';
import '../../data/services/group_api_service.dart';
import 'group_advances_state.dart';

final groupAdvancesProvider = StateNotifierProvider.autoDispose
    .family<GroupAdvancesNotifier, GroupAdvancesState, GroupAdvancesParams>(
  (ref, params) => GroupAdvancesNotifier(
    token: params.token,
    group: params.group,
  ),
);

class GroupAdvancesParams {
  final String token;
  final GroupModel group;

  const GroupAdvancesParams({
    required this.token,
    required this.group,
  });

  @override
  bool operator ==(Object other) {
    return other is GroupAdvancesParams &&
        other.token == token &&
        other.group.groupId == group.groupId;
  }

  @override
  int get hashCode => Object.hash(token, group.groupId);
}

class GroupAdvancesNotifier extends StateNotifier<GroupAdvancesState> {
  final String token;
  final GroupModel group;
  final GroupRepository repository = GroupRepository(GroupApiService());

  GroupAdvancesNotifier({
    required this.token,
    required this.group,
  }) : super(const GroupAdvancesState());

  String safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String clean(dynamic value, {String fallback = ''}) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return fallback;
    final lower = text.toLowerCase();
    if (lower == 'null' || lower == 'undefined') {
      return fallback;
    }
    return text;
  }

  String statusOf(GroupAdvanceModel advance) {
    final a = advance as dynamic;
    return clean(a.status).toUpperCase();
  }

  int amountOf(GroupAdvanceModel advance) {
    final a = advance as dynamic;
    final raw = a.amount;
    if (raw is num) return raw.toInt();
    return int.tryParse(clean(raw)) ?? 0;
  }

  int requiredSignaturesOf(GroupAdvanceModel advance) {
    final a = advance as dynamic;
    final raw = a.requiredSignatures;
    if (raw is num) return raw.toInt();
    return int.tryParse(clean(raw)) ?? 0;
  }

  int approvedSignaturesOf(GroupAdvanceModel advance) {
    final a = advance as dynamic;
    final signatures = a.signatures;
    if (signatures is! List) return 0;

    int count = 0;
    for (final item in signatures) {
      final status = clean((item as dynamic).status).toUpperCase();
      if (status == 'APPROVED') {
        count += 1;
      }
    }
    return count;
  }

  String requestTypeOf(GroupAdvanceModel advance) {
    final a = advance as dynamic;
    return clean(a.requestType).toUpperCase();
  }

  String releaseMethodOf(GroupAdvanceModel advance) {
    final a = advance as dynamic;
    return clean(a.releaseMethod).toUpperCase();
  }

  Future<void> load() async {
    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      final result = await repository.getAdvances(
        token: token,
        groupId: group.groupId,
      );

      state = state.copyWith(
        loading: false,
        advances: result,
      );
    } catch (e) {
      String message;

      if (e is ApiException) {
        final code = (e.code ?? '').trim().toUpperCase();

        switch (code) {
          case 'KYC_LOCKED':
          case 'KYC_REQUIRED':
            message = '__KYC_REQUIRED__';
            break;
          case 'UNAUTHENTICATED':
            message = 'Votre session a expiré. Veuillez vous reconnecter.';
            break;
          case 'FORBIDDEN':
            message = 'Vous n’avez pas accès à cette page.';
            break;
          default:
            message = e.message.trim().isNotEmpty
                ? e.message.trim()
                : 'Impossible de charger les avances.';
        }
      } else {
        message = e.toString().replaceFirst('Exception: ', '').trim();
        if (message.isEmpty) {
          message = 'Impossible de charger les avances.';
        }
      }

      state = state.copyWith(
        loading: false,
        error: message,
      );
    }
  }

  void setStatusFilter(String value) {
    state = state.copyWith(statusFilter: value);
  }

  List<GroupAdvanceModel> get filteredAdvances {
    if (state.statusFilter == 'ALL') return state.advances;
    return state.advances
        .where((e) => statusOf(e) == state.statusFilter)
        .toList();
  }

  int get pendingCount =>
      state.advances.where((e) => statusOf(e) == 'PENDING').length;

  int get releasedCount =>
      state.advances.where((e) => statusOf(e) == 'RELEASED').length;

  int get approvedCount =>
      state.advances.where((e) => statusOf(e) == 'APPROVED').length;

  int get totalRequestedAmount {
    int sum = 0;
    for (final item in state.advances) {
      sum += amountOf(item);
    }
    return sum;
  }

  int get totalReleasedAmount {
    int sum = 0;
    for (final item in state.advances) {
      if (statusOf(item) == 'RELEASED') {
        sum += amountOf(item);
      }
    }
    return sum;
  }

  int get avgRequiredSignatures {
    if (state.advances.isEmpty) return 0;
    int sum = 0;
    for (final item in state.advances) {
      sum += requiredSignaturesOf(item);
    }
    return (sum / state.advances.length).round();
  }
}
