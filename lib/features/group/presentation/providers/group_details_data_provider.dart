import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/group_model.dart';
import '../../data/repositories/group_repository.dart';
import '../../data/services/group_api_service.dart';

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
            token == other.token &&
            groupId == other.groupId;
  }

  @override
  int get hashCode => Object.hash(token, groupId);
}

final groupRepositoryProvider = Provider<GroupRepository>(
  (ref) => GroupRepository(GroupApiService()),
);

final groupDetailsProvider = FutureProvider.autoDispose
    .family<GroupModel, GroupDetailsParams>((ref, params) async {
  final repository = ref.read(groupRepositoryProvider);

  return repository.getGroupDetails(
    token: params.token,
    groupId: params.groupId,
  );
});
