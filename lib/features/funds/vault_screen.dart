import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:distribpay/features/funds/vault/vault_api_service.dart';
import 'package:distribpay/features/funds/vault/vault_service.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

enum _VaultTopTab {
  current,
  history,
  all,
}

enum _VaultTypeTab {
  all,
  strict,
  flexible,
}

class _VaultThemePalette {
  final bool isDark;

  const _VaultThemePalette({
    required this.isDark,
  });

  static const LinearGradient topGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF8B7CFF),
      Color(0xFF5B4BDB),
      Color(0xFF24124D),
    ],
  );

  Color get screenBottom => isDark ? const Color(0xFF07090F) : Colors.white;

  Color get card => isDark
      ? const Color(0xFF0F1524).withValues(alpha: 0.72)
      : Colors.white.withValues(alpha: 0.78);

  Color get cardSoft => isDark
      ? const Color(0xFF10182A).withValues(alpha: 0.68)
      : Colors.white.withValues(alpha: 0.72);

  Color get inputFill =>
      isDark ? const Color(0xFF191B20) : const Color(0xFFF0F3F9);

  Color get pendingCard => isDark
      ? const Color(0xFF121B28).withValues(alpha: 0.78)
      : const Color(0xFFEAF3FF);

  Color get chip => isDark
      ? Colors.white.withValues(alpha: 0.045)
      : const Color(0xFFF2F4F8).withValues(alpha: 0.88);

  Color get border =>
      isDark ? Colors.white.withValues(alpha: 0.07) : const Color(0xFFDEE3EC);

  Color get divider =>
      isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE2E8F0);

  Color get textPrimary => isDark ? Colors.white : const Color(0xFF111827);

  Color get textSecondary =>
      isDark ? Colors.white.withValues(alpha: 0.68) : const Color(0xFF6B7280);

  Color get textSoft =>
      isDark ? Colors.white.withValues(alpha: 0.56) : const Color(0xFF7C8798);

  Color get heroGlass => isDark
      ? Colors.white.withValues(alpha: 0.07)
      : Colors.white.withValues(alpha: 0.18);

  Color get heroGlassBorder =>
      Colors.white.withValues(alpha: isDark ? 0.14 : 0.26);

  Color get appBarIcon => Colors.white;
  Color get appBarSubtitle => Colors.white.withValues(alpha: 0.76);

  Color get glow => const Color(0xFF8B7CFF).withValues(alpha: 0.32);
}

