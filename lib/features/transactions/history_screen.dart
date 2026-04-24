import 'dart:async';

import 'package:distribpay/features/transactions/transactions_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HistoryScreen extends StatefulWidget {
  final String? initialReference;
  final String? initialTransactionId;
  final String initialFilter;

  const HistoryScreen({
    super.key,
    this.initialReference,
    this.initialTransactionId,
    this.initialFilter = 'ALL',
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with WidgetsBindingObserver {
  static const Duration _liveRefreshInterval = Duration(seconds: 15);

  static const Color _bgTop = Color(0xFF0F1822);
  static const Color _bgBottom = Color(0xFF1A2631);
  static const Color _bgSolid = Color(0xFF131D27);

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  bool _loading = true;
  bool _loadingMore = false;
  bool _refreshingTop = false;
  bool _silentRefreshing = false;
  String? _error;

  bool _hasMore = false;
  String? _nextCursorCreatedAt;
  String? _nextCursorId;

  bool _initialAutoOpenDone = false;

  final List<Map<String, dynamic>> _items = [];

  String _activeFilter = 'ALL';
  bool _filtersExpanded = false;

  Timer? _liveRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _activeFilter = widget.initialFilter.trim().isEmpty
        ? 'ALL'
        : widget.initialFilter.trim().toUpperCase();

    _loadInitial();
    _startLiveRefreshTimer();

    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;

      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 220) {
        _loadMore();
      }
    });

    _searchController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _liveRefreshTimer?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;

    if (state == AppLifecycleState.resumed) {
      _refreshLatest();
      _restartLiveRefreshTimer();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _liveRefreshTimer?.cancel();
    }
  }

  void _startLiveRefreshTimer() {
    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = Timer.periodic(_liveRefreshInterval, (_) async {
      await _refreshLatest();
    });
  }

  void _restartLiveRefreshTimer() {
    _startLiveRefreshTimer();
  }

  bool _matchesInitialTarget(Map<String, dynamic> item) {
    final wantedId = (widget.initialTransactionId ?? '').trim();
    final wantedReference =
        (widget.initialReference ?? '').trim().toUpperCase();

    final itemId = _extractStableId(item).trim();
    final itemReference = '${item['reference'] ?? ''}'.trim().toUpperCase();

    if (wantedId.isNotEmpty && itemId.isNotEmpty && wantedId == itemId) {
      return true;
    }

    if (wantedReference.isNotEmpty &&
        itemReference.isNotEmpty &&
        wantedReference == itemReference) {
      return true;
    }

    return false;
  }

  void _tryAutoOpenInitialTransaction() {
    if (_initialAutoOpenDone) return;

    final wantedId = (widget.initialTransactionId ?? '').trim();
    final wantedReference = (widget.initialReference ?? '').trim();

    if (wantedId.isEmpty && wantedReference.isEmpty) {
      _initialAutoOpenDone = true;
      return;
    }

    for (final item in _items) {
      if (_matchesInitialTarget(item)) {
        _initialAutoOpenDone = true;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _showTransactionDetails(item);
        });
        return;
      }
    }
  }

  String _extractStableId(Map<String, dynamic> item) {
    final id = '${item['id'] ?? ''}'.trim();
    if (id.isNotEmpty) return id;

    final underscoreId = '${item['_id'] ?? ''}'.trim();
    if (underscoreId.isNotEmpty) return underscoreId;

    return '';
  }

  String _itemUniqueKey(Map<String, dynamic> item) {
    final stableId = _extractStableId(item);
    if (stableId.isNotEmpty) return 'id:$stableId';

    final reference = '${item['reference'] ?? ''}'.trim();
    final createdAt = '${item['createdAt'] ?? ''}'.trim();
    final amount = '${item['amount'] ?? ''}'.trim();
    final direction = '${item['direction'] ?? ''}'.trim().toUpperCase();
    final type = '${item['type'] ?? ''}'.trim().toUpperCase();

    return 'fallback:$reference|$createdAt|$amount|$direction|$type';
  }

  void _dedupeInPlace() {
    final seen = <String>{};
    final deduped = <Map<String, dynamic>>[];

    for (final item in _items) {
      final key = _itemUniqueKey(item);
      if (seen.contains(key)) continue;
      seen.add(key);
      deduped.add(item);
    }

    _items
      ..clear()
      ..addAll(deduped);
  }

  DateTime? _safeParseDate(String value) {
    try {
      return DateTime.parse(value).toUtc();
    } catch (_) {
      return null;
    }
  }

  void _sortItemsDesc() {
    _items.sort((a, b) {
      final aCreated = '${a['createdAt'] ?? ''}'.trim();
      final bCreated = '${b['createdAt'] ?? ''}'.trim();

      final aDate = _safeParseDate(aCreated);
      final bDate = _safeParseDate(bCreated);

      if (aDate != null && bDate != null) {
        final cmp = bDate.compareTo(aDate);
        if (cmp != 0) return cmp;
      } else {
        final cmp = bCreated.compareTo(aCreated);
        if (cmp != 0) return cmp;
      }

      final aId = _extractStableId(a);
      final bId = _extractStableId(b);
      return bId.compareTo(aId);
    });
  }

  Map<String, String>? _topCursorFromCurrentItems() {
    if (_items.isEmpty) return null;

    final first = _items.first;
    final createdAt = '${first['createdAt'] ?? ''}'.trim();
    final id = _extractStableId(first);

    if (createdAt.isEmpty || id.isEmpty) return null;

    return {
      'createdAt': createdAt,
      'id': id,
    };
  }

  Future<void> _loadInitial() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
      _items.clear();
      _hasMore = false;
      _nextCursorCreatedAt = null;
      _nextCursorId = null;
    });

    try {
      final data = await TransactionsApiService.fetchHistory(limit: 20);

      final timeline = data['timeline'];
      final meta = _extractMeta(data);
      final flat = _flattenTimeline(timeline);

      if (!mounted) return;

      setState(() {
        _items.addAll(flat);
        _dedupeInPlace();
        _sortItemsDesc();

        _hasMore = meta['hasMore'] == true;

        final nextCursor = meta['nextCursor'];
        if (nextCursor is Map) {
          _nextCursorCreatedAt = nextCursor['createdAt']?.toString();
          _nextCursorId = nextCursor['id']?.toString();
        } else {
          _nextCursorCreatedAt = null;
          _nextCursorId = null;
        }

        _loading = false;
      });

      _tryAutoOpenInitialTransaction();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _handlePullToRefresh() async {
    if (!mounted) return;
    if (_loading || _loadingMore || _refreshingTop) return;

    if (_items.isEmpty) {
      await _loadInitial();
      return;
    }

    final cursor = _topCursorFromCurrentItems();
    if (cursor == null) {
      await _loadInitial();
      return;
    }

    setState(() {
      _refreshingTop = true;
    });

    try {
      final data = await TransactionsApiService.refreshHistory(
        sinceCreatedAt: cursor['createdAt']!,
        sinceId: cursor['id']!,
      );

      final timeline = data['timeline'];
      final fresh = _flattenTimeline(timeline);

      if (!mounted) return;

      setState(() {
        if (fresh.isNotEmpty) {
          _items.insertAll(0, fresh);
          _dedupeInPlace();
          _sortItemsDesc();
        }
        _error = null;
        _refreshingTop = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _refreshingTop = false;
      });
      await _loadInitial();
    }
  }

  Future<void> _refreshLatest() async {
    if (!mounted) return;
    if (_loading || _loadingMore || _refreshingTop || _silentRefreshing) {
      return;
    }
    if (_items.isEmpty) return;

    final cursor = _topCursorFromCurrentItems();
    if (cursor == null) return;

    _silentRefreshing = true;

    try {
      final data = await TransactionsApiService.refreshHistory(
        sinceCreatedAt: cursor['createdAt']!,
        sinceId: cursor['id']!,
      );

      final timeline = data['timeline'];
      final fresh = _flattenTimeline(timeline);

      if (!mounted) return;
      if (fresh.isEmpty) return;

      setState(() {
        _items.insertAll(0, fresh);
        _dedupeInPlace();
        _sortItemsDesc();
      });
    } catch (_) {
      // refresh silencieux
    } finally {
      _silentRefreshing = false;
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    if (_nextCursorCreatedAt == null || _nextCursorId == null) return;

    setState(() => _loadingMore = true);

    try {
      final data = await TransactionsApiService.fetchHistory(
        limit: 20,
        cursorCreatedAt: _nextCursorCreatedAt,
        cursorId: _nextCursorId,
      );

      final timeline = data['timeline'];
      final meta = _extractMeta(data);
      final flat = _flattenTimeline(timeline);

      if (!mounted) return;

      setState(() {
        _items.addAll(flat);
        _dedupeInPlace();
        _sortItemsDesc();

        _hasMore = meta['hasMore'] == true;

        final nextCursor = meta['nextCursor'];
        if (nextCursor is Map) {
          _nextCursorCreatedAt = nextCursor['createdAt']?.toString();
          _nextCursorId = nextCursor['id']?.toString();
        } else {
          _hasMore = false;
          _nextCursorCreatedAt = null;
          _nextCursorId = null;
        }

        _loadingMore = false;
      });

      _tryAutoOpenInitialTransaction();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingMore = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Map<String, dynamic> _extractMeta(Map<String, dynamic> data) {
    final rawMeta = data['meta'];
    if (rawMeta is Map) {
      return Map<String, dynamic>.from(rawMeta);
    }

    return <String, dynamic>{
      'hasMore': data['hasMore'] == true,
      'nextCursor': data['nextCursor'],
    };
  }

  List<Map<String, dynamic>> _flattenTimeline(dynamic timeline) {
    if (timeline is! List) return [];

    final List<Map<String, dynamic>> flat = [];

    for (final day in timeline) {
      if (day is! Map) continue;

      final dayLabel = day['dayLabel']?.toString() ?? '';
      final group = day['group']?.toString() ?? '';
      final date = day['date']?.toString() ?? '';
      final items = day['items'];

      if (items is! List) continue;

      for (final raw in items) {
        if (raw is! Map) continue;

        final item = Map<String, dynamic>.from(raw);

        if ((item['id'] == null || '${item['id']}'.trim().isEmpty) &&
            item['_id'] != null &&
            '${item['_id']}'.trim().isNotEmpty) {
          item['id'] = '${item['_id']}'.trim();
        }

        item['_dayLabel'] = dayLabel;
        item['_group'] = group;
        item['_date'] = date;
        flat.add(item);
      }
    }

    return flat;
  }

  List<Map<String, dynamic>> get _visibleItems {
    final query = _searchController.text.trim().toLowerCase();

    return _items.where((item) {
      if (!_matchesQuickFilter(item, _activeFilter)) return false;
      if (query.isEmpty) return true;
      return _matchesSearch(item, query);
    }).toList();
  }

  bool _matchesQuickFilter(Map<String, dynamic> item, String filter) {
    if (filter == 'ALL') return true;

    final direction = '${item['direction'] ?? ''}'.toUpperCase();
    final createdAtStr = '${item['createdAt'] ?? ''}';

    DateTime? dt;
    try {
      dt = DateTime.parse(createdAtStr).toLocal();
    } catch (_) {
      dt = null;
    }

    final now = DateTime.now();
    final startToday = DateTime(now.year, now.month, now.day);
    final startWeek =
        startToday.subtract(Duration(days: startToday.weekday - 1));
    final startMonth = DateTime(now.year, now.month, 1);

    switch (filter) {
      case 'IN':
        return direction == 'IN';
      case 'OUT':
        return direction == 'OUT';
      case 'REFERRAL':
        return _isReferralBonus(item);
      case 'TODAY':
        return dt != null && !dt.isBefore(startToday);
      case 'WEEK':
        return dt != null && !dt.isBefore(startWeek);
      case 'MONTH':
        return dt != null && !dt.isBefore(startMonth);
      default:
        return true;
    }
  }

  bool _matchesSearch(Map<String, dynamic> item, String query) {
    final amount = _asInt(item['amount']);
    final netAmount = _asInt(item['netAmount']);
    final createdAt = '${item['createdAt'] ?? ''}';
    final reference = '${item['reference'] ?? ''}';
    final description = '${item['description'] ?? ''}';
    final type = _extractType(item);
    final dayLabel = '${item['_dayLabel'] ?? ''}';
    final date = '${item['_date'] ?? ''}';

    final displayRaw = item['display'];
    final display = displayRaw is Map
        ? Map<String, dynamic>.from(displayRaw)
        : <String, dynamic>{};

    final title = '${display['title'] ?? item['title'] ?? ''}';
    final subtitle = '${display['subtitle'] ?? item['subtitle'] ?? ''}';
    final primaryParty = _extractPrimaryParty(item);
    final counterpart = _extractCounterpartyName(item);
    final counterpartDpId = _extractCounterpartyDpId(item);
    final cause = _extractCause(item);
    final amountFormatted = _formatAmount(amount).replaceAll(' ', '');
    final netFormatted = _formatAmount(netAmount).replaceAll(' ', '');
    final refShort = _shortReference(reference).toLowerCase();
    final relative = _relativeDate(createdAt).toLowerCase();
    final dateOnly = _formatDateOnly(createdAt).toLowerCase();
    final dateTime = _formatDateTime(createdAt).toLowerCase();
    final dialogTitle = _buildDialogTitle(item).toLowerCase();
    final narrative = _buildNarrativeSummary(item).toLowerCase();

    final haystack = [
      reference,
      refShort,
      description,
      type,
      title,
      subtitle,
      dialogTitle,
      narrative,
      primaryParty,
      counterpart,
      counterpartDpId,
      cause,
      dayLabel,
      date,
      relative,
      dateOnly,
      dateTime,
      amount.toString(),
      amountFormatted,
      netAmount.toString(),
      netFormatted,
      if (_isReferralBonus(item)) 'parrainage bonus gain récompense filleul',
      if (_isReferralWelcomeBonus(item)) 'bonus bienvenue parrainage',
    ].join(' | ').toLowerCase();

    return haystack.contains(query);
  }

  int _asInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  String _relativeDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final now = DateTime.now();
      final diff = now.difference(dt);

      if (diff.inMinutes < 1) return "À l’instant";
      if (diff.inMinutes < 60) return "Il y a ${diff.inMinutes} min";
      if (diff.inHours < 24) return "Il y a ${diff.inHours} h";
      if (diff.inDays == 1) return "Hier";
      if (diff.inDays < 7) return "Il y a ${diff.inDays} j";

      return _formatDateTime(iso);
    } catch (_) {
      return iso;
    }
  }

  String _formatDateTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final dd = dt.day.toString().padLeft(2, '0');
      final mm = dt.month.toString().padLeft(2, '0');
      final yyyy = dt.year.toString();
      final hh = dt.hour.toString().padLeft(2, '0');
      final mn = dt.minute.toString().padLeft(2, '0');
      return '$dd/$mm/$yyyy • $hh:$mn';
    } catch (_) {
      return iso;
    }
  }

  String _formatDateOnly(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final dd = dt.day.toString().padLeft(2, '0');
      final mm = dt.month.toString().padLeft(2, '0');
      final yyyy = dt.year.toString();
      return '$dd/$mm/$yyyy';
    } catch (_) {
      return iso;
    }
  }

  String _shortReference(String ref) {
    if (ref.isEmpty) return '';
    if (ref.length <= 22) return ref;
    return '${ref.substring(0, 8)}…${ref.substring(ref.length - 6)}';
  }

  String _extractType(Map<String, dynamic> item) {
    return '${item['type'] ?? item['transactionType'] ?? item['kind'] ?? ''}'
        .trim()
        .toLowerCase();
  }

  bool _isReferralBonus(Map<String, dynamic> item) {
    final type = _extractType(item);
    final description = '${item['description'] ?? ''}'.trim().toLowerCase();

    final displayRaw = item['display'];
    final display = displayRaw is Map
        ? Map<String, dynamic>.from(displayRaw)
        : <String, dynamic>{};

    final displayTitle =
        '${display['title'] ?? item['title'] ?? ''}'.trim().toLowerCase();

    final displaySubtitle =
        '${display['subtitle'] ?? item['subtitle'] ?? ''}'.trim().toLowerCase();

    return type == 'referral_bonus' ||
        type == 'referral' ||
        description.contains('parrainage') ||
        description.contains('bonus parrain') ||
        displayTitle.contains('parrainage') ||
        displaySubtitle.contains('parrainage');
  }

  bool _isReferralWelcomeBonus(Map<String, dynamic> item) {
    if (!_isReferralBonus(item)) return false;

    final description = '${item['description'] ?? ''}'.trim().toLowerCase();

    final displayRaw = item['display'];
    final display = displayRaw is Map
        ? Map<String, dynamic>.from(displayRaw)
        : <String, dynamic>{};

    final title =
        '${display['title'] ?? item['title'] ?? ''}'.trim().toLowerCase();

    final subtitle =
        '${display['subtitle'] ?? item['subtitle'] ?? ''}'.trim().toLowerCase();

    return description.contains('bienvenue') ||
        title.contains('bienvenue') ||
        subtitle.contains('bienvenue');
  }

  bool _isGenericText(String value) {
    final lower = value.trim().toLowerCase();
    return lower.isEmpty ||
        lower == 'distribpay' ||
        lower == 'transaction' ||
        lower == 'transfert envoyé' ||
        lower == 'transfert reçu' ||
        lower == 'transfert reçu par le groupe' ||
        lower == 'envoyé' ||
        lower == 'reçu' ||
        lower == 'fonds reçus' ||
        lower == 'opération effectuée' ||
        lower == 'administration' ||
        lower == 'admin';
  }

  String _normalizePartyId(String value) {
    final raw = value.trim().toUpperCase();
    if (raw.isEmpty) return '';

    if (raw == 'ADMIN') return raw;
    if (raw.startsWith('DP-') ||
        raw.startsWith('GRP-') ||
        raw.startsWith('SYS-')) {
      return raw;
    }

    if (RegExp(r'^[A-Z0-9]{7}$').hasMatch(raw)) return 'DP-$raw';
    if (RegExp(r'^[A-Z0-9]{8}$').hasMatch(raw)) return 'GRP-$raw';
    if (RegExp(r'^[A-Z0-9_-]{4,}$').hasMatch(raw)) return raw;

    return raw;
  }

  bool _looksLikePartyId(String value) {
    final v = _normalizePartyId(value);
    return RegExp(r'^(DP|GRP|SYS)-[A-Z0-9_-]{4,}$').hasMatch(v) || v == 'ADMIN';
  }

  bool _isGroupPartyId(String value) {
    final v = _normalizePartyId(value);
    return v.startsWith('GRP-');
  }

  String _pickFirstNonGeneric(List<dynamic> values) {
    for (final value in values) {
      final text = '${value ?? ''}'.trim();
      if (text.isEmpty) continue;
      if (_isGenericText(text)) continue;
      if (_looksLikePartyId(text)) continue;
      return text;
    }
    return '';
  }

  String _pickFirstDpId(List<dynamic> values) {
    for (final value in values) {
      final text = _normalizePartyId('${value ?? ''}');
      if (text.isEmpty) continue;
      if (_looksLikePartyId(text)) return text;
    }
    return '';
  }

  String _extractCounterpartyName(Map<String, dynamic> item) {
    if (_isReferralBonus(item)) return '';

    final displayRaw = item['display'];
    final display = displayRaw is Map
        ? Map<String, dynamic>.from(displayRaw)
        : <String, dynamic>{};

    final direction = '${item['direction'] ?? ''}'.toUpperCase();

    final candidates = direction == 'IN'
        ? [
            display['counterpartyName'],
            display['senderName'],
            display['fromName'],
            display['primaryParty'],
            item['counterpartyName'],
            item['senderName'],
            item['fromName'],
            item['primaryParty'],
            item['from_name'],
            item['sender_name'],
          ]
        : [
            display['counterpartyName'],
            display['beneficiaryName'],
            display['receiverName'],
            display['recipientName'],
            display['toName'],
            display['primaryParty'],
            item['counterpartyName'],
            item['beneficiaryName'],
            item['receiverName'],
            item['recipientName'],
            item['toName'],
            item['to_name'],
            item['primaryParty'],
          ];

    return _pickFirstNonGeneric(candidates);
  }

  String _extractCounterpartyDpId(Map<String, dynamic> item) {
    if (_isReferralBonus(item)) return '';

    final displayRaw = item['display'];
    final display = displayRaw is Map
        ? Map<String, dynamic>.from(displayRaw)
        : <String, dynamic>{};

    final direction = '${item['direction'] ?? ''}'.toUpperCase();

    final candidates = direction == 'IN'
        ? [
            display['counterpartyDpId'],
            display['senderDpId'],
            display['fromDpId'],
            item['counterpartyDpId'],
            item['senderDpId'],
            item['fromDpId'],
            item['from_dp_id'],
            item['sender_dp_id'],
          ]
        : [
            display['counterpartyDpId'],
            display['beneficiaryDpId'],
            display['receiverDpId'],
            display['recipientDpId'],
            display['toDpId'],
            item['counterpartyDpId'],
            item['beneficiaryDpId'],
            item['receiverDpId'],
            item['recipientDpId'],
            item['toDpId'],
            item['to_dp_id'],
            item['beneficiary_dp_id'],
            item['receiver_dp_id'],
          ];

    return _pickFirstDpId(candidates);
  }

  String _extractCause(Map<String, dynamic> item) {
    if (_isReferralBonus(item)) {
      return _isReferralWelcomeBonus(item)
          ? 'Bonus de bienvenue par parrainage'
          : 'Bonus de parrainage';
    }

    final description = '${item['description'] ?? ''}'.trim();

    final displayRaw = item['display'];
    final display = displayRaw is Map
        ? Map<String, dynamic>.from(displayRaw)
        : <String, dynamic>{};

    final displayDescription = '${display['description'] ?? ''}'.trim();
    final displaySubtitle = '${display['subtitle'] ?? ''}'.trim();

    final counterpart = _extractCounterpartyName(item);
    final counterpartDpId = _extractCounterpartyDpId(item);

    for (final candidate in [
      description,
      displayDescription,
      displaySubtitle,
    ]) {
      final text = candidate.trim();
      if (text.isEmpty) continue;
      if (_isGenericText(text)) continue;
      if (text == counterpart) continue;
      if (text == counterpartDpId) continue;
      if (_looksLikePartyId(text)) continue;
      return text;
    }

    return '';
  }

  String _extractPrimaryParty(Map<String, dynamic> item) {
    if (_isReferralBonus(item)) {
      return _isReferralWelcomeBonus(item)
          ? 'Bonus de bienvenue'
          : 'Bonus de parrainage';
    }

    final counterpart = _extractCounterpartyName(item);
    if (counterpart.isNotEmpty) return counterpart;

    final counterpartDpId = _extractCounterpartyDpId(item);
    if (counterpartDpId.isNotEmpty) return counterpartDpId;

    final displayRaw = item['display'];
    final display = displayRaw is Map
        ? Map<String, dynamic>.from(displayRaw)
        : <String, dynamic>{};

    final explicit =
        '${item['primaryParty'] ?? display['primaryParty'] ?? ''}'.trim();

    if (explicit.isNotEmpty &&
        !_isGenericText(explicit) &&
        !_looksLikePartyId(explicit)) {
      return explicit;
    }

    return '';
  }

  String _buildNarrativeSummary(Map<String, dynamic> item) {
    final direction = '${item['direction'] ?? ''}'.toUpperCase();
    final isIncoming = direction == 'IN';

    final amount = _asInt(item['amount']);
    final createdAt = '${item['createdAt'] ?? ''}'.trim();
    final counterpart = _extractCounterpartyName(item);
    final counterpartDpId = _extractCounterpartyDpId(item);
    final balanceAfter = _asInt(item['balanceAfter']);
    final reference = '${item['reference'] ?? ''}'.trim();

    final amountText = '${_formatAmount(amount)} FCFA';
    final dateText = createdAt.isNotEmpty ? _formatDateTime(createdAt) : '';
    final balanceText =
        balanceAfter > 0 ? '${_formatAmount(balanceAfter)} FCFA' : '';
    final refText = reference.trim();
    final isGroup = _isGroupPartyId(counterpartDpId);

    if (_isReferralBonus(item)) {
      final bonusLabel = _isReferralWelcomeBonus(item)
          ? 'bonus de bienvenue par parrainage'
          : 'bonus de parrainage';

      final parts = <String>[
        'Vous avez reçu $amountText de $bonusLabel',
        if (dateText.isNotEmpty) 'le $dateText.',
        if (balanceText.isNotEmpty) 'Votre solde : $balanceText.',
        if (refText.isNotEmpty) 'Ref : $refText.',
      ];

      return parts.join(' ');
    }

    String target = '';
    if (counterpart.isNotEmpty && counterpartDpId.isNotEmpty) {
      target = '$counterpart ($counterpartDpId)';
    } else if (counterpart.isNotEmpty) {
      target = counterpart;
    } else if (counterpartDpId.isNotEmpty) {
      target = counterpartDpId;
    }

    if (isIncoming) {
      final parts = <String>[
        'Vous avez reçu $amountText',
        if (dateText.isNotEmpty) 'le $dateText',
        if (target.isNotEmpty) 'de $target.',
        if (balanceText.isNotEmpty) 'Votre solde : $balanceText.',
        if (refText.isNotEmpty) 'Ref : $refText.',
        'Merci d’utiliser DistribPay.',
      ];

      return parts.join(' ');
    }

    final parts = <String>[
      'Vous avez envoyé $amountText',
      if (dateText.isNotEmpty) 'le $dateText',
      if (target.isNotEmpty) isGroup ? 'au groupe $target.' : 'à $target.',
      if (balanceText.isNotEmpty) 'Votre solde : $balanceText.',
      if (refText.isNotEmpty) 'Ref : $refText.',
      'Merci d’utiliser DistribPay.',
    ];

    return parts.join(' ');
  }

  String _buildDialogTitle(Map<String, dynamic> item) {
    if (_isReferralBonus(item)) {
      return _isReferralWelcomeBonus(item)
          ? 'Bonus de bienvenue'
          : 'Bonus de parrainage';
    }

    final direction = '${item['direction'] ?? ''}'.toUpperCase();
    final isIncoming = direction == 'IN';

    final counterpart = _extractCounterpartyName(item);
    final counterpartDpId = _extractCounterpartyDpId(item);
    final isGroup = _isGroupPartyId(counterpartDpId);

    final base = isIncoming ? 'Transfert reçu' : 'Transfert envoyé';

    if (counterpart.isNotEmpty) {
      return isGroup ? '$base • Groupe $counterpart' : '$base • $counterpart';
    }

    if (counterpartDpId.isNotEmpty) {
      return isGroup
          ? '$base • Groupe $counterpartDpId'
          : '$base • $counterpartDpId';
    }

    return base;
  }

  _HistoryTotals _computeTotals(List<Map<String, dynamic>> items) {
    int totalIn = 0;
    int totalOut = 0;

    for (final item in items) {
      final direction = '${item['direction'] ?? ''}'.toUpperCase();
      final amount = _asInt(item['amount']);

      if (direction == 'IN') {
        totalIn += amount;
      } else {
        totalOut += amount;
      }
    }

    return _HistoryTotals(
      totalIn: totalIn,
      totalOut: totalOut,
      balance: totalIn - totalOut,
    );
  }

  Map<String, List<Map<String, dynamic>>> _groupByDay(
    List<Map<String, dynamic>> items,
  ) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};

    for (final item in items) {
      final key = '${item['_dayLabel'] ?? 'Historique'}';
      grouped.putIfAbsent(key, () => []);
      grouped[key]!.add(item);
    }

    return grouped;
  }

  void _showTransactionDetails(Map<String, dynamic> item) {
    final direction = '${item['direction'] ?? ''}'.toUpperCase();
    final isIncoming = direction == 'IN';
    final isReferral = _isReferralBonus(item);

    final amount = _asInt(item['amount']);
    final fee = _asInt(item['fee']);
    final netAmount = _asInt(item['netAmount']);
    final balanceAfter = _asInt(item['balanceAfter']);

    final uiRaw = item['ui'];
    final ui =
        uiRaw is Map ? Map<String, dynamic>.from(uiRaw) : <String, dynamic>{};

    final cause = _extractCause(item);
    final counterpart = _extractCounterpartyName(item);
    final counterpartDpId = _extractCounterpartyDpId(item);
    final reference = '${item['reference'] ?? ''}'.trim();
    final createdAt = '${item['createdAt'] ?? ''}'.trim();
    final badge = '${ui['badge'] ?? ui['label'] ?? ''}'.trim();
    final isGroup = _isGroupPartyId(counterpartDpId);

    final showNet = netAmount > 0 && netAmount != amount;

    final title = _buildDialogTitle(item);
    final narrative = _buildNarrativeSummary(item);

    final detailsText = [
      'Libellé: $title',
      'Résumé: $narrative',
      if (counterpart.isNotEmpty)
        'Contact: ${isGroup ? 'Groupe $counterpart' : counterpart}',
      if (counterpartDpId.isNotEmpty) 'ID: $counterpartDpId',
      if (cause.isNotEmpty) 'Motif: $cause',
      'Sens: ${isIncoming ? 'Entrée' : 'Sortie'}',
      'Montant: ${isIncoming ? '+' : '-'}${_formatAmount(amount)} FCFA',
      if (fee > 0) 'Frais: ${_formatAmount(fee)} FCFA',
      if (showNet) 'Net: ${_formatAmount(netAmount)} FCFA',
      if (balanceAfter > 0) 'Solde: ${_formatAmount(balanceAfter)} FCFA',
      if (reference.isNotEmpty) 'Référence: $reference',
      if (createdAt.isNotEmpty) 'Date: ${_formatDateTime(createdAt)}',
    ].join('\n');

    final iconBg = isReferral
        ? const Color(0xFF2D2455)
        : isIncoming
            ? const Color(0xFF183A28)
            : const Color(0xFF432229);

    final iconColor = isReferral
        ? const Color(0xFFB894FF)
        : isIncoming
            ? const Color(0xFF56E784)
            : const Color(0xFFFF7A7A);

    final icon = isReferral
        ? Icons.card_giftcard_rounded
        : isIncoming
            ? Icons.south_west_rounded
            : Icons.north_east_rounded;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.60),
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.82,
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF223240),
                    Color(0xFF1A2631),
                    Color(0xFF141E27),
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.09),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 24,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 40,
                          width: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: iconBg,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
                          ),
                          child: Icon(
                            icon,
                            color: iconColor,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              height: 1.18,
                            ),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            height: 34,
                            width: 34,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.07),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            narrative,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.4,
                              fontWeight: FontWeight.w700,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (counterpart.isNotEmpty) ...[
                            _DetailLine(
                              label: isGroup ? 'Groupe' : 'Contact',
                              value: counterpart,
                            ),
                            const SizedBox(height: 7),
                          ],
                          if (counterpartDpId.isNotEmpty) ...[
                            _DetailLine(
                              label: 'ID',
                              value: counterpartDpId,
                            ),
                            const SizedBox(height: 7),
                          ],
                          _DetailLine(
                            label: 'Montant',
                            value:
                                '${isIncoming ? '+' : '-'}${_formatAmount(amount)} FCFA',
                            valueColor: isIncoming
                                ? const Color(0xFF46D37A)
                                : const Color(0xFFFF6B6B),
                          ),
                          if (balanceAfter > 0) ...[
                            const SizedBox(height: 7),
                            _DetailLine(
                              label: 'Solde',
                              value: '${_formatAmount(balanceAfter)} FCFA',
                            ),
                          ],
                          if (cause.isNotEmpty) ...[
                            const SizedBox(height: 7),
                            _DetailLine(
                              label: 'Motif',
                              value: cause,
                            ),
                          ],
                          if (reference.isNotEmpty) ...[
                            const SizedBox(height: 7),
                            _DetailLine(
                              label: 'Référence',
                              value: reference,
                            ),
                          ],
                          if (createdAt.isNotEmpty) ...[
                            const SizedBox(height: 7),
                            _DetailLine(
                              label: 'Date',
                              value: _formatDateTime(createdAt),
                            ),
                          ],
                          if (fee > 0) ...[
                            const SizedBox(height: 7),
                            _DetailLine(
                              label: 'Frais',
                              value: '${_formatAmount(fee)} FCFA',
                            ),
                          ],
                          if (showNet) ...[
                            const SizedBox(height: 7),
                            _DetailLine(
                              label: 'Net',
                              value: '${_formatAmount(netAmount)} FCFA',
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _MiniBadge(
                                text: isIncoming ? 'ENTRÉE' : 'SORTIE',
                                color: isIncoming
                                    ? const Color(0xFF46D37A)
                                    : const Color(0xFFFF6B6B),
                              ),
                              if (isReferral)
                                const _MiniBadge(
                                  text: 'PARRAINAGE',
                                  color: Color(0xFFB894FF),
                                ),
                              if (badge.isNotEmpty)
                                _MiniBadge(
                                  text: badge,
                                  color: Colors.white70,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: detailsText),
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Détails copiés'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('Copier'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.check_rounded, size: 16),
                            label: const Text('Fermer'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2B64D8),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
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
        );
      },
    );
  }

  void _toggleFilters() {
    setState(() {
      _filtersExpanded = !_filtersExpanded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems = _visibleItems;
    final grouped = _groupByDay(visibleItems);
    final totals = _computeTotals(visibleItems);

    return Scaffold(
      backgroundColor: _bgSolid,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _bgTop,
              _bgBottom,
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: const SizedBox(
                  height: 56,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Historique",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          "Montant, ID, date, libellé",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white60,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: _HistorySearchBar(
                  controller: _searchController,
                  filtersExpanded: _filtersExpanded,
                  activeFilter: _activeFilter,
                  onToggleFilters: _toggleFilters,
                  onClear: () {
                    _searchController.clear();
                    setState(() {});
                  },
                  onFilterSelected: (value) {
                    setState(() {
                      _activeFilter = value;
                      _filtersExpanded = false;
                    });
                  },
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _handlePullToRefresh,
                  child: _loading
                      ? ListView(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 110),
                          children: const [
                            SizedBox(height: 8),
                            _HistorySummarySkeleton(),
                            SizedBox(height: 14),
                            _HistoryCardSkeleton(),
                            SizedBox(height: 8),
                            _HistoryCardSkeleton(),
                            SizedBox(height: 8),
                            _HistoryCardSkeleton(),
                          ],
                        )
                      : _error != null && _items.isEmpty
                          ? ListView(
                              padding: const EdgeInsets.all(24),
                              children: [
                                const SizedBox(height: 120),
                                const Icon(
                                  Icons.history_rounded,
                                  color: Colors.white54,
                                  size: 42,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                                const SizedBox(height: 16),
                                Center(
                                  child: ElevatedButton(
                                    onPressed: _loadInitial,
                                    child: const Text('Réessayer'),
                                  ),
                                ),
                              ],
                            )
                          : ListView(
                              controller: _scrollController,
                              padding:
                                  const EdgeInsets.fromLTRB(12, 10, 12, 110),
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  child: _refreshingTop
                                      ? Padding(
                                          key: const ValueKey('top_refreshing'),
                                          padding:
                                              const EdgeInsets.only(bottom: 10),
                                          child: Text(
                                            'Mise à jour des dernières transactions…',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.66,
                                              ),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        )
                                      : const SizedBox.shrink(
                                          key: ValueKey('top_refresh_idle'),
                                        ),
                                ),
                                _HistorySummaryCard(totals: totals),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Text(
                                      _searchController.text.trim().isEmpty &&
                                              _activeFilter == 'ALL'
                                          ? "Toutes les transactions"
                                          : "Résultats",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.6,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      "${visibleItems.length} élément${visibleItems.length > 1 ? 's' : ''}",
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.66,
                                        ),
                                        fontSize: 10.9,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                if (visibleItems.isEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFF223240),
                                          Color(0xFF18242F),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.08,
                                        ),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          blurRadius: 14,
                                          offset: const Offset(0, 8),
                                          color: Colors.black.withValues(
                                            alpha: 0.18,
                                          ),
                                        ),
                                      ],
                                    ),
                                    child: const Column(
                                      children: [
                                        Icon(
                                          Icons.search_off_rounded,
                                          color: Colors.white54,
                                          size: 28,
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          "Aucune transaction trouvée",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.2,
                                          ),
                                        ),
                                        SizedBox(height: 5),
                                        Text(
                                          "Essaie un montant, une référence, une date ou un autre mot-clé.",
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white60,
                                            fontSize: 10.8,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  ...grouped.entries.expand((entry) {
                                    final section = <Widget>[
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          top: 4,
                                          bottom: 8,
                                        ),
                                        child: Text(
                                          entry.key,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.8,
                                          ),
                                        ),
                                      ),
                                    ];

                                    for (final item in entry.value) {
                                      section.add(
                                        _HistoryCard(
                                          item: item,
                                          formatAmount: _formatAmount,
                                          relativeDate: _relativeDate,
                                          shortReference: _shortReference,
                                          buildTitle: _buildDialogTitle,
                                          buildSubtitle: _buildNarrativeSummary,
                                          isReferralBonus: _isReferralBonus,
                                          onTap: () =>
                                              _showTransactionDetails(item),
                                        ),
                                      );
                                      section.add(const SizedBox(height: 8));
                                    }

                                    return section;
                                  }),
                                if (_loadingMore)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child: Center(
                                      child: SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryTotals {
  final int totalIn;
  final int totalOut;
  final int balance;

  const _HistoryTotals({
    required this.totalIn,
    required this.totalOut,
    required this.balance,
  });
}

class _HistorySearchBar extends StatelessWidget {
  final TextEditingController controller;
  final bool filtersExpanded;
  final String activeFilter;
  final VoidCallback onToggleFilters;
  final VoidCallback onClear;
  final ValueChanged<String> onFilterSelected;

  const _HistorySearchBar({
    required this.controller,
    required this.filtersExpanded,
    required this.activeFilter,
    required this.onToggleFilters,
    required this.onClear,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF223240),
            Color(0xFF18242F),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 14,
            offset: const Offset(0, 8),
            color: Colors.black.withValues(alpha: 0.18),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            height: 48,
            child: Row(
              children: [
                const SizedBox(width: 12),
                Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: controller,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.4,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: "Montant, ID, référence, date...",
                      hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                if (controller.text.trim().isNotEmpty)
                  IconButton(
                    onPressed: onClear,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Colors.white.withValues(alpha: 0.74),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: onToggleFilters,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: filtersExpanded
                            ? const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF2B64D8),
                                  Color(0xFF4DA3FF),
                                ],
                              )
                            : null,
                        color: filtersExpanded
                            ? null
                            : Colors.white.withValues(alpha: 0.05),
                        border: Border.all(
                          color: filtersExpanded
                              ? const Color(0xFF72BAFF)
                              : Colors.white.withValues(alpha: 0.07),
                        ),
                        boxShadow: filtersExpanded
                            ? [
                                BoxShadow(
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                  color: const Color(0xFF4DA3FF)
                                      .withValues(alpha: 0.18),
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: Colors.white.withValues(alpha: 0.95),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 180),
            crossFadeState: filtersExpanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                children: [
                  _VerticalFilterTile(
                    label: 'Tous',
                    selected: activeFilter == 'ALL',
                    onTap: () => onFilterSelected('ALL'),
                  ),
                  const SizedBox(height: 6),
                  _VerticalFilterTile(
                    label: 'Entrées',
                    selected: activeFilter == 'IN',
                    onTap: () => onFilterSelected('IN'),
                  ),
                  const SizedBox(height: 6),
                  _VerticalFilterTile(
                    label: 'Sorties',
                    selected: activeFilter == 'OUT',
                    onTap: () => onFilterSelected('OUT'),
                  ),
                  const SizedBox(height: 6),
                  _VerticalFilterTile(
                    label: 'Parrainage',
                    selected: activeFilter == 'REFERRAL',
                    onTap: () => onFilterSelected('REFERRAL'),
                  ),
                  const SizedBox(height: 6),
                  _VerticalFilterTile(
                    label: "Aujourd’hui",
                    selected: activeFilter == 'TODAY',
                    onTap: () => onFilterSelected('TODAY'),
                  ),
                  const SizedBox(height: 6),
                  _VerticalFilterTile(
                    label: 'Semaine',
                    selected: activeFilter == 'WEEK',
                    onTap: () => onFilterSelected('WEEK'),
                  ),
                  const SizedBox(height: 6),
                  _VerticalFilterTile(
                    label: 'Mois',
                    selected: activeFilter == 'MONTH',
                    onTap: () => onFilterSelected('MONTH'),
                  ),
                ],
              ),
            ),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _VerticalFilterTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _VerticalFilterTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF2B64D8),
              Color(0xFF4DA3FF),
            ],
          )
        : null;

    final border = selected
        ? const Color(0xFF72BAFF)
        : Colors.white.withValues(alpha: 0.06);

    final text = selected ? Colors.white : Colors.white70;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          gradient: bg,
          color: bg == null ? Colors.white.withValues(alpha: 0.03) : null,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: text,
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_rounded,
                size: 16,
                color: Colors.white,
              ),
          ],
        ),
      ),
    );
  }
}

