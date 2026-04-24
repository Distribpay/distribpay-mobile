import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:distribpay/features/funds/vault/vault_service.dart';

class VaultActionButton extends StatelessWidget {
  final VoidCallback? onTapCreateLock;
  final VoidCallback? onTapUnlockFlexible;

  const VaultActionButton({
    super.key,
    this.onTapCreateLock,
    this.onTapUnlockFlexible,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<VaultService>(
      builder: (context, vault, _) {
        final isBusy = vault.busy;
        final hasFlexibleFunds = vault.flexibleFcfa > 0;
        final hasPendingUnlock = vault.pendingUnlock != null;

        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isBusy
                      ? null
                      : () {
                          if (onTapCreateLock != null) {
                            onTapCreateLock!();
                            return;
                          }

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Action de blocage à brancher depuis VaultScreen.',
                              ),
                            ),
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5F9CFF),
                    disabledBackgroundColor:
                        const Color(0xFF5F9CFF).withValues(alpha: 0.35),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: isBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.lock_outline_rounded, size: 18),
                            SizedBox(width: 10),
                            Text(
                              'Nouveau blocage',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: (!isBusy && hasFlexibleFunds)
                      ? () {
                          if (onTapUnlockFlexible != null) {
                            onTapUnlockFlexible!();
                            return;
                          }

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Déblocage flexible à brancher depuis VaultScreen.',
                              ),
                            ),
                          );
                        }
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: hasPendingUnlock
                        ? const Color(0xFF8FD3FF)
                        : Colors.white,
                    side: BorderSide(
                      color: (hasFlexibleFunds
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.30))
                          .withValues(alpha: 0.14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        hasPendingUnlock
                            ? Icons.schedule_rounded
                            : Icons.lock_open_rounded,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        hasPendingUnlock
                            ? 'Déblocage en cours'
                            : 'Déblocage flexible',
                        style: const TextStyle(
                          fontSize: 14.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C1E),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Text(
                  hasPendingUnlock
                      ? 'Une demande de déblocage flexible est déjà en attente. Vous pouvez la consulter ou l’annuler.'
                      : 'Créez un nouveau blocage strict ou flexible, puis consultez vos lignes de blocage et vos dates de déblocage.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontSize: 11.8,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
