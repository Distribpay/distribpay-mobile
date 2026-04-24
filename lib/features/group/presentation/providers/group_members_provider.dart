import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/api/api_exception.dart';

import '../../data/models/group_model.dart';
import 'group_members_state.dart';

final groupMembersProvider = StateNotifierProvider.autoDispose
    .family<GroupMembersNotifier, GroupMembersState, GroupMembersParams>(
  (ref, params) => GroupMembersNotifier(
    token: params.token,
    group: params.group,
  ),
);

class GroupMembersParams {
  final String token;
  final GroupModel group;

  const GroupMembersParams({
    required this.token,
    required this.group,
  });

  @override
  bool operator ==(Object other) {
    return other is GroupMembersParams &&
        other.token == token &&
        other.group.groupId == group.groupId;
  }

  @override
  int get hashCode => Object.hash(token, group.groupId);
}

class GroupMembersNotifier extends StateNotifier<GroupMembersState> {
  final String token;
  final GroupModel group;

  GroupMembersNotifier({
    required this.token,
    required this.group,
  }) : super(const GroupMembersState());

  String safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return null;
  }

  List<Map<String, dynamic>> _asMapList(dynamic value) {
    if (value is! List) return const [];

    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  String cleanError(Object error) {
    if (error is ApiException) {
      final code = (error.code ?? '').trim().toUpperCase();
      final message = error.message.trim();

      switch (code) {
        case 'UNAUTHENTICATED':
          return 'Votre session a expiré. Veuillez vous reconnecter.';
        case 'GROUP_NOT_FOUND':
          return 'Groupe introuvable.';
        case 'INVITE_NOT_AVAILABLE':
          return 'Aucun lien d’invitation disponible.';
        case 'FORBIDDEN':
          return 'Vous n’êtes pas autorisé à effectuer cette action.';
        case 'GROUP_FULL':
          return 'Le groupe est déjà complet.';
        case 'INVITE_DISABLED':
          return 'Cette invitation est désactivée.';
        case 'INVITE_EXPIRED':
          return 'Cette invitation a expiré.';
        case 'MEMBER_NOT_FOUND':
          return 'Membre introuvable.';
        case 'INVALID_ROLE':
          return 'Rôle invalide.';
        case 'CANNOT_CHANGE_OWN_ROLE':
          return 'Vous ne pouvez pas modifier votre propre rôle.';
      }

      if (message.isNotEmpty) {
        return message;
      }
    }

    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    return raw.isEmpty ? 'Une erreur est survenue.' : raw;
  }

  DateTime? parseDate(dynamic value) {
    if (value == null) return null;
    final raw = value.toString().trim();
    if (raw.isEmpty || raw.toLowerCase() == 'null') return null;
    return DateTime.tryParse(raw);
  }

  Future<String?> fetchInviteLink({bool silent = false}) async {
    try {
      final data = await ApiClient.get(
        '/groups/${group.groupId}/invite/share',
        token: token,
      );

      final invite = _asMap(data['invite']) ?? <String, dynamic>{};

      final link = safeText(
        invite['link']?.toString() ??
            invite['url']?.toString() ??
            invite['inviteUrl']?.toString(),
        fallback: '',
      );

      if (link.isNotEmpty) {
        state = state.copyWith(shareInviteLink: link);
        return link;
      }
    } catch (e) {
      if (!silent) rethrow;
    }

    final fallbackLink = safeText(
      state.invite?['link']?.toString() ??
          state.invite?['url']?.toString() ??
          state.invite?['inviteUrl']?.toString(),
      fallback: '',
    );

    if (fallbackLink.isNotEmpty) {
      state = state.copyWith(shareInviteLink: fallbackLink);
      return fallbackLink;
    }

    return null;
  }

  Future<void> load() async {
    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      final response = await ApiClient.get(
        '/groups/${group.groupId}',
        token: token,
      );

      final groupMap = _asMap(response['group']) ?? <String, dynamic>{};
      final members = _asMapList(groupMap['members']);
      final invite = _asMap(groupMap['invite']);

      state = state.copyWith(
        groupData: groupMap,
        members: members,
        invite: invite,
        clearError: true,
      );

      await fetchInviteLink(silent: true);

      state = state.copyWith(
        loading: false,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: cleanError(e),
      );
    }
  }

  Future<void> regenerateInvite() async {
    await ApiClient.post(
      '/groups/${group.groupId}/invite/regenerate',
      token: token,
      body: {},
    );

    await load();
  }

  Future<String?> copyInviteLink() async {
    if (state.copyingLink) return null;

    state = state.copyWith(copyingLink: true);

    try {
      final inviteLink = state.shareInviteLink.isNotEmpty
          ? state.shareInviteLink
          : await fetchInviteLink();

      if (inviteLink == null || inviteLink.isEmpty) {
        return null;
      }

      await Clipboard.setData(ClipboardData(text: inviteLink));
      return inviteLink;
    } finally {
      state = state.copyWith(copyingLink: false);
    }
  }

  Future<void> updateMemberRole({
    required String userId,
    required String role,
  }) async {
    final normalizedUserId = userId.trim();
    final normalizedRole = role.trim().toUpperCase();

    if (normalizedUserId.isEmpty) {
      throw Exception('Membre introuvable.');
    }

    if (normalizedRole.isEmpty) {
      throw Exception('Rôle invalide.');
    }

    state = state.copyWith(
      updatingRole: true,
      clearError: true,
    );

    try {
      await ApiClient.patch(
        '/groups/${group.groupId}/members/$normalizedUserId/role',
        token: token,
        body: {
          'role': normalizedRole,
        },
      );

      await load();

      state = state.copyWith(
        updatingRole: false,
      );
    } catch (e) {
      state = state.copyWith(
        updatingRole: false,
        error: cleanError(e),
      );
      rethrow;
    }
  }
}
