// lib/features/funds/vault/vault_service.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:distribpay/features/funds/vault/vault_api_service.dart';

enum VaultLockType {
  strict,
  flexible,
}

enum VaultLockStatus {
  active,
  unlockPending,
  unlocked,
  cancelled,
}

@immutable
class VaultLockItem {
  final String id;
  final VaultLockType type;
  final VaultLockStatus status;
  final int amount;
  final DateTime createdAt;
  final DateTime unlockAt;

  const VaultLockItem({
    required this.id,
    required this.type,
    required this.status,
    required this.amount,
    required this.createdAt,
    required this.unlockAt,
  });

  bool get isStrict => type == VaultLockType.strict;
  bool get isFlexible => type == VaultLockType.flexible;
  bool get isActive => status == VaultLockStatus.active;
  bool get isUnlockPending => status == VaultLockStatus.unlockPending;
  bool get isUnlocked => status == VaultLockStatus.unlocked;
  bool get isCancelled => status == VaultLockStatus.cancelled;
}

@immutable
class VaultUnlockPreview {
  final int amount;
  final double penaltyRate;
  final int penaltyAmount;
  final int netAmount;

  const VaultUnlockPreview({
    required this.amount,
    required this.penaltyRate,
    required this.penaltyAmount,
    required this.netAmount,
  });
}

@immutable
class PendingUnlock {
  final String requestId;
  final int amount;
  final double penaltyRate;
  final int penaltyAmount;
  final int netAmount;
  final DateTime requestedAt;
  final DateTime unlockAt;

  const PendingUnlock({
    required this.requestId,
    required this.amount,
    required this.penaltyRate,
    required this.penaltyAmount,
    required this.netAmount,
    required this.requestedAt,
    required this.unlockAt,
  });

  Duration remaining(DateTime now) {
    final d = unlockAt.difference(now);
    return d.isNegative ? Duration.zero : d;
  }

  bool isExpired(DateTime now) => !unlockAt.isAfter(now);

  VaultUnlockPreview toPreview() {
    return VaultUnlockPreview(
      amount: amount,
      penaltyRate: penaltyRate,
      penaltyAmount: penaltyAmount,
      netAmount: netAmount,
    );
  }
}

class VaultService extends ChangeNotifier {
  static const int _flexibleDelayHours = 24;
  static const double _backendFlexiblePenaltyRate = 0.05;
  static const int _minimumLockAmount = 100;
  static const int _minimumUnlockAmount = 100;

  int strictFcfa;
  int flexibleFcfa;
  int pendingReleaseFcfa;

  final List<VaultLockItem> _locks = <VaultLockItem>[];
  List<VaultLockItem> get locks => List.unmodifiable(_locks);

  PendingUnlock? _pending;
  PendingUnlock? get pendingUnlock => _pending;

  bool _busy = false;
  bool get busy => _busy;

  Timer? _ticker;

  VaultService({
    this.strictFcfa = 0,
    this.flexibleFcfa = 0,
    this.pendingReleaseFcfa = 0,
  });

  bool get hasPendingUnlock => _pending != null;

  int get totalLockedFcfa => strictFcfa + flexibleFcfa;

  /// Solde strict global agrégé
  int get activeStrictFcfa => math.max(0, strictFcfa);

  /// Solde flexible global agrégé réellement disponible
  int get activeFlexibleFcfa => math.max(0, flexibleFcfa - pendingReleaseFcfa);

