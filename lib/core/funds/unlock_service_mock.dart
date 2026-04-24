import 'dart:async';
import 'unlock_service.dart';

class UnlockServiceMock implements UnlockService {
  @override
  Future<void> cancelUnlockRequest({
    required String userId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));
    // ignore: avoid_print
    print('❌ [MOCK] Déblocage annulé pour $userId');
  }

  @override
  Future<void> finalizeUnlock({
    required String userId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));
    // ignore: avoid_print
    print('✅ [MOCK] Déblocage finalisé pour $userId');
  }
}
