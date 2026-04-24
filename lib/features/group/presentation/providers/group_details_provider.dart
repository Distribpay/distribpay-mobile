import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/group_model.dart';
import '../../data/repositories/group_repository.dart';
import '../../data/services/group_api_service.dart';

final groupDetailsExpandedProvider =
    StateProvider.family.autoDispose<bool, String>(
  (ref, groupId) => false,
);

class GroupDetailsParams {
  final String token;
  final String groupId;

  const GroupDetailsParams({
    required this.token,
    required this.groupId,
  });

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is GroupDetailsParams &&
            runtimeType == other.runtimeType &&
            token == other.token &&
            groupId == other.groupId;
  }

  @override
  int get hashCode => Object.hash(token, groupId);
}

final groupDetailsRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepository(GroupApiService());
});

final groupDetailsProvider = FutureProvider.autoDispose
    .family<GroupModel, GroupDetailsParams>((ref, params) async {
  final repository = ref.read(groupDetailsRepositoryProvider);

  return repository.getGroupDetails(
    token: params.token,
    groupId: params.groupId,
  );
});
