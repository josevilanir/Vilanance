import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/dates.dart';
import '../../../months/application/month_status_service.dart';
import '../../../theme/tokens.dart';

/// T06 item 5: Hoje · Ontem · calendário. Data futura não se escolhe (R9.11);
/// mês já completo mostra aviso, mas deixa salvar.
class DatePickerRow extends ConsumerWidget {
  const DatePickerRow({
    required this.date,
    required this.today,
    required this.onChanged,
    super.key,
  });

  final DateTime date;
  final DateTime today;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final yesterday = today.subtract(const Duration(days: 1));
    final isToday = date.isSameDay(today);
    final isYesterday = date.isSameDay(yesterday);
    final other = !isToday && !isYesterday;
    final month = YearMonth.of(date);
    final complete =
        ref.watch(monthCompletenessProvider(month)).value?.status ==
        MonthStatus.complete;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Data', style: text.labelMedium!.copyWith(color: c.textVariant)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Hoje'),
              selected: isToday,
              onSelected: (_) => onChanged(today),
            ),
            ChoiceChip(
              label: const Text('Ontem'),
              selected: isYesterday,
              onSelected: (_) => onChanged(yesterday),
            ),
            ChoiceChip(
              avatar: const Icon(Icons.calendar_month_outlined, size: 18),
              label: Text(other ? fullDate(date) : 'Outro dia'),
              selected: other,
              onSelected: (_) => _pick(context),
            ),
          ],
        ),
        if (complete)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, size: 16, color: c.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${monthTitle(month)} já está completo: confira se '
                    'este gasto já não veio na fatura ou no extrato.',
                    style: text.bodySmall!.copyWith(color: c.warning),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
