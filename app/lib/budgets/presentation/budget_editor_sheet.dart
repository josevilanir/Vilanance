import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/dates.dart';
import '../../theme/money_input.dart';
import '../../theme/tokens.dart';
import '../application/budgets_screen_providers.dart';
import '../application/tracking_service.dart';
import 'budget_texts.dart';

/// T12: editor de teto. Percentual / Valor fixo com conversão em tempo real,
/// média dos últimos 3 meses e nota de vigência (R10.6).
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
  late BudgetKind _kind = widget.line.budget?.kind ?? BudgetKind.fixedAmount;
  late int? _cents = widget.line.budget?.amountCents;
  late int? _basisPoints = widget.line.budget?.basisPoints;
  late final _percent = TextEditingController(
    text: switch (_basisPoints) {
      null => '',
      final bp => formatBasisPoints(bp).replaceAll('%', ''),
    },
  );

  bool get _percentMode => _kind == BudgetKind.percentOfIncome;

  BudgetTarget? get _target => _percentMode
      ? (_basisPoints == null ? null : BudgetTarget.percent(_basisPoints!))
      : (_cents == null ? null : BudgetTarget.fixed(_cents!));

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
    final value = _percentMode ? _basisPoints : _cents;
    final conversion = value == null
        ? null
        : budgetConversionText(_kind, value, widget.data.base.cents);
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
              onSelectionChanged: (s) => setState(() => _kind = s.single),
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
                onChanged: (v) =>
                    setState(() => _basisPoints = parseBasisPoints(v)),
              )
            else
              MoneyField(
                key: const Key('teto-valor'),
                cents: _cents,
                label: 'Valor por mês',
                onChanged: (cents) => setState(() => _cents = cents),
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
                  : 'Média dos últimos 3 meses: ${formatBrl(average)}',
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