class _VaultScreenState extends State<VaultScreen> {
  _VaultTopTab _topTab = _VaultTopTab.current;
  _VaultTypeTab _typeTab = _VaultTypeTab.all;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      await context.read<VaultService>().loadAll();
    });
  }

  Future<void> _confirmCancelPending(BuildContext context) async {
    final palette = _VaultThemePalette(
      isDark: Theme.of(context).brightness == Brightness.dark,
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: palette.cardSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Text(
          'Annuler la demande ?',
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'La demande de déblocage flexible en attente sera annulée.',
          style: TextStyle(
            color: palette.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w400,
            height: 1.35,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Retour'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Annuler',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (ok != true || !context.mounted) return;

    try {
      await context.read<VaultService>().cancelUnlock();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Demande de déblocage annulée.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _openFlexibleUnlockFlow(BuildContext context) async {
    final vault = context.read<VaultService>();

    if (vault.pendingUnlock != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Une demande de déblocage est déjà en attente.'),
        ),
      );
      return;
    }

    if (vault.activeFlexibleFcfa <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucun fonds flexible disponible.'),
        ),
      );
      return;
    }

    final amount = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ChangeNotifierProvider.value(
          value: vault,
          child: _FlexibleUnlockAmountScreen(
            totalSecuredAmount: vault.strictFcfa + vault.flexibleFcfa,
            flexibleAvailableAmount: vault.activeFlexibleFcfa,
          ),
        ),
      ),
    );

    if (amount == null || amount <= 0 || !context.mounted) return;

    final preview = vault.previewFlexibleUnlock(amount);

    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _FlexibleUnlockPinScreen(
          amount: preview.amount,
          penaltyRate: preview.penaltyRate,
          penaltyAmount: preview.penaltyAmount,
          netAmount: preview.netAmount,
        ),
      ),
    );

    if (!mounted) return;

    await context.read<VaultService>().loadAll();

    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Demande de déblocage flexible enregistrée.'),
        ),
      );
    }
  }

  List<VaultLockItem> _applyTypeFilter(List<VaultLockItem> items) {
    switch (_typeTab) {
      case _VaultTypeTab.all:
        return items;
      case _VaultTypeTab.strict:
        return items.where((e) => e.type == VaultLockType.strict).toList();
      case _VaultTypeTab.flexible:
        return items.where((e) => e.type == VaultLockType.flexible).toList();
    }
  }

  List<VaultLockItem> _activeLocks(VaultService vault) {
    return vault.locks
        .where(
          (e) =>
              e.status == VaultLockStatus.active ||
              e.status == VaultLockStatus.unlockPending,
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<VaultLockItem> _historicalLocks(VaultService vault) {
    return vault.locks
        .where(
          (e) =>
              e.status == VaultLockStatus.unlocked ||
              e.status == VaultLockStatus.cancelled,
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<VaultLockItem> _allLocks(VaultService vault) {
    return List<VaultLockItem>.from(vault.locks)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<VaultLockItem> _resolveDisplayedItems(VaultService vault) {
    switch (_topTab) {
      case _VaultTopTab.current:
        return _applyTypeFilter(_activeLocks(vault));
      case _VaultTopTab.history:
        return _applyTypeFilter(_historicalLocks(vault));
      case _VaultTopTab.all:
        return _applyTypeFilter(_allLocks(vault));
    }
  }

  String _sectionTitle() {
    switch (_topTab) {
      case _VaultTopTab.current:
        switch (_typeTab) {
          case _VaultTypeTab.all:
            return 'Blocages actuels';
          case _VaultTypeTab.strict:
            return 'Stricts actuels';
          case _VaultTypeTab.flexible:
            return 'Flexibles actuels';
        }
      case _VaultTopTab.history:
        switch (_typeTab) {
          case _VaultTypeTab.all:
            return 'Historique';
          case _VaultTypeTab.strict:
            return 'Historique strict';
          case _VaultTypeTab.flexible:
            return 'Historique flexible';
        }
      case _VaultTopTab.all:
        switch (_typeTab) {
          case _VaultTypeTab.all:
            return 'Tous les mouvements';
          case _VaultTypeTab.strict:
            return 'Tous les stricts';
          case _VaultTypeTab.flexible:
            return 'Tous les flexibles';
        }
    }
  }

  String _emptyText() {
    switch (_topTab) {
      case _VaultTopTab.current:
        return 'Aucun blocage actif pour ce filtre.';
      case _VaultTopTab.history:
        return 'Aucun historique disponible pour ce filtre.';
      case _VaultTopTab.all:
        return 'Aucune donnée disponible pour ce filtre.';
    }
  }

  String _topTabLabel(_VaultTopTab value) {
    switch (value) {
      case _VaultTopTab.current:
        return 'Actuels';
      case _VaultTopTab.history:
        return 'Historique';
      case _VaultTopTab.all:
        return 'Tout';
    }
  }

  String _typeTabLabel(_VaultTypeTab value) {
    switch (value) {
      case _VaultTypeTab.all:
        return 'Tous';
      case _VaultTypeTab.strict:
        return 'Strict';
      case _VaultTypeTab.flexible:
        return 'Flexible';
    }
  }

  @override
  Widget build(BuildContext context) {
    final vault = context.watch<VaultService>();
    final displayedItems = _resolveDisplayedItems(vault);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = _VaultThemePalette(isDark: isDark);

    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 390;
    final horizontalPadding = isCompact ? 14.0 : 16.0;

    return Scaffold(
      backgroundColor: palette.screenBottom,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleSpacing: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: palette.appBarIcon,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Votre coffre-fort',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.appBarIcon,
                fontSize: isCompact ? 16.2 : 17,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
            const SizedBox(height: 1.5),
            Text(
              'Épargne sécurisée',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.appBarSubtitle,
                fontSize: isCompact ? 11 : 11.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: vault.busy
                ? null
                : () async {
                    await context.read<VaultService>().loadAll();
                  },
            icon: Icon(
              Icons.refresh_rounded,
              color: palette.appBarIcon,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const _VaultTopThemeBackground(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: RefreshIndicator(
                  onRefresh: () => context.read<VaultService>().loadAll(),
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      8,
                      horizontalPadding,
                      22,
                    ),
                    children: [
                      _CompactHeroCard(
                        strictFcfa: vault.strictFcfa,
                        flexibleFcfa: vault.flexibleFcfa,
                        compact: isCompact,
                        palette: palette,
                      ),
                      const SizedBox(height: 10),
                      _UnlockFlexibleButton(
                        enabled: !vault.busy &&
                            vault.pendingUnlock == null &&
                            vault.activeFlexibleFcfa > 0,
                        onTap: () => _openFlexibleUnlockFlow(context),
                        compact: isCompact,
                      ),
                      if (vault.pendingUnlock != null) ...[
                        const SizedBox(height: 10),
                        _PendingUnlockBanner(
                          pending: vault.pendingUnlock!,
                          remainingHms: vault.remainingHms,
                          onCancel: vault.busy
                              ? null
                              : () => _confirmCancelPending(context),
                          compact: isCompact,
                          palette: palette,
                        ),
                      ],
                      const SizedBox(height: 14),
                      _CompactFiltersRow(
                        compact: isCompact,
                        topLabel: _topTabLabel(_topTab),
                        typeLabel: _typeTabLabel(_typeTab),
                        palette: palette,
                        onSelectTop: (value) {
                          setState(() => _topTab = value);
                        },
                        onSelectType: (value) {
                          setState(() => _typeTab = value);
                        },
                      ),
                      const SizedBox(height: 18),
                      _GlassPanel(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(28),
                          topRight: Radius.circular(28),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          18,
                          horizontalPadding,
                          20,
                        ),
                        child: Column(
                          children: [
                            _SectionHeader(
                              title: _sectionTitle(),
                              count: displayedItems.length,
                              compact: isCompact,
                              palette: palette,
                            ),
                            const SizedBox(height: 8),
                            if (vault.busy && displayedItems.isEmpty)
                              _LoadingCard(palette: palette)
                            else if (displayedItems.isEmpty)
                              _EmptyHistory(
                                text: _emptyText(),
                                palette: palette,
                              )
                            else
                              ...displayedItems.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _VaultTimelineTile(
                                    item: item,
                                    compact: isCompact,
                                    palette: palette,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 16),
                            _VaultInfoCard(
                              compact: isCompact,
                              palette: palette,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/* =====================================================
   ÉCRAN PLEIN — SAISIE MONTANT DÉBLOCAGE FLEXIBLE
===================================================== */

class _FlexibleUnlockAmountScreen extends StatefulWidget {
  final int totalSecuredAmount;
  final int flexibleAvailableAmount;

  const _FlexibleUnlockAmountScreen({
    required this.totalSecuredAmount,
    required this.flexibleAvailableAmount,
  });

  @override
  State<_FlexibleUnlockAmountScreen> createState() =>
      _FlexibleUnlockAmountScreenState();
}

class _FlexibleUnlockAmountScreenState
    extends State<_FlexibleUnlockAmountScreen> {
  final TextEditingController _amountCtrl = TextEditingController();
  int _amount = 0;

  @override
  void initState() {
    super.initState();
    _amountCtrl.addListener(_syncAmount);
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_syncAmount);
    _amountCtrl.dispose();
    super.dispose();
  }

  void _syncAmount() {
    final raw = _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = int.tryParse(raw) ?? 0;

    if (parsed == _amount) return;
    setState(() => _amount = parsed);
  }

  bool get _tooLow => _amount > 0 && _amount < 1000;
  bool get _tooHigh => _amount > widget.flexibleAvailableAmount;
  bool get _canContinue =>
      _amount >= 1000 && _amount <= widget.flexibleAvailableAmount;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = _VaultThemePalette(isDark: isDark);
    final preview = context.read<VaultService>().previewFlexibleUnlock(_amount);

    final screenWidth = MediaQuery.of(context).size.width;
    final compact = screenWidth < 390;
    final tiny = screenWidth < 360;

    final horizontalPadding = tiny ? 12.0 : 14.0;
    final titleFont = tiny ? 15.5 : 16.5;
    final subtitleFont = tiny ? 10.8 : 11.4;

    return Scaffold(
      backgroundColor: palette.screenBottom,
      appBar: AppBar(
        toolbarHeight: compact ? 52 : 56,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leadingWidth: 44,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 19,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Déblocage flexible',
              style: TextStyle(
                color: Colors.white,
                fontSize: titleFont,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              'Récupération anticipée',
              style: TextStyle(
                color: const Color(0xFFC7BFFF),
                fontSize: subtitleFont,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.refresh_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const _VaultTopThemeBackground(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 390),
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    8,
                    horizontalPadding,
                    18,
                  ),
                  children: [
                    _UnlockHeroCard(
                      totalSecuredAmount: widget.totalSecuredAmount,
                      compact: compact,
                      tiny: tiny,
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        Expanded(
                          child: _UnlockMetricCard(
                            icon: Icons.account_balance_wallet_outlined,
                            label: 'Flexible disponible',
                            value: VaultService.fmtFcfa(
                              widget.flexibleAvailableAmount,
                            ),
                            compact: compact,
                            tiny: tiny,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _UnlockMetricCard(
                            icon: Icons.schedule_rounded,
                            label: 'Délai',
                            value: '24h',
                            compact: compact,
                            tiny: tiny,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _UnlockGlassCard(
                      radius: 18,
                      child: Padding(
                        padding: EdgeInsets.all(tiny ? 12 : 13),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Montant à débloquer',
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: tiny ? 14.2 : 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 9),
                            TextField(
                              controller: _amountCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(9),
                              ],
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: tiny ? 20 : 22,
                                fontWeight: FontWeight.w800,
                              ),
                              decoration: InputDecoration(
                                hintText: '0 FCFA',
                                hintStyle: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.34),
                                  fontSize: tiny ? 20 : 22,
                                  fontWeight: FontWeight.w800,
                                ),
                                filled: true,
                                fillColor: const Color(0xFF171B2A)
                                    .withValues(alpha: 0.84),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: tiny ? 12 : 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF9A59FF),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF9A59FF),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFC084FC),
                                    width: 1.3,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              'Disponible : ${VaultService.fmtFcfa(widget.flexibleAvailableAmount)}',
                              style: TextStyle(
                                color: const Color(0xFFC7BFFF),
                                fontSize: tiny ? 10.8 : 11.3,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (_tooLow) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Montant minimum : 1 000 FCFA',
                                style: TextStyle(
                                  color: const Color(0xFFFF8E8E),
                                  fontSize: tiny ? 10.8 : 11.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                            if (_tooHigh) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Le montant dépasse le disponible flexible.',
                                style: TextStyle(
                                  color: const Color(0xFFFF8E8E),
                                  fontSize: tiny ? 10.8 : 11.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _UnlockGlassCard(
                      radius: 18,
                      child: Padding(
                        padding: EdgeInsets.all(tiny ? 12 : 13),
                        child: Column(
                          children: [
                            _UnlockLine(
                              label: 'Pénalité',
                              value: VaultService.fmtPercent(
                                preview.penaltyRate,
                              ),
                              palette: palette,
                              compact: compact,
                              tiny: tiny,
                            ),
                            const SizedBox(height: 9),
                            Container(
                              height: 1,
                              color: palette.divider,
                            ),
                            const SizedBox(height: 9),
                            _UnlockLine(
                              label: 'Net estimé',
                              value: VaultService.fmtFcfa(preview.netAmount),
                              valueColor: const Color(0xFF6EF58B),
                              palette: palette,
                              compact: compact,
                              tiny: tiny,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _UnlockInfoBanner(
                      palette: palette,
                      compact: compact,
                      tiny: tiny,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: tiny ? 44 : 46,
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.14),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              child: Text(
                                'Retour',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: tiny ? 12.5 : 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: tiny ? 44 : 46,
                            child: ElevatedButton(
                              onPressed: _canContinue
                                  ? () => Navigator.of(context).pop(_amount)
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF7C3AED),
                                disabledBackgroundColor: const Color(0xFF7C3AED)
                                    .withValues(alpha: 0.34),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              child: Text(
                                'Continuer',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: tiny ? 12.5 : 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/* =====================================================
   ÉCRAN PLEIN — CONFIRMATION PIN
===================================================== */

class _FlexibleUnlockPinScreen extends StatefulWidget {
  final int amount;
  final double penaltyRate;
  final int penaltyAmount;
  final int netAmount;

  const _FlexibleUnlockPinScreen({
    required this.amount,
    required this.penaltyRate,
    required this.penaltyAmount,
    required this.netAmount,
  });

  @override
  State<_FlexibleUnlockPinScreen> createState() =>
      _FlexibleUnlockPinScreenState();
}

class _FlexibleUnlockPinScreenState extends State<_FlexibleUnlockPinScreen> {
  final TextEditingController _pinCtrl = TextEditingController();

  bool _submitting = false;
  String _error = '';

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pin = _pinCtrl.text.trim();

    if (pin.length != 5) {
      setState(() => _error = 'Saisissez votre code PIN à 5 chiffres.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = '';
    });

    try {
      await VaultApiService.requestFlexibleRelease(
        amount: widget.amount,
        pin: pin,
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = _VaultThemePalette(isDark: isDark);

    final screenWidth = MediaQuery.of(context).size.width;
    final compact = screenWidth < 390;
    final tiny = screenWidth < 360;

    final horizontalPadding = tiny ? 12.0 : 14.0;
    final titleFont = tiny ? 15.5 : 16.5;
    final subtitleFont = tiny ? 10.8 : 11.4;

    return Scaffold(
      backgroundColor: palette.screenBottom,
      appBar: AppBar(
        toolbarHeight: compact ? 52 : 56,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leadingWidth: 44,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 19,
          ),
          onPressed:
              _submitting ? null : () => Navigator.of(context).pop(false),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Confirmation PIN',
              style: TextStyle(
                color: Colors.white,
                fontSize: titleFont,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              'Validation du déblocage',
              style: TextStyle(
                color: const Color(0xFFC7BFFF),
                fontSize: subtitleFont,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          const _VaultTopThemeBackground(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 390),
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    8,
                    horizontalPadding,
                    18,
                  ),
                  children: [
                    _UnlockGlassCard(
                      radius: 20,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF321A82),
                          Color(0xFF151127),
                          Color(0xFF0A0D18),
                        ],
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(tiny ? 13 : 14),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                _RoundPurpleIcon(
                                  icon: Icons.lock_outline_rounded,
                                  size: tiny ? 38 : 40,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Récapitulatif de la demande',
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: tiny ? 13.2 : 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 13),
                            _ConfirmLine(
                              icon: Icons.account_balance_wallet_outlined,
                              label: 'Montant demandé',
                              value: VaultService.fmtFcfa(widget.amount),
                              palette: palette,
                              tiny: tiny,
                            ),
                            _ConfirmDivider(palette: palette, tiny: tiny),
                            _ConfirmLine(
                              icon: Icons.error_outline_rounded,
                              label: 'Pénalité',
                              value:
                                  '${VaultService.fmtPercent(widget.penaltyRate)}  (-${VaultService.fmtFcfa(widget.penaltyAmount)})',
                              valueColor: const Color(0xFFFF7D73),
                              iconColor: const Color(0xFFFF7D73),
                              palette: palette,
                              tiny: tiny,
                            ),
                            _ConfirmDivider(palette: palette, tiny: tiny),
                            _ConfirmLine(
                              icon: Icons.check_circle_outline_rounded,
                              label: 'Montant net',
                              value: VaultService.fmtFcfa(widget.netAmount),
                              valueColor: const Color(0xFF6EF58B),
                              iconColor: const Color(0xFF6EF58B),
                              palette: palette,
                              tiny: tiny,
                            ),
                            _ConfirmDivider(palette: palette, tiny: tiny),
                            _ConfirmLine(
                              icon: Icons.schedule_rounded,
                              label: 'Déblocage prévu',
                              value: 'dans 24h',
                              palette: palette,
                              tiny: tiny,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _UnlockGlassCard(
                      radius: 20,
                      child: Padding(
                        padding: EdgeInsets.all(tiny ? 13 : 14),
                        child: Column(
                          children: [
                            _RoundPurpleIcon(
                              icon: Icons.lock_outline_rounded,
                              size: tiny ? 42 : 46,
                            ),
                            const SizedBox(height: 9),
                            Text(
                              'Entrez votre code PIN',
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: tiny ? 14.4 : 15.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 11),
                            TextField(
                              controller: _pinCtrl,
                              autofocus: true,
                              enabled: !_submitting,
                              obscureText: true,
                              obscuringCharacter: '●',
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              maxLength: 5,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(5),
                              ],
                              style: TextStyle(
                                color: const Color(0xFFC084FC),
                                fontSize: tiny ? 20 : 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: tiny ? 7 : 8,
                              ),
                              decoration: InputDecoration(
                                counterText: '',
                                filled: true,
                                fillColor: const Color(0xFF171B2A)
                                    .withValues(alpha: 0.84),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: tiny ? 12 : 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF9A59FF),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF9A59FF),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFC084FC),
                                    width: 1.3,
                                  ),
                                ),
                              ),
                              onChanged: (_) {
                                if (_error.isNotEmpty) {
                                  setState(() => _error = '');
                                }
                              },
                              onSubmitted: (_) => _submit(),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              'Saisissez votre code PIN à 5 chiffres',
                              style: TextStyle(
                                color: palette.textSoft,
                                fontSize: tiny ? 10.8 : 11.3,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (_error.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.all(tiny ? 10 : 11),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF7F1D1D)
                                      .withValues(alpha: 0.28),
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: const Color(0xFFFF7D7D)
                                        .withValues(alpha: 0.28),
                                  ),
                                ),
                                child: Text(
                                  _error,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: const Color(0xFFFFB4B4),
                                    fontSize: tiny ? 10.8 : 11.4,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _UnlockInfoBanner(
                      palette: palette,
                      compact: compact,
                      tiny: tiny,
                      text:
                          'Vous pouvez encore annuler la demande pendant le délai d’attente.',
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: tiny ? 44 : 46,
                            child: OutlinedButton(
                              onPressed: _submitting
                                  ? null
                                  : () => Navigator.pop(context, false),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.14),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              child: Text(
                                'Annuler',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: tiny ? 12.5 : 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: tiny ? 44 : 46,
                            child: ElevatedButton(
                              onPressed: _submitting ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF7C3AED),
                                disabledBackgroundColor: const Color(0xFF7C3AED)
                                    .withValues(alpha: 0.34),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              child: _submitting
                                  ? const SizedBox(
                                      width: 17,
                                      height: 17,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Confirmer',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: tiny ? 12.5 : 13,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/* =====================================================
   UI HELPERS DÉBLOCAGE
===================================================== */

class _UnlockHeroCard extends StatelessWidget {
  final int totalSecuredAmount;
  final bool compact;
  final bool tiny;

  const _UnlockHeroCard({
    required this.totalSecuredAmount,
    required this.compact,
    required this.tiny,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        tiny ? 13 : 15,
        tiny ? 13 : 15,
        tiny ? 13 : 15,
        tiny ? 15 : 17,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tiny ? 22 : 24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF4B2DBB),
            Color(0xFF26146A),
            Color(0xFF0C1022),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _RoundPurpleIcon(
                icon: Icons.security_rounded,
                size: tiny ? 38 : 40,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Total sécurisé',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.90),
                    fontSize: tiny ? 12.8 : 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: tiny ? 14 : 16),
          Text(
            VaultService.fmtFcfa(totalSecuredAmount),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: tiny ? 24 : 26,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.05,
            ),
          ),
        ],
      ),
    );
  }
}

class _UnlockMetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool compact;
  final bool tiny;

  const _UnlockMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.compact,
    required this.tiny,
  });

  @override
  Widget build(BuildContext context) {
    return _UnlockGlassCard(
      radius: 18,
      child: Padding(
        padding: EdgeInsets.all(tiny ? 9 : 10),
        child: Row(
          children: [
            _RoundPurpleIcon(
              icon: icon,
              size: tiny ? 32 : 34,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.68),
                      fontSize: tiny ? 9.6 : 10.2,
                      fontWeight: FontWeight.w600,
                      height: 1.12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: tiny ? 11.5 : 12.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UnlockGlassCard extends StatelessWidget {
  final Widget child;
  final Gradient? gradient;
  final double radius;

  const _UnlockGlassCard({
    required this.child,
    this.gradient,
    this.radius = 22,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null
            ? const Color(0xFF101626).withValues(alpha: 0.84)
            : null,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _RoundPurpleIcon extends StatelessWidget {
  final IconData icon;
  final double size;

  const _RoundPurpleIcon({
    required this.icon,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF7C3AED).withValues(alpha: 0.22),
        border: Border.all(
          color: const Color(0xFFC084FC).withValues(alpha: 0.30),
        ),
      ),
      child: Icon(
        icon,
        color: const Color(0xFFC084FC),
        size: size * 0.44,
      ),
    );
  }
}

class _UnlockLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final _VaultThemePalette palette;
  final bool compact;
  final bool tiny;

  const _UnlockLine({
    required this.label,
    required this.value,
    this.valueColor,
    required this.palette,
    required this.compact,
    required this.tiny,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: tiny ? 12 : 12.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? palette.textPrimary,
            fontSize: tiny ? 12.5 : 13.2,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _UnlockInfoBanner extends StatelessWidget {
  final _VaultThemePalette palette;
  final String? text;
  final bool compact;
  final bool tiny;

  const _UnlockInfoBanner({
    required this.palette,
    this.text,
    required this.compact,
    required this.tiny,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(tiny ? 11 : 12),
      decoration: BoxDecoration(
        color: const Color(0xFF21133D).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF9A59FF).withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: const Color(0xFFC084FC),
            size: tiny ? 18 : 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text ??
                  'Après confirmation, votre demande sera mise en attente pendant 24h. Vous pourrez l’annuler durant ce délai. La pénalité sera appliquée au moment du déblocage.',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: tiny ? 10.8 : 11.4,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final Color? iconColor;
  final _VaultThemePalette palette;
  final bool tiny;

  const _ConfirmLine({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.iconColor,
    required this.palette,
    required this.tiny,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedIconColor = iconColor ?? const Color(0xFFC084FC);

    return Row(
      children: [
        Container(
          width: tiny ? 34 : 36,
          height: tiny ? 34 : 36,
          decoration: BoxDecoration(
            color: resolvedIconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: resolvedIconColor.withValues(alpha: 0.16),
            ),
          ),
          child: Icon(
            icon,
            color: resolvedIconColor,
            size: tiny ? 17 : 18,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: tiny ? 11.8 : 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: valueColor ?? palette.textPrimary,
              fontSize: tiny ? 12.4 : 13.1,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfirmDivider extends StatelessWidget {
  final _VaultThemePalette palette;
  final bool tiny;

  const _ConfirmDivider({
    required this.palette,
    required this.tiny,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: EdgeInsets.symmetric(vertical: tiny ? 8 : 9),
      color: palette.divider,
    );
  }
}

/* =====================================================
   COFFRE-FORT EXISTANT
===================================================== */

class _VaultTopThemeBackground extends StatelessWidget {
  const _VaultTopThemeBackground();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: -55,
      left: -35,
      right: -35,
      child: Container(
        height: 235,
        decoration: const BoxDecoration(
          gradient: _VaultThemePalette.topGradient,
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(155),
            bottomRight: Radius.circular(155),
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: 10,
              left: -15,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Positioned(
              top: 28,
              right: -10,
              child: Container(
                width: 165,
                height: 165,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Positioned(
              top: 45,
              left: 70,
              right: 70,
              child: Container(
                height: 140,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactHeroCard extends StatelessWidget {
  final int strictFcfa;
  final int flexibleFcfa;
  final bool compact;
  final _VaultThemePalette palette;

  const _CompactHeroCard({
    required this.strictFcfa,
    required this.flexibleFcfa,
    required this.compact,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final total = strictFcfa + flexibleFcfa;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF8E7BFF),
            Color(0xFF6D59F0),
            Color(0xFF2A1E63),
          ],
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 22,
            offset: const Offset(0, 10),
            color: const Color(0xFF6D59F0).withValues(alpha: 0.22),
          ),
        ],
      ),
      child: Container(
        padding: EdgeInsets.fromLTRB(
          compact ? 14 : 16,
          compact ? 14 : 16,
          compact ? 14 : 16,
          compact ? 14 : 16,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.10),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: compact ? 38 : 40,
                  height: compact ? 38 : 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Total sécurisé',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.94),
                      fontSize: compact ? 13.0 : 13.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? 14 : 16),
            Text(
              VaultService.fmtFcfa(total),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 22 : 24,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.1,
              ),
            ),
            SizedBox(height: compact ? 12 : 14),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 12,
                vertical: compact ? 10 : 12,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: Column(
                children: [
                  _HeroMetricRow(
                    icon: Icons.lock_outline_rounded,
                    iconColor: const Color(0xFFD8DDFF),
                    label: 'Strict',
                    amount: VaultService.fmtFcfa(strictFcfa),
                    compact: compact,
                  ),
                  SizedBox(height: compact ? 8 : 9),
                  Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  SizedBox(height: compact ? 8 : 9),
                  _HeroMetricRow(
                    icon: Icons.lock_open_rounded,
                    iconColor: const Color(0xFFB8FFBE),
                    label: 'Flexible',
                    amount: VaultService.fmtFcfa(flexibleFcfa),
                    compact: compact,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroMetricRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String amount;
  final bool compact;

  const _HeroMetricRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.amount,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: compact ? 16 : 17,
          color: iconColor,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: compact ? 12.2 : 12.6,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            color: Colors.white,
            fontSize: compact ? 12.8 : 13.2,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _UnlockFlexibleButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onTap;
  final bool compact;

  const _UnlockFlexibleButton({
    required this.enabled,
    required this.onTap,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: compact ? 44 : 46,
      child: ElevatedButton.icon(
        onPressed: enabled ? onTap : null,
        icon: Icon(
          Icons.lock_open_rounded,
          size: compact ? 16 : 17,
        ),
        label: Text(
          'Déblocage flexible',
          style: TextStyle(
            fontSize: compact ? 12.8 : 13.2,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.03,
          ),
        ),
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: const Color(0xFFF3F6FB),
          disabledBackgroundColor:
              const Color(0xFFF3F6FB).withValues(alpha: 0.35),
          foregroundColor: const Color(0xFF4A4F6B),
          disabledForegroundColor:
              const Color(0xFF4A4F6B).withValues(alpha: 0.50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}

class _PendingUnlockBanner extends StatelessWidget {
  final PendingUnlock pending;
  final String remainingHms;
  final VoidCallback? onCancel;
  final bool compact;
  final _VaultThemePalette palette;

  const _PendingUnlockBanner({
    required this.pending,
    required this.remainingHms,
    required this.onCancel,
    required this.compact,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          compact ? 12 : 13,
          compact ? 11 : 12,
          compact ? 12 : 13,
          compact ? 11 : 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Déblocage en attente',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: compact ? 12.8 : 13.2,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Montant ${VaultService.fmtFcfa(pending.amount)} • Net ${VaultService.fmtFcfa(pending.netAmount)}',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: compact ? 11.2 : 11.6,
                fontWeight: FontWeight.w400,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Temps restant : $remainingHms',
              style: TextStyle(
                color: const Color(0xFF5B7CFF),
                fontSize: compact ? 11.2 : 11.6,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 34,
              child: OutlinedButton(
                onPressed: onCancel,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Annuler la demande',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: 11.6,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactFiltersRow extends StatelessWidget {
  final String topLabel;
  final String typeLabel;
  final ValueChanged<_VaultTopTab> onSelectTop;
  final ValueChanged<_VaultTypeTab> onSelectType;
  final bool compact;
  final _VaultThemePalette palette;

  const _CompactFiltersRow({
    required this.topLabel,
    required this.typeLabel,
    required this.onSelectTop,
    required this.onSelectType,
    required this.compact,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _FilterDropdownChip<_VaultTopTab>(
            label: topLabel,
            compact: compact,
            palette: palette,
            items: const [
              PopupMenuItem(
                value: _VaultTopTab.current,
                child: Text('Actuels'),
              ),
              PopupMenuItem(
                value: _VaultTopTab.history,
                child: Text('Historique'),
              ),
              PopupMenuItem(
                value: _VaultTopTab.all,
                child: Text('Tout'),
              ),
            ],
            onSelected: onSelectTop,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FilterDropdownChip<_VaultTypeTab>(
            label: typeLabel,
            compact: compact,
            palette: palette,
            items: const [
              PopupMenuItem(
                value: _VaultTypeTab.all,
                child: Text('Tous'),
              ),
              PopupMenuItem(
                value: _VaultTypeTab.strict,
                child: Text('Strict'),
              ),
              PopupMenuItem(
                value: _VaultTypeTab.flexible,
                child: Text('Flexible'),
              ),
            ],
            onSelected: onSelectType,
          ),
        ),
      ],
    );
  }
}

class _FilterDropdownChip<T> extends StatelessWidget {
  final String label;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T> onSelected;
  final bool compact;
  final _VaultThemePalette palette;

  const _FilterDropdownChip({
    required this.label,
    required this.items,
    required this.onSelected,
    required this.compact,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      onSelected: onSelected,
      color: palette.cardSoft,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      itemBuilder: (_) => items,
      child: _GlassCard(
        borderRadius: BorderRadius.circular(14),
        blurSigma: 10,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 11 : 12,
            vertical: compact ? 10 : 11,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: compact ? 11.8 : 12.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: compact ? 18 : 19,
                color: palette.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final bool compact;
  final _VaultThemePalette palette;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.compact,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: compact ? 13.6 : 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.06,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: palette.chip,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: palette.border),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: compact ? 10.5 : 10.9,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _VaultTimelineTile extends StatelessWidget {
  final VaultLockItem item;
  final bool compact;
  final _VaultThemePalette palette;

  const _VaultTimelineTile({
    required this.item,
    required this.compact,
    required this.palette,
  });

  Color get _accent {
    if (item.type == VaultLockType.strict) {
      return const Color(0xFF6F9BFF);
    }
    return const Color(0xFF49C96B);
  }

  IconData get _icon {
    if (item.type == VaultLockType.strict) {
      return Icons.lock_outline_rounded;
    }
    return Icons.lock_open_rounded;
  }

  String get _typeLabel {
    return item.type == VaultLockType.strict ? 'Strict' : 'Flexible';
  }

  String get _statusLabel {
    switch (item.status) {
      case VaultLockStatus.active:
        return 'Actif';
      case VaultLockStatus.unlockPending:
        return 'En attente';
      case VaultLockStatus.unlocked:
        return 'Débloqué';
      case VaultLockStatus.cancelled:
        return 'Annulé';
    }
  }

  Color get _statusColor {
    switch (item.status) {
      case VaultLockStatus.active:
        return const Color(0xFF6F9BFF);
      case VaultLockStatus.unlockPending:
        return const Color(0xFFFFB84C);
      case VaultLockStatus.unlocked:
        return const Color(0xFF49C96B);
      case VaultLockStatus.cancelled:
        return const Color(0xFFFF7D7D);
    }
  }

  String _fmtDate(DateTime value) {
    final d = value.toLocal();
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    return '$dd/$mm/$yyyy';
  }

  String get _line2 {
    switch (item.status) {
      case VaultLockStatus.active:
        return 'Déblocage ${_fmtDate(item.unlockAt)}';
      case VaultLockStatus.unlockPending:
        return 'Déblocage prévu ${_fmtDate(item.unlockAt)}';
      case VaultLockStatus.unlocked:
        return 'Débloqué ${_fmtDate(item.unlockAt)}';
      case VaultLockStatus.cancelled:
        return 'Opération annulée';
    }
  }

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      borderRadius: BorderRadius.circular(18),
      blurSigma: 10,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          compact ? 11 : 12,
          compact ? 11 : 12,
          compact ? 11 : 12,
          compact ? 11 : 12,
        ),
        child: Row(
          children: [
            Container(
              width: compact ? 38 : 40,
              height: compact ? 38 : 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _accent.withValues(alpha: 0.10),
                border: Border.all(
                  color: _accent.withValues(alpha: 0.16),
                ),
              ),
              child: Icon(
                _icon,
                size: compact ? 16 : 17,
                color: _accent,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          VaultService.fmtFcfa(item.amount),
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: compact ? 13.4 : 13.8,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.04,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _statusColor.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Text(
                          _statusLabel,
                          style: TextStyle(
                            color: _statusColor,
                            fontSize: compact ? 10 : 10.4,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$_typeLabel • Créé le ${_fmtDate(item.createdAt)}',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: compact ? 11.2 : 11.5,
                      fontWeight: FontWeight.w400,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _line2,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: compact ? 11.2 : 11.5,
                      fontWeight: FontWeight.w400,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VaultInfoCard extends StatelessWidget {
  final bool compact;
  final _VaultThemePalette palette;

  const _VaultInfoCard({
    required this.compact,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      borderRadius: BorderRadius.circular(18),
      blurSigma: 10,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          compact ? 12 : 13,
          compact ? 12 : 13,
          compact ? 12 : 13,
          compact ? 12 : 13,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Déblocage flexible',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: compact ? 12.5 : 12.9,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Le déblocage flexible permet de récupérer un montant avant échéance avec pénalité. Utilise les filtres pour voir les blocages actifs, l’historique terminé ou l’ensemble des opérations du coffre-fort.',
              style: TextStyle(
                color: palette.textSoft,
                fontSize: compact ? 11.1 : 11.4,
                fontWeight: FontWeight.w400,
                height: 1.38,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  final _VaultThemePalette palette;

  const _LoadingCard({
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      borderRadius: BorderRadius.circular(16),
      blurSigma: 10,
      child: const Padding(
        padding: EdgeInsets.all(18),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  final String text;
  final _VaultThemePalette palette;

  const _EmptyHistory({
    required this.text,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      borderRadius: BorderRadius.circular(16),
      blurSigma: 10,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: palette.textSoft,
            fontSize: 11.8,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;

  const _GlassPanel({
    required this.child,
    required this.borderRadius,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            color: isDark
                ? const Color(0xFF08101F).withValues(alpha: 0.62)
                : Colors.white.withValues(alpha: 0.56),
            border: Border.all(
              color: Colors.white.withValues(alpha: isDark ? 0.10 : 0.35),
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: 28,
                offset: const Offset(0, 12),
                color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.06),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final double blurSigma;

  const _GlassCard({
    required this.child,
    required this.borderRadius,
    this.blurSigma = 10,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            color: isDark
                ? const Color(0xFF0E1523).withValues(alpha: 0.74)
                : Colors.white.withValues(alpha: 0.80),
            border: Border.all(
              color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.28),
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: 18,
                offset: const Offset(0, 8),
                color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.05),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
