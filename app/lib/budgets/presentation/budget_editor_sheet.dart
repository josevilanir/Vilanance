import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/dates.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/money_input.dart';
import '../../theme/tokens.dart';
import '../application/budgets_screen_providers.dart';
import '../application/limit_draft.dart';
import '../application/tracking_service.dart';
import 'budget_texts.dart';
import 'limit_drag_bar.dart';
import 'limit_keypad_sheet.dart';

Future<void> showBudgetEditor(
  BuildContext context, {
  required BudgetLine line,
  required BudgetsScreenData data,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => BudgetEditorSheet(line: line, data: data),
);

class BudgetEditorSheet extends ConsumerStatefulWidget {
  const BudgetEditorSheet({required this.line, required this.data, super.key});

  final BudgetLine line;
  final BudgetsScreenData data;

  @override
  ConsumerState<BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends ConsumerState<BudgetEditorSheet> {
  static const _fallbackLimitCents = 20000;

  late BudgetKind _kind = widget.line.budget?.kind ?? BudgetKind.fixedAmount;
  late int? _cents = widget.line.budget == null
      ? _startingLimit
      : widget.line.budget!.amountCents;
  late int? _basisPoints = widget.line.budget?.basisPoints;
  bool _isEdited = false;
  bool _isTooSmall = false;
  late final _percent = TextEditingController(text: _percentText);

  bool get _percentMode => _kind == BudgetKind.percentOfIncome;

  int? get _base => widget.data.base.cents;

  int get _startingLimit {
    final average = widget.line.averageCents ?? 0;
    if (average > 0) return average;
    final spent = widget.line.spentCents;
    return spent > 0 ? spent : _fallbackLimitCents;
  }

  String get _percentText => switch (_basisPoints) {
    null => '',
    final points => formatBasisPoints(points).replaceAll('%', ''),
  };

  BudgetTarget? get _target => _percentMode
      ? (_basisPoints == null ? null : BudgetTarget.percent(_basisPoints!))
      : (_cents == null ? null : BudgetTarget.fixed(_cents!));

  int? get _limit {
    if (!_percentMode) return _cents;
    final base = _base;
    final points = _basisPoints;
    return base == null || points == null ? null : percentOfCents(base, points);
  }

  void _switchKind(BudgetKind kind) => setState(() {
    final current = _limit;
    final limit = current ?? _startingLimit;
    final base = _base;
    _kind = kind;
    _isTooSmall = false;
    if (_target != null && (!_isEdited || current == null)) return;
    _isEdited = false;
    if (!_percentMode) {
      _cents = limit;
    } else if (base != null && canBePercentOf(limit, base)) {
      _basisPoints = basisPointsOf(limit, base);
      _percent.text = _percentText;
    }
  });

  void _drag(int cents) {
    final current = _target;
    if (refusesPercent(current, cents: cents, baseCents: _base)) {
      setState(() => _isTooSmall = true);
      return;
    }
    _apply(limitChange(current: current, cents: cents, baseCents: _base));
  }

  void _apply(LimitChange? change) {
    if (change == null) return;
    setState(() {
      _isEdited = true;
      _isTooSmall = false;
      if (_percentMode) {
        _basisPoints = change.target.value;
        _percent.text = _percentText;
      } else {
        _cents = change.target.value;
      }
    });
  }

  LimitChange? _nudged({required bool up}) => switch (_limit) {
    null => null,
    final limit => nudgedLimit(
      current: _target,
      limitCents: limit,
      baseCents: _base,
      up: up,
    ),
  };

  Future<void> _type({required bool discreet}) async {
    final cents = await showLimitKeypad(
      context,
      name: widget.line.category.name,
      currentCents: _cents,
      percentBaseCents: null,
      discreet: discreet,
    );
    if (cents != null && mounted) _drag(cents);
  }

  Widget _amountButton({required bool discreet}) {
    final value = formatBrl(_cents ?? 0, discreet: discreet);
    void type() => _type(discreet: discreet);
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: true,
        label: 'Editar valor por mês, $value',
        onTap: type,
        excludeSemantics: true,
        child: TextButton(
          key: const Key('teto-valor'),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: type,
          child: Text('$value por mês'),
        ),
      ),
    );
  }

  Widget _dragBar(int limit, {required bool discreet}) => LimitDragBar(
    categoryId: widget.line.category.id,
    name: widget.line.category.name,
    limitCents: limit,
    spentCents: widget.line.spentCents,
    upCents: _nudged(up: true)?.limitCents,
    downCents: _nudged(up: false)?.limitCents,
    discreet: discreet,
    ceilingCents: limitCeiling(_target, _base),
    currentLimit: () => _limit!,
    onRelease: _drag,
    onNudge: ({required up}) => _apply(_nudged(up: up)),
  );

  @override
  void dispose() {
    _percent.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(TrackingService) action) async {
    await action(ref.read(trackingServiceProvider));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall!.copyWith(color: c.textVariant);
    final category = widget.line.category;
    final average = widget.line.averageCents;
    final discreet = ref.watch(discreetModeProvider);
    final limit = _limit;
    final value = _percentMode ? _basisPoints : _cents;
    final conversion = value == null
        ? null
        : budgetConversionText(_kind, value, _base, discreet: discreet);
    final overIncome =
        _percentMode &&
        _basisPoints != null &&
        widget.data.percentOverIncomeWith(category.id, _basisPoints!);
    final target = _target;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Teto de ${category.name}', style: text.titleLarge),
            const SizedBox(height: 16),
            SegmentedButton<BudgetKind>(
              segments: const [
                ButtonSegment(
                  value: BudgetKind.percentOfIncome,
                  label: Text('Percentual'),
                ),
                ButtonSegment(
                  value: BudgetKind.fixedAmount,
                  label: Text('Valor fixo'),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => _switchKind(s.single),
            ),
            const SizedBox(height: 16),
            if (_percentMode)
              TextField(
                key: const Key('teto-percentual'),
                controller: _percent,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Percentual das entradas',
                  suffixText: '%',
                ),
                onTapOutside: dismissNumericKeyboard,
                onChanged: (v) => setState(() {
                  _isEdited = true;
                  _isTooSmall = false;
                  _basisPoints = parseBasisPoints(v);
                }),
              )
            else
              _amountButton(discreet: discreet),
            if (limit != null && limit > 0) _dragBar(limit, discreet: discreet),
            if (_isTooSmall)
              Semantics(
                liveRegion: true,
                child: Text(
                  percentTooSmallMessage,
                  style: text.bodySmall!.copyWith(color: c.danger),
                ),
              ),
            const SizedBox(height: 8),
            if (conversion != null) Text(conversion, style: text.bodyMedium),
            if (overIncome)
              Text(
                'Os tetos em % passam de 100% das entradas.',
                style: text.bodySmall!.copyWith(color: c.warning),
              ),
            const SizedBox(height: 8),
            Text(
              average == null
                  ? 'Sem meses anteriores para calcular a média.'
                  : 'Média dos últimos 3 meses: ${formatBrl(average, discreet: discreet)}',
              style: muted,
            ),
            Text(
              'Vale a partir de ${monthName(widget.data.month)}. '
              'Os meses anteriores não mudam.',
              style: muted,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: target == null || target.value <= 0
                  ? null
                  : () => _run((s) => s.setBudget(category.id, target)),
              child: const Text('Salvar teto'),
            ),
            if (widget.line.budget != null)
              TextButton(
                onPressed: () => _run((s) => s.clearBudget(category.id)),
                child: const Text('Sem teto'),
              ),
          ],
        ),
      ),
    );
  }
}
