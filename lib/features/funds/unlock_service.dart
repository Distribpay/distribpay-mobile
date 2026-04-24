/// Service métier : gestion des déblocages de fonds
abstract class UnlockService {
  /// Initier une demande de déblocage anticipé
  Future<void> requestUnlock({
    required String userId,
    required int amount,
  });

  /// Annuler une demande de déblocage (pendant les 24h)
  Future<void> cancelUnlock(String unlockId);

  /// Vérifier si une demande est encore en attente
  Future<bool> isUnlockPending(String unlockId);
}