import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:distribpay/features/dashboard/widgets/dashboard_overlay_shared.dart';
import 'package:distribpay/features/scheduled_transfers/scheduled_transfer_api_service.dart';
import 'package:distribpay/features/transactions/transactions_api_service.dart';

/// ======================================================
/// ✅ OVERLAY : Programmer
/// ======================================================
class ScheduleActionOverlay extends StatefulWidget {
  const ScheduleActionOverlay({super.key});

  @override
  State<ScheduleActionOverlay> createState() => _ScheduleActionOverlayState();
}

class _ScheduleActionOverlayState extends State<ScheduleActionOverlay> {
  static const Color _violet = Color(0xFF8F6CFF);
  static const Color _violet2 = Color(0xFF6F5BFF);
  static const Color _violetSoft = Color(0xFFA99BFF);

  static const Color _card = Color(0xFF1A2330);
  static const Color _cardSoft = Color(0xFF223240);
  static const Color _fieldBg = Color(0xFF131C26);
  static const Color _panel = Color(0xFF16212C);

  bool _isCompactWidth(BuildContext context) {
    return MediaQuery.of(context).size.width < 375;
  }

  int _step = 0; // 0=form, 1=summary
  int _tab = 0; // 0=DistribPay, 1=Mobile Money
  int _frequencyIndex = 0; // 0=Ponctuel uniquement pour le moment

  final _toDpIdCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();

  bool _submitting = false;
  bool _previewLoading = false;
  String? _errorText;
  String? _previewError;
  DateTime? _scheduledDate;

  _ScheduleRecipientPreview? _beneficiary;
  Timer? _previewDebounce;

  static const _frequencyLabels = [
    'Ponctuel',
    'Hebdo',
    'Mensuel',
  ];

  static const _frequencyValues = [
    'ONE_TIME',
    'WEEKLY',
    'MONTHLY',
  ];

  @override
  void initState() {
    super.initState();
    _toDpIdCtrl.addListener(_onDpRecipientChanged);
    _mobileCtrl.addListener(_refreshUi);
    _amountCtrl.addListener(_refreshUi);
    _reasonCtrl.addListener(_refreshUi);
  }