  List<VaultLockItem> get strictLocks =>
      _locks.where((e) => e.type == VaultLockType.strict).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<VaultLockItem> get flexibleLocks =>
      _locks.where((e) => e.type == VaultLockType.flexible).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<VaultLockItem> get activeLocks => _locks
      .where(
        (e) =>
            e.status == VaultLockStatus.active ||
            e.status == VaultLockStatus.unlockPending,
      )
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<VaultLockItem> get activeStrictLocks => _locks
      .where(
        (e) =>
            e.type == VaultLockType.strict &&
            (e.status == VaultLockStatus.active ||
                e.status == VaultLockStatus.unlockPending),
      )
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<VaultLockItem> get activeFlexibleLocks => _locks
      .where(
        (e) =>
            e.type == VaultLockType.flexible &&
            (e.status == VaultLockStatus.active ||
                e.status == VaultLockStatus.unlockPending),
      )
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<VaultLockItem> get pendingLocks =>
      _locks.where((e) => e.status == VaultLockStatus.unlockPending).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<VaultLockItem> get unlockedLocks =>
      _locks.where((e) => e.status == VaultLockStatus.unlocked).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<VaultLockItem> get cancelledLocks =>
      _locks.where((e) => e.status == VaultLockStatus.cancelled).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<VaultLockItem> get historicalLocks => _locks
      .where(
        (e) =>
            e.status == VaultLockStatus.unlocked ||
            e.status == VaultLockStatus.cancelled,
      )
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<VaultLockItem> get allLocksSorted {
    final out = List<VaultLockItem>.from(_locks);
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  Duration get remaining {
    final p = _pending;
    if (p == null) return Duration.zero;
    return p.remaining(DateTime.now());
  }

  String get remainingHms => fmtDurationHms(remaining);

  Future<void> loadAll() async {
    _setBusy(true);
    try {
      final summary = await VaultApiService.fetchVaultSummary();
      final listData = await VaultApiService.fetchVaultLocks();

      strictFcfa = math.max(0, VaultApiService.readStrictTotal(summary));
      flexibleFcfa = math.max(0, VaultApiService.readFlexibleTotal(summary));
      pendingReleaseFcfa =
          math.max(0, VaultApiService.readPendingReleaseTotal(summary));

      final items = _parseLockItems(listData);

      _locks
        ..clear()
        ..addAll(items);

      _pending =
          _readPendingUnlockFromSummary(summary) ?? _detectPendingUnlock(items);

      _ensureTickerState();
      notifyListeners();
    } finally {
      _setBusy(false);
    }
  }

  void setBalances({
    required int strict,
    required int flexible,
    int pendingRelease = 0,
  }) {
    strictFcfa = math.max(0, strict);
    flexibleFcfa = math.max(0, flexible);
    pendingReleaseFcfa = math.max(0, pendingRelease);
    notifyListeners();
  }

  void setLocks(List<VaultLockItem> items) {
    _locks
      ..clear()
      ..addAll(items);

    _pending = _detectPendingUnlock(items);
    _ensureTickerState();
    notifyListeners();
  }

  void setPendingUnlock(PendingUnlock? pending) {
    _pending = pending;
    _ensureTickerState();
    notifyListeners();
  }

  Future<void> refresh() async {
    await loadAll();
  }

  Future<void> createStrictLock({
    required int amount,
    required DateTime unlockAt,
    required String pin,
    String? notes,
  }) async {
    _validateLockInput(
      amount: amount,
      unlockAt: unlockAt,
      pin: pin,
    );

    _setBusy(true);
    try {
      await VaultApiService.createLock(
        amount: amount,
        type: 'STRICT',
        releaseDate: unlockAt,
        pin: pin.trim(),
        notes: notes,
      );

      await loadAll();
    } finally {
      _setBusy(false);
    }
  }

  Future<void> createFlexibleLock({
    required int amount,
    required DateTime unlockAt,
    required String pin,
    String? notes,
  }) async {
    _validateLockInput(
      amount: amount,
      unlockAt: unlockAt,
      pin: pin,
    );

    _setBusy(true);
    try {
      await VaultApiService.createLock(
        amount: amount,
        type: 'FLEXIBLE',
        releaseDate: unlockAt,
        pin: pin.trim(),
        notes: notes,
      );

      await loadAll();
    } finally {
      _setBusy(false);
    }
  }

  VaultUnlockPreview previewFlexibleUnlock(int amount) {
    final cleanAmount = math.max(0, amount);

    if (cleanAmount <= 0) {
      return const VaultUnlockPreview(
        amount: 0,
        penaltyRate: 0,
        penaltyAmount: 0,
        netAmount: 0,
      );
    }

    final rate = penaltyRate(cleanAmount);
    final penalty = computePenaltyAmount(cleanAmount);
    final net = math.max(0, cleanAmount - penalty);

    return VaultUnlockPreview(
      amount: cleanAmount,
      penaltyRate: rate,
      penaltyAmount: penalty,
      netAmount: net,
    );
  }

  Future<void> requestFlexibleUnlock({
    required int amount,
    required String pin,
    DateTime? now,
  }) async {
    final cleanAmount = math.max(0, amount);
    final cleanPin = pin.trim();

    if (cleanAmount < _minimumUnlockAmount) {
      throw Exception('Montant invalide.');
    }

    if (cleanAmount > activeFlexibleFcfa) {
      throw Exception('Le montant dépasse le solde flexible disponible.');
    }

    if (cleanPin.length != 5) {
      throw Exception('Le code PIN doit contenir 5 chiffres.');
    }

    if (_pending != null) {
      throw Exception('Une demande de déblocage est déjà en cours.');
    }

    _setBusy(true);
    try {
      await VaultApiService.requestFlexibleRelease(
        amount: cleanAmount,
        pin: cleanPin,
      );

      await loadAll();

      if (_pending == null) {
        final requestedAt = now ?? DateTime.now();
        final preview = previewFlexibleUnlock(cleanAmount);

        _pending = PendingUnlock(
          requestId: 'local_pending_unlock',
          amount: cleanAmount,
          penaltyRate: preview.penaltyRate,
          penaltyAmount: preview.penaltyAmount,
          netAmount: preview.netAmount,
          requestedAt: requestedAt,
          unlockAt: requestedAt.add(
            const Duration(hours: _flexibleDelayHours),
          ),
        );
        _ensureTickerState();
        notifyListeners();
      }
    } finally {
      _setBusy(false);
    }
  }

  Future<void> cancelUnlock() async {
    final pending = _pending;
    if (pending == null) return;

    _setBusy(true);
    try {
      await VaultApiService.cancelFlexibleRelease(
        requestId: pending.requestId,
      );

      await loadAll();
    } finally {
      _setBusy(false);
    }
  }

  void _onExpired() {
    _pending = null;
    _stopTicker();
    notifyListeners();
  }

  void _ensureTickerState() {
    if (_pending == null) {
      _stopTicker();
      return;
    }
    _startTicker();
  }

  void _startTicker() {
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      final p = _pending;
      if (p == null) {
        _stopTicker();
        return;
      }

      final now = DateTime.now();
      if (p.isExpired(now)) {
        _onExpired();
        return;
      }

      notifyListeners();
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _setBusy(bool value) {
    if (_busy == value) return;
    _busy = value;
    notifyListeners();
  }

  void _validateLockInput({
    required int amount,
    required DateTime unlockAt,
    required String pin,
  }) {
    final cleanPin = pin.trim();

    if (amount < _minimumLockAmount) {
      throw Exception('Montant invalide.');
    }

    if (!unlockAt.isAfter(DateTime.now())) {
      throw Exception('La date de déblocage doit être dans le futur.');
    }

    if (cleanPin.length != 5) {
      throw Exception('Le code PIN doit contenir 5 chiffres.');
    }
  }

  List<VaultLockItem> _parseLockItems(Map<String, dynamic> data) {
    final items = <Map<String, dynamic>>[
      ...VaultApiService.readStrictItems(data),
      ...VaultApiService.readFlexibleItems(data),
    ];

    final seen = <String>{};
    final out = <VaultLockItem>[];

    for (final item in items) {
      final id = _readString(
        item['id'] ?? item['savings_id'] ?? item['savingsId'],
      );
      if (id.isEmpty || seen.contains(id)) continue;
      seen.add(id);

      final type = _parseType(item['type']);
      final status = _parseStatus(item['status']);
      final amount = _readInt(item['amount']);

      final createdAt = _readDate(
            item['createdAt'] ?? item['startDate'],
          ) ??
          DateTime.now();

      final unlockAt = _readDate(
            item['pendingReleaseAt'] ??
                item['releaseDate'] ??
                item['unlockAt'] ??
                item['releasedAt'],
          ) ??
          createdAt;

      out.add(
        VaultLockItem(
          id: id,
          type: type,
          status: status,
          amount: amount,
          createdAt: createdAt,
          unlockAt: unlockAt,
        ),
      );
    }

    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  PendingUnlock? _readPendingUnlockFromSummary(Map<String, dynamic> summary) {
    final raw = VaultApiService.readPendingUnlock(summary);
    if (raw == null) return null;

    final requestId = _readString(
      raw['requestId'] ?? raw['pendingRequestId'] ?? raw['id'],
    );
    if (requestId.isEmpty) return null;

    final amount = _readInt(raw['amount']);
    final penaltyRate = _normalizePenaltyRate(
      raw['penaltyRate'],
      fallbackAmount: amount,
    );
    final penaltyAmount = _readInt(raw['penaltyAmount']);
    final netAmount = _readInt(raw['netAmount']);

    final unlockAt = _readDate(
      raw['pendingReleaseAt'] ?? raw['unlockAt'] ?? raw['releaseDate'],
    );
    if (unlockAt == null) return null;

    final requestedAt = _readDate(raw['requestedAt']) ??
        unlockAt.subtract(const Duration(hours: _flexibleDelayHours));

    return PendingUnlock(
      requestId: requestId,
      amount: amount,
      penaltyRate: penaltyRate,
      penaltyAmount:
          penaltyAmount > 0 ? penaltyAmount : computePenaltyAmount(amount),
      netAmount: netAmount > 0
          ? netAmount
          : math.max(0, amount - computePenaltyAmount(amount)),
      requestedAt: requestedAt,
      unlockAt: unlockAt,
    );
  }

  PendingUnlock? _detectPendingUnlock(List<VaultLockItem> items) {
    final pendingItems = items
        .where(
          (e) =>
              e.type == VaultLockType.flexible &&
              e.status == VaultLockStatus.unlockPending,
        )
        .toList()
      ..sort((a, b) => a.unlockAt.compareTo(b.unlockAt));

    if (pendingItems.isEmpty) return null;

    final pendingItem = pendingItems.first;
    final preview = previewFlexibleUnlock(pendingItem.amount);
    final requestedAt = pendingItem.unlockAt.subtract(
      const Duration(hours: _flexibleDelayHours),
    );

    return PendingUnlock(
      requestId: pendingItem.id,
      amount: pendingItem.amount,
      penaltyRate: preview.penaltyRate,
      penaltyAmount: preview.penaltyAmount,
      netAmount: preview.netAmount,
      requestedAt: requestedAt,
      unlockAt: pendingItem.unlockAt,
    );
  }

  VaultLockType _parseType(dynamic raw) {
    final value = _readString(raw).toUpperCase();
    if (value == 'STRICT') return VaultLockType.strict;
    return VaultLockType.flexible;
  }

  VaultLockStatus _parseStatus(dynamic raw) {
    final value = _readString(raw).toUpperCase();

    switch (value) {
      case 'ACTIVE':
        return VaultLockStatus.active;
      case 'PENDING_RELEASE':
      case 'UNLOCK_PENDING':
        return VaultLockStatus.unlockPending;
      case 'RELEASED':
      case 'UNLOCKED':
        return VaultLockStatus.unlocked;
      case 'CANCELLED':
        return VaultLockStatus.cancelled;
      default:
        return VaultLockStatus.active;
    }
  }

  String _readString(dynamic raw) {
    return (raw ?? '').toString().trim();
  }

  int _readInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(_readString(raw)) ?? 0;
  }

  double _readDouble(dynamic raw) {
    if (raw is double) return raw;
    if (raw is num) return raw.toDouble();
    return double.tryParse(_readString(raw)) ?? 0.0;
  }

  DateTime? _readDate(dynamic raw) {
    final value = _readString(raw);
    if (value.isEmpty) return null;
    return DateTime.tryParse(value)?.toLocal();
  }

  double _normalizePenaltyRate(dynamic raw, {required int fallbackAmount}) {
    final value = _readDouble(raw);

    if (value <= 0) {
      return penaltyRate(fallbackAmount);
    }

    if (value > 1) {
      return value / 100;
    }

    return value;
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }

  static double penaltyRate(int amount) {
    if (amount <= 0) return 0.0;
    return _backendFlexiblePenaltyRate;
  }

  static int computePenaltyAmount(int amount) {
    if (amount <= 0) return 0;
    return ((amount * _backendFlexiblePenaltyRate)).round();
  }

  static String fmtFcfa(int v) {
    final s = v.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
    return '$s FCFA';
  }

  static String fmtPercent(double r) {
    final p = r * 100;
    final s = (p % 1 == 0) ? p.toStringAsFixed(0) : p.toStringAsFixed(1);
    return '${s.replaceAll('.', ',')} %';
  }

  static String fmtDurationHms(Duration d) {
    final total = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;

    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(h)}:${two(m)}:${two(s)}';
  }
}
