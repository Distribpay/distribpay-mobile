abstract class UnlockService {
  /// Annule une demande de déblocage anticipé
  Future<void> cancelUnlockRequest({
    required String userId,
  });

  /// Finalise le déblocage après 24h
  Future<void> finalizeUnlock({
    required String userId,
  });
}