  @override
  void dispose() {
    _previewDebounce?.cancel();
    _toDpIdCtrl.removeListener(_onDpRecipientChanged);
    _mobileCtrl.removeListener(_refreshUi);
    _amountCtrl.removeListener(_refreshUi);
    _reasonCtrl.removeListener(_refreshUi);

    _toDpIdCtrl.dispose();
    _mobileCtrl.dispose();
    _amountCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  int get _amount => int.tryParse(_amountCtrl.text.trim()) ?? 0;

  String get _frequencyValue => _frequencyValues[_frequencyIndex];

  bool get _isDp => _tab == 0;

  bool get _canContinue {
    if (_scheduledDate == null) return false;
    if (_amount <= 0) return false;
    if (_submitting || _previewLoading) return false;

    if (_frequencyValue != 'ONE_TIME') return false;

    if (_isDp) {
      return _beneficiary != null;
    }

    return _isValidMoMoNumber(_mobileCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    return DashboardActionCard(
      title: _step == 0 ? 'Programmer' : 'Vérification',
      icon: _step == 0 ? Icons.event_repeat_rounded : Icons.task_alt_rounded,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: _step == 0 ? _buildFormStep() : _buildSummaryStep(),
      ),
    );
  }

  Widget _buildFormStep() {
    final previewId = _normalizeDpId(_toDpIdCtrl.text);
    final mobile = _normalizePhone(_mobileCtrl.text);

    final hasPreviewCard = (_isDp &&
            (previewId.isNotEmpty ||
                _beneficiary != null ||
                _previewLoading ||
                (_previewError?.isNotEmpty ?? false))) ||
        (!_isDp && mobile.isNotEmpty);

    return Column(
      key: const ValueKey('schedule-form-step'),
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildHeroHeader(summary: false),
        const SizedBox(height: 10),
        _buildTopTabs(),
        const SizedBox(height: 10),
        if (hasPreviewCard) ...[
          _buildRecipientGlassCard(previewId, mobile),
          const SizedBox(height: 10),
        ],
        if (_isDp) ...[
          _buildFieldBlock(
            label: "ID destinataire",
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _toDpIdCtrl,
                  textCapitalization: TextCapitalization.characters,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    UpperCaseTextFormatter(),
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9-]')),
                    LengthLimitingTextInputFormatter(12),
                  ],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.4,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: _inputDeco(
                    hint: "DP-3EACK0Q ou GRP-CB3B371D",
                    helperText:
                        "Le destinataire peut être un utilisateur DistribPay ou un groupe.",
                  ),
                ),
                if (_previewError != null && _previewError!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Text(
                      _previewError!,
                      style: const TextStyle(
                        color: Color(0xFFFFB0B0),
                        fontSize: 10.3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ] else ...[
          _buildFieldBlock(
            label: "Numéro Mobile Money",
            child: TextField(
              controller: _mobileCtrl,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d+]')),
                LengthLimitingTextInputFormatter(16),
              ],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.4,
                fontWeight: FontWeight.w500,
              ),
              decoration: _inputDeco(
                hint: "+2290197000000",
                helperText:
                    "Le numéro sera utilisé lors de l’exécution du transfert",
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        _buildFieldBlock(
          label: "Montant (FCFA)",
          child: TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.4,
              fontWeight: FontWeight.w500,
            ),
            decoration: _inputDeco(
              hint: "5000",
              helperText: "Le montant sera débité immédiatement",
            ),
          ),
        ),
        const SizedBox(height: 10),
        _buildFieldBlock(
          label: "Motif",
          child: TextField(
            controller: _reasonCtrl,
            textInputAction: TextInputAction.next,
            maxLength: 180,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.4,
              fontWeight: FontWeight.w500,
            ),
            decoration: _inputDeco(
              hint: "Loyer / remboursement / aide familiale",
              helperText: "Visible dans l’historique et les notifications",
            ).copyWith(counterText: ''),
          ),
        ),
        const SizedBox(height: 10),
        _buildFieldBlock(
          label: "Fréquence",
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ScheduleFrequencySelector(
                currentIndex: _frequencyIndex,
                labels: _frequencyLabels,
                enabledIndexes: const {0},
                onChanged: (index) {
                  if (index != 0) {
                    setState(() {
                      _errorText =
                          "Seule la programmation ponctuelle est disponible pour le moment.";
                    });
                    return;
                  }

                  setState(() {
                    _frequencyIndex = index;
                    _errorText = null;
                  });
                },
              ),
              const SizedBox(height: 6),
              Text(
                "Seule l’option ponctuelle est activée actuellement.",
                style: TextStyle(
                  color: Colors.orange.withValues(alpha: 0.90),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _buildFieldBlock(
          label: "Date d’exécution",
          child: Builder(
            builder: (context) {
              final compact = _isCompactWidth(context);

              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _submitting ? null : _pickScheduledDate,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 11 : 12,
                    vertical: compact ? 11 : 12,
                  ),
                  decoration: BoxDecoration(
                    color: _fieldBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: compact ? 30 : 32,
                        width: compact ? 30 : 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.05),
                        ),
                        child: Icon(
                          Icons.schedule_rounded,
                          color: Colors.white.withValues(alpha: 0.78),
                          size: compact ? 15 : 16,
                        ),
                      ),
                      SizedBox(width: compact ? 8 : 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _scheduledDate == null
                                  ? "Choisir une date et une heure"
                                  : _formatDateTime(_scheduledDate!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _scheduledDate == null
                                    ? Colors.white.withValues(alpha: 0.44)
                                    : Colors.white,
                                fontSize: compact ? 12.0 : 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: compact ? 2 : 3),
                            Text(
                              _scheduledDate == null
                                  ? "Exécution future obligatoire"
                                  : "Appuie pour modifier",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.54),
                                fontSize: compact ? 9.8 : 10.1,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: compact ? 6 : 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white.withValues(alpha: 0.32),
                        size: compact ? 18 : 20,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        _buildInfoBox(
          "Après confirmation, le montant est réservé immédiatement. L’annulation libre n’est pas autorisée. Une seule rectification peut être prévue selon les règles backend.",
        ),
        if (_errorText != null && _errorText!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          _buildErrorBox(_errorText!),
        ],
        const SizedBox(height: 12),
        _buildPrimaryButton(
          text: _previewLoading ? "Vérification..." : "Continuer",
          enabled: _canContinue,
          loading: false,
          onPressed: _canContinue ? _goToSummary : null,
        ),
      ],
    );
  }

  Widget _buildSummaryStep() {
    final amount = _amount;
    final desc = _reasonCtrl.text.trim();

    final titleValue = _isDp
        ? (_beneficiary?.displayName ?? 'Destinataire DistribPay')
        : _resolveMoMoLabel(_mobileCtrl.text);

    final subValue = _isDp
        ? (_beneficiary?.dpId ?? _normalizeDpId(_toDpIdCtrl.text))
        : _normalizePhone(_mobileCtrl.text);

    return Column(
      key: const ValueKey('schedule-summary-step'),
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildHeroHeader(summary: true),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Bénéficiaire",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.56),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                titleValue,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subValue,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.66),
                  fontSize: 10.8,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
                child: Column(
                  children: [
                    DashboardPreviewDetailLine(
                      label: 'Montant',
                      value: '${_formatAmount(amount)} FCFA',
                      valueColor: const Color(0xFF83E685),
                    ),
                    const SizedBox(height: 7),
                    DashboardPreviewDetailLine(
                      label: 'Fréquence',
                      value: _frequencyLabels[_frequencyIndex],
                    ),
                    const SizedBox(height: 7),
                    DashboardPreviewDetailLine(
                      label: 'Date',
                      value: _scheduledDate != null
                          ? _formatDateTime(_scheduledDate!)
                          : '—',
                    ),
                    if (desc.isNotEmpty) ...[
                      const SizedBox(height: 7),
                      DashboardPreviewDetailLine(
                        label: 'Motif',
                        value: desc,
                      ),
                    ],
                    const SizedBox(height: 7),
                    const DashboardPreviewDetailLine(
                      label: 'Débit',
                      value: 'Immédiat',
                      valueColor: Color(0xFFFFD166),
                    ),
                    const SizedBox(height: 7),
                    const DashboardPreviewDetailLine(
                      label: 'Annulation',
                      value: 'Non autorisée',
                      valueColor: Color(0xFFFF8A8A),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _buildInfoBox(
          "Après validation, le montant reste réservé jusqu’à l’exécution. Le transfert sera traité automatiquement à la date programmée côté système.",
        ),
        if (_errorText != null && _errorText!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          _buildErrorBox(_errorText!),
        ],
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 340;

            if (compact) {
              return Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () {
                              setState(() {
                                _step = 0;
                                _errorText = null;
                              });
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text(
                        "Retour",
                        style: TextStyle(
                          fontSize: 12.6,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildPrimaryButton(
                    text: "Confirmer",
                    enabled: !_submitting,
                    loading: _submitting,
                    onPressed: _submitting ? null : _confirmSchedule,
                  ),
                ],
              );
            }

            return Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () {
                              setState(() {
                                _step = 0;
                                _errorText = null;
                              });
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text(
                        "Retour",
                        style: TextStyle(
                          fontSize: 12.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildPrimaryButton(
                    text: "Confirmer",
                    enabled: !_submitting,
                    loading: _submitting,
                    onPressed: _submitting ? null : _confirmSchedule,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildHeroHeader({required bool summary}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _violetSoft.withValues(alpha: 0.18),
            _violet.withValues(alpha: 0.10),
            const Color(0xFF1A2330),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          Container(
            height: 34,
            width: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [_violetSoft, _violet],
              ),
            ),
            child: Icon(
              summary ? Icons.task_alt_rounded : Icons.schedule_rounded,
              color: Colors.white,
              size: 17,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            summary ? "Vérifier la programmation" : "Programmer un transfert",
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16.6,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            summary
                ? "Contrôlez les détails avant validation définitive."
                : "Planifie un envoi DistribPay ou Mobile Money à une date future.",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 10.9,
              height: 1.3,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopTabs() {
    final compact = _isCompactWidth(context);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTopTabButton(
              label: 'DistribPay',
              active: _tab == 0,
              onTap: () {
                setState(() {
                  _tab = 0;
                  _errorText = null;
                  _previewError = null;
                });
              },
            ),
          ),
          Expanded(
            child: _buildTopTabButton(
              label: compact ? 'MoMo' : 'Mobile Money',
              active: _tab == 1,
              onTap: () {
                setState(() {
                  _tab = 1;
                  _errorText = null;
                  _previewError = null;
                  _beneficiary = null;
                  _previewLoading = false;
                  _previewDebounce?.cancel();
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopTabButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final compact = _isCompactWidth(context);

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(vertical: compact ? 9 : 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient:
              active ? const LinearGradient(colors: [_violet, _violet2]) : null,
          color: active ? null : Colors.transparent,
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: active
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.72),
                fontWeight: FontWeight.w700,
                fontSize: compact ? 10.7 : 11.2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldBlock({
    required String label,
    required Widget child,
  }) {
    final compact = _isCompactWidth(context);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        compact ? 10 : 11,
        compact ? 9 : 10,
        compact ? 10 : 11,
        compact ? 10 : 11,
      ),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(compact ? 15 : 16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.90),
              fontWeight: FontWeight.w700,
              fontSize: compact ? 11.1 : 11.4,
            ),
          ),
          SizedBox(height: compact ? 6 : 7),
          child,
        ],
      ),
    );
  }

  Widget _buildRecipientGlassCard(String previewId, String mobile) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _cardSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 36,
            width: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: _isDp
                    ? (previewId.startsWith('GRP-')
                        ? const [Color(0xFFFFB020), Color(0xFF8F6CFF)]
                        : const [Color(0xFF4DA3FF), _violet])
                    : const [Color(0xFF20D6B5), Color(0xFF4DA3FF)],
              ),
            ),
            child: Text(
              _isDp ? (previewId.startsWith('GRP-') ? 'GRP' : 'DP') : 'MM',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: _isDp
                ? _buildDpPreviewText(previewId)
                : _buildMomoPreviewText(mobile),
          ),
          const SizedBox(width: 8),
          Text(
            _amount > 0 ? '${_formatAmount(_amount)} FCFA' : '—',
            style: TextStyle(
              color: const Color(0xFF83E685).withValues(alpha: 0.96),
              fontSize: 10.9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String text,
    required bool enabled,
    required bool loading,
    required VoidCallback? onPressed,
  }) {
    final compact = _isCompactWidth(context);

    return SizedBox(
      width: double.infinity,
      height: compact ? 46 : 50,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: enabled
              ? const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [_violet, _violet2],
                )
              : LinearGradient(
                  colors: [
                    _violet.withValues(alpha: 0.28),
                    _violet2.withValues(alpha: 0.24),
                  ],
                ),
          borderRadius: BorderRadius.circular(compact ? 15 : 17),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                    color: _violet.withValues(alpha: 0.22),
                  ),
                ]
              : null,
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(compact ? 15 : 17),
            ),
          ),
          child: loading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: compact ? 12.8 : 13.4,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildErrorBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFF6B6B).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFFF6B6B).withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFFF8A8A),
            size: 16,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFFFFC1C1),
                fontSize: 10.6,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: Color(0xFFFFD166),
            size: 16,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 10.4,
                height: 1.3,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDpPreviewText(String previewId) {
    if (_previewLoading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            previewId.isEmpty ? 'DP-… ou GRP-…' : previewId,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Vérification du bénéficiaire...',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    if (_beneficiary != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _beneficiary!.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _beneficiary!.dpId,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          previewId.isEmpty ? 'DP-… ou GRP-…' : previewId,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Nom du destinataire affiché ici',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.58),
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildMomoPreviewText(String mobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _resolveMoMoLabel(mobile),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          mobile.isEmpty ? 'Numéro en attente' : mobile,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.58),
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Future<void> _pickScheduledDate() async {
    final now = DateTime.now();

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(minutes: 5)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 3650)),
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();

        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: _violet,
              secondary: _violetSoft,
              surface: Color(0xFF1A2330),
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: Color(0xFF1A2330),
            ),
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.0),
            ),
            child: child,
          ),
        );
      },
    );

    if (pickedDate == null || !mounted) return;

    final candidateToday = pickedDate.year == now.year &&
        pickedDate.month == now.month &&
        pickedDate.day == now.day;

    int nextMinute = now.minute + 5;
    int nextHour = now.hour;

    if (nextMinute >= 60) {
      nextHour = (nextHour + 1) % 24;
      nextMinute = nextMinute % 60;
    }

    final initialTime = candidateToday
        ? TimeOfDay(hour: nextHour, minute: nextMinute)
        : const TimeOfDay(hour: 9, minute: 0);

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();

        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: _violet,
              secondary: _violetSoft,
              surface: Color(0xFF1A2330),
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: Color(0xFF1A2330),
            ),
            timePickerTheme: TimePickerThemeData(
              backgroundColor: const Color(0xFF1A2330),
              hourMinuteShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              dayPeriodShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              dialBackgroundColor: Colors.white.withValues(alpha: 0.06),
              hourMinuteTextColor: Colors.white,
              dialHandColor: _violetSoft,
              entryModeIconColor: Colors.white70,
            ),
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.0),
              alwaysUse24HourFormat: true,
            ),
            child: child,
          ),
        );
      },
    );

    if (pickedTime == null || !mounted) return;

    final selected = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (!selected.isAfter(now)) {
      setState(() {
        _errorText = "Choisis une heure future.";
      });
      return;
    }

    setState(() {
      _scheduledDate = selected;
      _errorText = null;
    });
  }

  void _goToSummary() {
    if (_frequencyValue != 'ONE_TIME') {
      setState(() {
        _errorText =
            "Seule la programmation ponctuelle est disponible pour le moment.";
      });
      return;
    }

    if (!_canContinue) {
      setState(() {
        _errorText = "Complète correctement les informations.";
      });
      return;
    }

    if (!_isDp && !_isValidMoMoNumber(_mobileCtrl.text)) {
      setState(() {
        _errorText = "Numéro Mobile Money invalide.";
      });
      return;
    }

    setState(() {
      _step = 1;
      _errorText = null;
    });
  }

  Future<void> _confirmSchedule() async {
    final pin = await _askPin(context);
    if (pin == null || pin.trim().length != 5) return;

    if (_scheduledDate == null) {
      setState(() {
        _errorText = "Choisis une date d’exécution.";
      });
      return;
    }

    if (_frequencyValue != 'ONE_TIME') {
      setState(() {
        _errorText =
            "Seule la programmation ponctuelle est disponible pour le moment.";
      });
      return;
    }

    if (_isDp && _beneficiary == null) {
      setState(() {
        _errorText = "Destinataire ou groupe invalide ou non vérifié.";
      });
      return;
    }

    if (!_isDp && !_isValidMoMoNumber(_mobileCtrl.text)) {
      setState(() {
        _errorText = "Numéro Mobile Money invalide.";
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      await ScheduledTransferApiService.createScheduledTransfer(
        destinationType: _isDp ? 'DISTRIBPAY' : 'MOBILE_MONEY',
        toDpId: _isDp ? _beneficiary!.dpId : null,
        toMobileNumber: _isDp ? null : _normalizePhone(_mobileCtrl.text),
        amount: _amount,
        executeAt: _scheduledDate!,
        description: _reasonCtrl.text.trim(),
        frequency: _frequencyValue,
        pin: pin,
      );

      if (!mounted) return;

      Navigator.of(context).pop();

      final targetLabel =
          _isDp ? _beneficiary!.displayName : _normalizePhone(_mobileCtrl.text);

      _showSuccessToast(
        context,
        title: 'Transfert programmé',
        message:
            'Votre transfert vers $targetLabel a été enregistré avec succès.',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorText = ScheduledTransferApiService.getScheduleErrorMessage(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  void _showSuccessToast(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    final messenger = ScaffoldMessenger.of(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          duration: const Duration(seconds: 3),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: const Color(0xFF17181C),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFF8F6CFF).withValues(alpha: 0.22),
              ),
              boxShadow: [
                BoxShadow(
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                  color: Colors.black.withValues(alpha: 0.28),
                ),
                BoxShadow(
                  blurRadius: 22,
                  offset: const Offset(0, 0),
                  color: const Color(0xFF8F6CFF).withValues(alpha: 0.08),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 38,
                  width: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF8F6CFF),
                        Color(0xFF6F5BFF),
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.8,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        message,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.76),
                          fontSize: 11.4,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  }

  Future<String?> _askPin(BuildContext context) async {
    final ctrl = TextEditingController();
    String? out;
    bool hidden = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            return DashboardActionOverlayShell(
              maxWidth: 290,
              margin: const EdgeInsets.all(24),
              blurSigma: 6.0,
              child: DashboardActionCard(
                title: "Confirmer PIN",
                icon: Icons.lock_outline,
                body: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "PIN",
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.80),
                          fontWeight: FontWeight.w700,
                          fontSize: 11.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: ctrl,
                      obscureText: hidden,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                      ],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.4,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: "•••••",
                        hintStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.35),
                          fontSize: 12,
                        ),
                        filled: true,
                        fillColor: _fieldBg,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setLocalState(() => hidden = !hidden);
                          },
                          icon: Icon(
                            hidden
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: Colors.white.withValues(alpha: 0.58),
                            size: 18,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.04),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.04),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text(
                                "Annuler",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: ElevatedButton(
                              onPressed: () {
                                final v = ctrl.text.trim();
                                if (v.length != 5) return;
                                out = v;
                                Navigator.of(context).pop();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _violet,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                "Confirmer",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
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
            );
          },
        );
      },
    );

    ctrl.dispose();
    return out;
  }

  void _refreshUi() {
    if (!mounted) return;
    setState(() {
      _errorText = null;
    });
  }

  void _onDpRecipientChanged() {
    if (!mounted) return;

    final raw = _normalizeDpId(_toDpIdCtrl.text);

    setState(() {
      _errorText = null;
      _previewError = null;
      _beneficiary = null;
    });

    _previewDebounce?.cancel();

    if (!_isDp || !_canPreviewRecipient(raw)) return;

    _previewDebounce = Timer(const Duration(milliseconds: 450), () {
      _loadBeneficiaryPreview(raw);
    });
  }

  Future<void> _loadBeneficiaryPreview(String normalizedDpId) async {
    final expected = normalizedDpId.trim().toUpperCase();
    if (!_canPreviewRecipient(expected)) return;

    setState(() {
      _previewLoading = true;
      _previewError = null;
      _beneficiary = null;
    });

    try {
      final preview = await TransactionsApiService.previewInternalTransfer(
        toDpId: expected,
      );

      final current = _normalizeDpId(_toDpIdCtrl.text);
      if (!mounted || current != expected) return;

      final rawBeneficiary =
          preview['beneficiary'] ?? preview['group'] ?? preview['recipient'];

      if (rawBeneficiary is! Map) {
        throw Exception('RECEIVER_NOT_FOUND');
      }

      final map = Map<String, dynamic>.from(rawBeneficiary);

      final nestedGroup = map['group'] is Map
          ? Map<String, dynamic>.from(map['group'])
          : <String, dynamic>{};

      final name = (map['name'] ??
              map['displayName'] ??
              map['groupName'] ??
              map['group_name'] ??
              nestedGroup['name'] ??
              nestedGroup['groupName'] ??
              nestedGroup['group_name'] ??
              '')
          .toString()
          .trim();

      final dpId = (map['dp_id'] ??
              map['dpId'] ??
              map['groupId'] ??
              map['group_id'] ??
              nestedGroup['dp_id'] ??
              nestedGroup['dpId'] ??
              nestedGroup['groupId'] ??
              nestedGroup['group_id'] ??
              expected)
          .toString()
          .trim()
          .toUpperCase();

      final firstName =
          (map['first_name'] ?? map['firstName'] ?? '').toString().trim();
      final lastName =
          (map['last_name'] ?? map['lastName'] ?? '').toString().trim();

      if (name.isEmpty || dpId.isEmpty) {
        throw Exception('RECEIVER_NOT_FOUND');
      }

      setState(() {
        _beneficiary = _ScheduleRecipientPreview(
          name: name,
          dpId: dpId,
          firstName: firstName,
          lastName: lastName,
        );
        _previewLoading = false;
        _previewError = null;
      });
    } catch (e) {
      final current = _normalizeDpId(_toDpIdCtrl.text);
      if (!mounted || current != expected) return;

      setState(() {
        _previewLoading = false;
        _beneficiary = null;
        _previewError = _readPreviewErrorMessage(e);
      });
    }
  }

  String _readPreviewErrorMessage(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();

    if (raw.contains('RECEIVER_NOT_FOUND')) {
      return 'Destinataire ou groupe introuvable.';
    }
    if (raw.contains('RECEIVER_INACTIVE')) {
      return 'Le destinataire est inactif.';
    }
    if (raw.contains('SELF_TRANSFER')) {
      return 'Tu ne peux pas programmer un transfert vers toi-même.';
    }
    if (raw.contains('UNAUTHENTICATED') || raw.contains('SESSION_EXPIRED')) {
      return 'Session expirée. Reconnecte-toi.';
    }
    if (raw.contains('REQUEST_TIMEOUT')) {
      return 'Vérification expirée. Réessaie.';
    }
    if (raw.contains('NO_INTERNET')) {
      return 'Pas de connexion Internet.';
    }

    return 'Impossible de vérifier le destinataire.';
  }

  String _normalizePhone(String v) {
    return v.replaceAll(RegExp(r'[^\d+]'), '').trim();
  }

  bool _isValidMoMoNumber(String value) {
    return RegExp(r'^\+?\d{8,15}$').hasMatch(_normalizePhone(value));
  }

  String _resolveMoMoLabel(String rawPhone) {
    final phone = _normalizePhone(rawPhone);

    if (phone.startsWith('+22997') || phone.startsWith('+22996')) {
      return 'MTN Mobile Money';
    }
    if (phone.startsWith('+22995') || phone.startsWith('+22994')) {
      return 'Moov Money';
    }
    return 'Mobile Money';
  }

  bool _isUserDpId(String value) {
    return RegExp(r'^DP-[A-Z0-9]{7}$').hasMatch(value.trim().toUpperCase());
  }

  bool _isGroupDpId(String value) {
    return RegExp(r'^GRP-[A-Z0-9]{8}$').hasMatch(value.trim().toUpperCase());
  }

  bool _isShortUserId(String value) {
    return RegExp(r'^[A-Z0-9]{7}$').hasMatch(value.trim().toUpperCase());
  }

  bool _isShortGroupId(String value) {
    return RegExp(r'^[A-Z0-9]{8}$').hasMatch(value.trim().toUpperCase());
  }

  bool _canPreviewRecipient(String value) {
    final normalized = value.trim().toUpperCase();
    return _isUserDpId(normalized) || _isGroupDpId(normalized);
  }

  String _normalizeDpId(String raw) {
    final value = raw.trim().toUpperCase().replaceAll(' ', '');

    if (value.isEmpty) return '';

    if (_isUserDpId(value) || _isGroupDpId(value)) {
      return value;
    }

    if (_isShortUserId(value)) {
      return 'DP-$value';
    }

    if (_isShortGroupId(value)) {
      return 'GRP-$value';
    }

    return value;
  }

  InputDecoration _inputDeco({
    required String hint,
    String? prefixText,
    String? helperText,
  }) {
    return InputDecoration(
      prefixText: prefixText,
      prefixStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      hintText: hint,
      helperText: helperText,
      helperStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.40),
        fontSize: 9.6,
        fontWeight: FontWeight.w500,
      ),
      hintStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.32),
        fontSize: 12,
      ),
      filled: true,
      fillColor: _fieldBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
      ),
    );
  }

  String _formatAmount(int value) {
    return value.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]} ',
        );
  }
}