class _HistorySummaryCard extends StatelessWidget {
  final _HistoryTotals totals;

  const _HistorySummaryCard({required this.totals});

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF223240),
            Color(0xFF18242F),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 14,
            offset: const Offset(0, 8),
            color: Colors.black.withValues(alpha: 0.18),
          ),
        ],
      ),
      child: Column(
        children: [
          _SummaryLine(
            label: 'Entrées',
            value: '+${_formatAmount(totals.totalIn)} FCFA',
            valueColor: const Color(0xFF46D37A),
          ),
          const SizedBox(height: 7),
          _SummaryLine(
            label: 'Sorties',
            value: '-${_formatAmount(totals.totalOut)} FCFA',
            valueColor: const Color(0xFFFF6B6B),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Divider(
              height: 1,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          _SummaryLine(
            label: 'Solde net',
            value:
                '${totals.balance >= 0 ? '+' : '-'}${_formatAmount(totals.balance.abs())} FCFA',
            valueColor:
                totals.balance >= 0 ? Colors.white : const Color(0xFFFFD3D3),
            labelStyle: const TextStyle(
              color: Colors.white,
              fontSize: 13.2,
              fontWeight: FontWeight.w700,
            ),
            valueStyle: TextStyle(
              color:
                  totals.balance >= 0 ? Colors.white : const Color(0xFFFFD3D3),
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;

  const _SummaryLine({
    required this.label,
    required this.value,
    required this.valueColor,
    this.labelStyle,
    this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedLabelStyle = labelStyle ??
        const TextStyle(
          color: Colors.white,
          fontSize: 12.2,
          fontWeight: FontWeight.w600,
        );

    final resolvedValueStyle = valueStyle ??
        TextStyle(
          color: valueColor,
          fontSize: 12.4,
          fontWeight: FontWeight.w800,
        );

    return Row(
      children: [
        Expanded(child: Text(label, style: resolvedLabelStyle)),
        Text(value, style: resolvedValueStyle),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final String Function(int) formatAmount;
  final String Function(String) relativeDate;
  final String Function(String) shortReference;
  final String Function(Map<String, dynamic>) buildSubtitle;
  final String Function(Map<String, dynamic>) buildTitle;
  final bool Function(Map<String, dynamic>) isReferralBonus;
  final VoidCallback onTap;

  const _HistoryCard({
    required this.item,
    required this.formatAmount,
    required this.relativeDate,
    required this.shortReference,
    required this.buildSubtitle,
    required this.buildTitle,
    required this.isReferralBonus,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final direction = '${item['direction'] ?? ''}'.toUpperCase();
    final isIncoming = direction == 'IN';
    final isReferral = isReferralBonus(item);

    final amount = item['amount'] is num ? (item['amount'] as num).toInt() : 0;
    final reference = '${item['reference'] ?? ''}'.trim();
    final createdAt = '${item['createdAt'] ?? ''}'.trim();

    final title = buildTitle(item);
    final subtitle = buildSubtitle(item);

    final amountColor =
        isIncoming ? const Color(0xFF4ADE80) : const Color(0xFFFF7A7A);

    final iconBg = isReferral
        ? const Color(0xFF2D2455)
        : isIncoming
            ? const Color(0xFF183A28)
            : const Color(0xFF432229);

    final iconColor = isReferral
        ? const Color(0xFFB894FF)
        : isIncoming
            ? const Color(0xFF4ADE80)
            : const Color(0xFFFF7A7A);

    final icon = isReferral
        ? Icons.card_giftcard_rounded
        : isIncoming
            ? Icons.south_west_rounded
            : Icons.north_east_rounded;

    final metaParts = <String>[
      if (createdAt.isNotEmpty) relativeDate(createdAt),
      if (reference.isNotEmpty) shortReference(reference),
    ];

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF223240),
              Color(0xFF18242F),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
          ),
          boxShadow: [
            BoxShadow(
              blurRadius: 12,
              offset: const Offset(0, 7),
              color: Colors.black.withValues(alpha: 0.18),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 42,
              width: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: iconBg,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 19,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title.isEmpty
                              ? (isReferral
                                  ? 'Bonus de parrainage'
                                  : isIncoming
                                      ? 'Transfert reçu'
                                      : 'Transfert envoyé')
                              : title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.4,
                            height: 1.15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '${isIncoming ? '+' : '-'}${formatAmount(amount)} FCFA',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: amountColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (subtitle.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 11.2,
                        fontWeight: FontWeight.w600,
                        height: 1.28,
                      ),
                    ),
                  ],
                  if (metaParts.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      metaParts.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.50),
                        fontSize: 10.3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String text;
  final Color color;

  const _MiniBadge({
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color == Colors.white70 ? Colors.white : color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: resolvedColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: resolvedColor.withValues(alpha: 0.18),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: resolvedColor,
          fontSize: 8.9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailLine({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? Colors.white,
              fontSize: 11.2,
              fontWeight: FontWeight.w700,
              height: 1.28,
            ),
          ),
        ),
      ],
    );
  }
}

class _HistorySummarySkeleton extends StatelessWidget {
  const _HistorySummarySkeleton();

  @override
  Widget build(BuildContext context) {
    return const _HistorySkeletonCard(height: 112);
  }
}

class _HistoryCardSkeleton extends StatelessWidget {
  const _HistoryCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const _HistorySkeletonCard(height: 78);
  }
}

class _HistorySkeletonCard extends StatefulWidget {
  final double height;

  const _HistorySkeletonCard({
    required this.height,
  });

  @override
  State<_HistorySkeletonCard> createState() => _HistorySkeletonCardState();
}

class _HistorySkeletonCardState extends State<_HistorySkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return Container(
          height: widget.height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1.0 + (_controller.value * 2), 0),
              end: Alignment(1.0 + (_controller.value * 2), 0),
              colors: const [
                Color(0xFF223240),
                Color(0xFF2A3A48),
                Color(0xFF223240),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
        );
      },
    );
  }
}
