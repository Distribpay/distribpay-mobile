import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/core/api/api_exception.dart';

import 'group_create_state.dart';

final groupCreateProvider =
    StateNotifierProvider.autoDispose<GroupCreateNotifier, GroupCreateState>(
  (ref) => GroupCreateNotifier(),
);

class GroupCreateNotifier extends StateNotifier<GroupCreateState> {
  GroupCreateNotifier() : super(const GroupCreateState());

  void setGroupType(String value) {
    state = state.copyWith(groupType: value);
  }

  void setName(String value) {
    state = state.copyWith(name: value);
  }

  void setDescription(String value) {
    state = state.copyWith(description: value);
  }

  void setMaxMembers(String value) {
    state = state.copyWith(maxMembers: value);
  }

  void setContributionAmount(String value) {
    state = state.copyWith(contributionAmount: value);
  }

  void setPayoutAmount(String value) {
    state = state.copyWith(payoutAmount: value);
  }

  void setPayoutDate(DateTime? value) {
    state = state.copyWith(payoutDate: value);
  }

  void setSubmitting(bool value) {
    state = state.copyWith(submitting: value);
  }

  String? requiredText(String? value, {String label = 'Champ'}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$label requis';
    return null;
  }

  String? positiveIntValidator(String? value, {required String label}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$label requis';

    final n = int.tryParse(v);
    if (n == null || n <= 0) {
      return '$label invalide';
    }

    return null;
  }

  String? maxMembersValidator(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Nombre maximum requis';

    final n = int.tryParse(v);
    if (n == null || n < 2) {
      return 'Minimum 2 membres';
    }

    if (n > 500) {
      return 'Maximum 500 membres';
    }

    return null;
  }

  bool isKycError(Object error) {
    if (error is ApiException) {
      final code = (error.code ?? '').trim().toUpperCase();
      return code == 'KYC_REQUIRED' || code == 'KYC_LOCKED';
    }

    final raw =
        error.toString().replaceFirst('Exception: ', '').trim().toUpperCase();
    return raw == 'KYC_REQUIRED' || raw == 'KYC_LOCKED';
  }

  String cleanError(Object error) {
    if (error is ApiException) {
      final code = (error.code ?? '').trim().toUpperCase();
      final message = error.message.trim();

      if (code == 'KYC_REQUIRED' || code == 'KYC_LOCKED') {
        return 'Veuillez effectuer votre vérification KYC avant de créer un groupe.';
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

  String formatDate(DateTime? date) {
    if (date == null) return 'Choisir une date';
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final yyyy = date.year.toString();
    return '$dd/$mm/$yyyy';
  }

  Future<Map<String, dynamic>> submit() async {
    setSubmitting(true);

    try {
      final selectedPayoutDate = state.payoutDate;

      if (selectedPayoutDate == null) {
        throw Exception('Veuillez choisir une date de décaissement');
      }

      final payload = <String, dynamic>{
        'type': state.groupType,
        'name': state.name.trim(),
        'description':
            state.description.trim().isEmpty ? null : state.description.trim(),
        'payoutDate': selectedPayoutDate.toIso8601String(),
        'maxMembers': int.parse(state.maxMembers.trim()),
        'contributionAmount': int.parse(state.contributionAmount.trim()),
        'payoutAmountPerCycle': int.parse(state.payoutAmount.trim()),
      };

      final data = await ApiClient.post(
        '/groups',
        body: payload,
      );

      final dynamic rawGroup = data['group'] ?? data['data']?['group'];

      final Map<String, dynamic> createdGroup = rawGroup is Map<String, dynamic>
          ? rawGroup
          : Map<String, dynamic>.from(
              rawGroup is Map ? rawGroup : <String, dynamic>{},
            );

      return createdGroup;
    } finally {
      setSubmitting(false);
    }
  }
}
