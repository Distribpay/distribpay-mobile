import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/api/api_exception.dart';
import 'package:distribpay/core/auth/auto_login_service.dart';

import '../../data/models/group_model.dart';
import 'group_home_state.dart';

final groupHomeProvider =
    StateNotifierProvider<GroupHomeNotifier, GroupHomeState>(
  (ref) => GroupHomeNotifier(),
);

class GroupHomeNotifier extends StateNotifier<GroupHomeState> {
  GroupHomeNotifier() : super(GroupHomeState.initial());

  DateTime? _lastBootstrapAt;
  bool _bootstrapping = false;

  String _cleanError(Object error) {
    if (error is ApiException) {
      final code = (error.code ?? '').trim().toUpperCase();
      final message = error.message.trim();

      if (message.isNotEmpty) {
        if (code == 'TOO_MANY_REQUESTS') {
          return 'Trop de requêtes en peu de temps. Réessayez dans quelques secondes.';
        }
        return message;
      }

      if (code.isNotEmpty) {
        if (code == 'SESSION_EXPIRED') {
          return 'Votre session a expiré. Veuillez vous reconnecter.';
        }
        if (code == 'TOO_MANY_REQUESTS') {
          return 'Trop de requêtes en peu de temps. Réessayez dans quelques secondes.';
        }
        return code;
      }
    }

    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    if (raw == 'SESSION_EXPIRED') {
      return 'Votre session a expiré. Veuillez vous reconnecter.';
    }

    if (raw == 'TOO_MANY_REQUESTS') {
      return 'Trop de requêtes en peu de temps. Réessayez dans quelques secondes.';
    }

    return raw.isEmpty ? 'Une erreur est survenue.' : raw;
  }

  String prettyKycStatus(String value) {
    switch (value.trim().toLowerCase()) {
      case 'approved':
        return 'APPROUVÉ';
      case 'pending':
        return 'EN ATTENTE';
      case 'rejected':
        return 'REJETÉ';
      case 'none':
      default:
        return 'NON VÉRIFIÉ';
    }
  }

  GroupModel? extractCreatedGroup(dynamic result) {
    if (result == null) return null;

    if (result is GroupModel) {
      return result;
    }

    if (result is Map<String, dynamic>) {
      try {
        return GroupModel.fromJson(result);
      } catch (_) {
        return null;
      }
    }

    if (result is Map) {
      try {
        return GroupModel.fromJson(Map<String, dynamic>.from(result));
      } catch (_) {
        return null;
      }
    }

    return null;
  }

  bool _shouldSkipFrequentBootstrap({bool force = false}) {
    if (force) return false;

    final now = DateTime.now();

    if (_lastBootstrapAt == null) {
      _lastBootstrapAt = now;
      return false;
    }

    final diff = now.difference(_lastBootstrapAt!);
    if (diff.inSeconds < 4) {
      return true;
    }

    _lastBootstrapAt = now;
    return false;
  }

  Future<void> bootstrap({bool force = false}) async {
    if (_bootstrapping) return;

    if (_shouldSkipFrequentBootstrap(force: force)) {
      return;
    }

    _bootstrapping = true;

    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      final token = await ApiClient.getAccessToken();

      if (token == null || token.trim().isEmpty) {
        state = state.copyWith(
          isLoading: false,
          token: null,
          groups: const <GroupModel>[],
          isKycApproved: false,
          kycStatus: 'none',
          error: 'Session introuvable',
        );
        return;
      }

      final trimmedToken = token.trim();

      final groupsData = await ApiClient.get(
        '/groups',
        token: trimmedToken,
      );

      final List<dynamic> rawItems =
          (groupsData['items'] as List<dynamic>?) ?? const <dynamic>[];

      final List<GroupModel> groups = rawItems
          .map(
            (item) => GroupModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();

      final storedKycStatus =
          (await AutoLoginService.getKycStatus()).trim().toLowerCase();

      final storedKycApproved = await AutoLoginService.isKycApproved();

      state = state.copyWith(
        isLoading: false,
        token: trimmedToken,
        groups: groups,
        isKycApproved: storedKycApproved,
        kycStatus: storedKycStatus.isEmpty ? 'none' : storedKycStatus,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        groups: const <GroupModel>[],
        error: _cleanError(e),
      );
    } finally {
      _bootstrapping = false;
    }
  }

  Future<void> refreshGroupsOnly() async {
    await bootstrap(force: true);
  }

  void prependOrReplaceGroup(GroupModel group) {
    final updated = [
      group,
      ...state.groups.where(
        (g) =>
            g.groupId.trim().toUpperCase() !=
            group.groupId.trim().toUpperCase(),
      ),
    ];

    state = state.copyWith(groups: updated);
  }
}
