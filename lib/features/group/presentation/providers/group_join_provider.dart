import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/api/api_exception.dart';

import 'group_join_state.dart';

final groupJoinProvider =
    StateNotifierProvider.autoDispose<GroupJoinNotifier, GroupJoinState>(
  (ref) => GroupJoinNotifier(),
);

class GroupJoinNotifier extends StateNotifier<GroupJoinState> {
  GroupJoinNotifier() : super(const GroupJoinState());

  String? tokenValidator(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'Lien ou token requis';
    }
    if (extractToken(v).length < 4) {
      return 'Valeur trop courte';
    }
    return null;
  }

  String extractToken(String input) {
    final raw = input.trim();
    if (raw.isEmpty) return '';

    final uri = Uri.tryParse(raw);

    if (uri != null) {
      final tokenFromQuery = (uri.queryParameters['token'] ?? '').trim();
      if (tokenFromQuery.isNotEmpty) {
        return tokenFromQuery;
      }

      final segments = uri.pathSegments;
      if (segments.isNotEmpty) {
        final last = segments.last.trim();
        if (last.isNotEmpty &&
            last.toLowerCase() != 'join' &&
            last.toLowerCase() != 'preview') {
          return last;
        }
      }
    }

    return raw.replaceAll(' ', '').trim();
  }

  bool isKycError(ApiException error) {
    final code = (error.code ?? '').trim().toUpperCase();
    final message = error.message.trim().toUpperCase();

    return code == 'KYC_REQUIRED' ||
        code == 'KYC_LOCKED' ||
        message.contains('KYC_REQUIRED') ||
        message.contains('KYC_LOCKED');
  }

  String cleanError(Object error) {
    if (error is ApiException) {
      final code = (error.code ?? '').trim().toUpperCase();
      final message = error.message.trim();

      switch (code) {
        case 'KYC_REQUIRED':
        case 'KYC_LOCKED':
          return 'Veuillez effectuer votre vérification KYC avant de rejoindre un groupe.';
        case 'GROUP_RULES_ACCEPTANCE_REQUIRED':
          return 'Veuillez accepter toutes les règles et conditions du groupe.';
        case 'INVITE_EXPIRED':
        case 'INVALID_INVITE':
          return 'Ce lien d’invitation est invalide ou expiré.';
        case 'INVITE_DISABLED':
          return 'Cette invitation n’est plus active.';
        case 'GROUP_FULL':
          return 'Ce groupe est déjà complet.';
        case 'ALREADY_GROUP_MEMBER':
        case 'ALREADY_MEMBER':
          return 'Vous êtes déjà membre de ce groupe.';
        case 'INVITE_NOT_FOUND':
        case 'INVALID_INVITE_TOKEN':
          return 'Invitation introuvable.';
        case 'GROUP_NOT_JOINABLE':
          return 'Ce groupe ne peut pas être rejoint pour le moment.';
        case 'UNAUTHENTICATED':
          return 'Votre session a expiré. Veuillez vous reconnecter.';
      }

      if (message.isNotEmpty) {
        return message;
      }

      if (code.isNotEmpty) {
        return code;
      }
    }

    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    if (raw == 'SESSION_EXPIRED') {
      return 'Votre session a expiré. Veuillez vous reconnecter.';
    }

    return raw.isEmpty ? 'Une erreur est survenue.' : raw;
  }

  void resetPreviewAndPolicies() {
    state = state.resetPreviewAndPolicies();
  }

  void setAcceptRules(bool value) {
    state = state.copyWith(acceptRules: value);
  }

  void setAcceptUsagePolicy(bool value) {
    state = state.copyWith(acceptUsagePolicy: value);
  }

  void setAcceptCodeOfConduct(bool value) {
    state = state.copyWith(acceptCodeOfConduct: value);
  }

  void setAcceptSanctions(bool value) {
    state = state.copyWith(acceptSanctions: value);
  }

  void setAcceptExitProcedure(bool value) {
    state = state.copyWith(acceptExitProcedure: value);
  }

  void setAcceptExclusionProcedure(bool value) {
    state = state.copyWith(acceptExclusionProcedure: value);
  }

  Map<String, dynamic> normalizePreviewPayload(Map<String, dynamic> data) {
    final rawGroup = data['group'];
    final rawInvite = data['invite'];

    if (rawGroup is Map<String, dynamic>) {
      return rawGroup;
    }

    if (rawGroup is Map) {
      return Map<String, dynamic>.from(rawGroup);
    }

    if (rawInvite is Map<String, dynamic>) {
      return {
        'groupId': rawInvite['groupId'],
        'name': rawInvite['name'],
        'description': rawInvite['description'],
        'type': rawInvite['type'],
        'status': rawInvite['status'],
        'membersCount': rawInvite['membersCount'],
        'maxMembers': rawInvite['maxMembers'],
        'isFull': rawInvite['isFull'],
        'isJoinable': rawInvite['joinable'],
        'alreadyMember': rawInvite['alreadyMember'],
        'invite': {
          'joinMode': rawInvite['joinMode'],
          'inviteExpiresAt': rawInvite['expiresAt'],
          'expired': rawInvite['isExpired'],
          'linkActive': rawInvite['linkActive'],
        },
        'rules': {
          'acceptanceRequiredToJoin':
              rawInvite['acceptanceRequiredToJoin'] == true,
        },
      };
    }

    if (rawInvite is Map) {
      final invite = Map<String, dynamic>.from(rawInvite);
      return {
        'groupId': invite['groupId'],
        'name': invite['name'],
        'description': invite['description'],
        'type': invite['type'],
        'status': invite['status'],
        'membersCount': invite['membersCount'],
        'maxMembers': invite['maxMembers'],
        'isFull': invite['isFull'],
        'isJoinable': invite['joinable'],
        'alreadyMember': invite['alreadyMember'],
        'invite': {
          'joinMode': invite['joinMode'],
          'inviteExpiresAt': invite['expiresAt'],
          'expired': invite['isExpired'],
          'linkActive': invite['linkActive'],
        },
        'rules': {
          'acceptanceRequiredToJoin':
              invite['acceptanceRequiredToJoin'] == true,
        },
      };
    }

    return <String, dynamic>{};
  }

  Future<void> previewInvite(String rawInput) async {
    final token = extractToken(rawInput);

    print('=== GROUP JOIN PREVIEW START ===');
    print('rawInput = $rawInput');
    print('token = $token');

    state = state.copyWith(
      previewLoading: true,
      clearPreviewError: true,
      clearInvitePreview: true,
    );

    try {
      final data = await ApiClient.get('/groups/join/$token/preview');

      print('=== GROUP JOIN PREVIEW RAW RESPONSE ===');
      print(data);

      final normalized = normalizePreviewPayload(
        Map<String, dynamic>.from(data),
      );

      print('=== GROUP JOIN PREVIEW NORMALIZED ===');
      print(normalized);

      state = state.copyWith(
        previewLoading: false,
        invitePreview: normalized,
      );
    } catch (e) {
      print('=== GROUP JOIN PREVIEW ERROR ===');
      print(e);

      state = state.copyWith(
        previewLoading: false,
        previewError: cleanError(e),
      );
    }
  }

  Future<Map<String, dynamic>> submit(String rawInput) async {
    final token = extractToken(rawInput);

    print('=== GROUP JOIN SUBMIT START ===');
    print('rawInput = $rawInput');
    print('token = $token');
    print({
      'acceptRules': state.acceptRules,
      'acceptUsagePolicy': state.acceptUsagePolicy,
      'acceptCodeOfConduct': state.acceptCodeOfConduct,
      'acceptSanctions': state.acceptSanctions,
      'acceptExitProcedure': state.acceptExitProcedure,
      'acceptExclusionProcedure': state.acceptExclusionProcedure,
    });

    state = state.copyWith(submitting: true);

    try {
      final data = await ApiClient.post(
        '/groups/join/$token',
        body: {
          'acceptRules': state.acceptRules,
          'acceptUsagePolicy': state.acceptUsagePolicy,
          'acceptCodeOfConduct': state.acceptCodeOfConduct,
          'acceptSanctions': state.acceptSanctions,
          'acceptExitProcedure': state.acceptExitProcedure,
          'acceptExclusionProcedure': state.acceptExclusionProcedure,
        },
      );

      print('=== GROUP JOIN SUBMIT RAW RESPONSE ===');
      print(data);

      final dynamic rawGroup = data['group'];
      final Map<String, dynamic> joinedGroup = rawGroup is Map<String, dynamic>
          ? rawGroup
          : Map<String, dynamic>.from(
              rawGroup is Map ? rawGroup : <String, dynamic>{},
            );

      state = state.copyWith(submitting: false);
      return joinedGroup;
    } catch (e) {
      print('=== GROUP JOIN SUBMIT ERROR ===');
      print(e);

      state = state.copyWith(submitting: false);
      rethrow;
    }
  }
}
