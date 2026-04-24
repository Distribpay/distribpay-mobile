import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/group_journal_event_model.dart';
import '../../data/models/group_model.dart';
import '../../data/services/group_journal_api_service.dart';

class GroupJournalPreviewParams {
  final String token;
  final GroupModel group;

  const GroupJournalPreviewParams({
    required this.token,
    required this.group,
  });

  String get _refreshSignature {
    return [
      group.groupId,
      group.status,
      group.releaseMode ?? '',
      group.currentCycleNumber.toString(),
      group.currentCycleCollectedAmount.toString(),
      group.currentCycleExpectedAmount.toString(),
      group.cycleCount?.toString() ?? '',
      group.firstBeneficiaryUserId ?? '',
      group.tontineStartDate ?? '',
      group.tontineEndDate ?? '',
      group.autoDisbursementEnabled.toString(),
      group.scheduleConfigured.toString(),
      group.beneficiaryOrderUserIds.join('|'),
      group.members.length.toString(),
    ].join('::');
  }

  @override
  bool operator ==(Object other) {
    return other is GroupJournalPreviewParams &&
        other.token == token &&
        other._refreshSignature == _refreshSignature;
  }

  @override
  int get hashCode => Object.hash(token, _refreshSignature);
}

final groupJournalPreviewProvider = FutureProvider.autoDispose
    .family<List<GroupJournalEventModel>, GroupJournalPreviewParams>(
  (ref, params) async {
    final api = GroupJournalApiService();

    final items = await api.getPreview(
      token: params.token,
      groupId: params.group.groupId,
      limit: 5,
    );

    return items;
  },
);