String _formatDateTime(DateTime dt) {
  final dd = dt.day.toString().padLeft(2, '0');
  final mm = dt.month.toString().padLeft(2, '0');
  final yyyy = dt.year.toString();
  final hh = dt.hour.toString().padLeft(2, '0');
  final mn = dt.minute.toString().padLeft(2, '0');
  return '$dd/$mm/$yyyy • $hh:$mn';
}

/// ======================================================
/// ✅ Preview bénéficiaire Programmer
/// ======================================================
class _ScheduleRecipientPreview {
  final String name;
  final String dpId;
  final String firstName;
  final String lastName;

  const _ScheduleRecipientPreview({
    required this.name,
    required this.dpId,
    required this.firstName,
    required this.lastName,
  });

  String get displayName {
    final merged = [firstName, lastName]
        .where((e) => e.trim().isNotEmpty)
        .join(' ')
        .trim();

    return merged.isNotEmpty ? merged : name;
  }

  bool get isGroup => dpId.trim().toUpperCase().startsWith('GRP-');
}

/// ======================================================
/// ✅ Fréquence Programmer
/// ======================================================
class _ScheduleFrequencySelector extends StatelessWidget {
  final int currentIndex;
  final List<String> labels;
  final ValueChanged<int> onChanged;
  final Set<int> enabledIndexes;

  const _ScheduleFrequencySelector({
    required this.currentIndex,
    required this.labels,
    required this.onChanged,
    this.enabledIndexes = const {0},
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.of(context).size.width < 375;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFF202838),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final active = index == currentIndex;
          final enabled = enabledIndexes.contains(index);

          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onChanged(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(vertical: compact ? 9 : 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: active && enabled
                      ? const LinearGradient(
                          colors: [
                            Color(0xFF8F6CFF),
                            Color(0xFF6F5BFF),
                          ],
                        )
                      : null,
                  color: active && enabled ? null : Colors.transparent,
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      labels[index],
                      maxLines: 1,
                      style: TextStyle(
                        color: enabled
                            ? (active
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.70))
                            : Colors.white.withValues(alpha: 0.26),
                        fontSize: compact ? 10.0 : 10.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
