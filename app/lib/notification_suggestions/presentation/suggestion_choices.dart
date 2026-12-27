import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../database/app_database.dart';
import '../../theme/category_badge.dart';
import '../../theme/choice_sheet.dart';
import '../application/review_queue.dart';

const _badgeSize = 32.0;

Future<String?> pickSuggestionCategory(
  BuildContext context, {
  required Iterable<CategoryRow> categories,
  required String? current,
}) async {
  final expenses = categories.where((c) => c.nature == CategoryNature.expense);
  final picked = await showChoiceSheet<String?>(
    context,
    title: 'Categoria',
    current: current,
    options: <Choice<String?>>[
      for (final c in [
        ...expenses.where((c) => c.tracked),
        ...expenses.where((c) => !c.tracked),
      ])
        (
          value: c.id,
          label: c.name,
          leading: CategoryBadge(
            icon: c.icon,
            hue: c.colorHue,
            size: _badgeSize,
          ),
        ),
    ],
  );
  return picked?.value;
}

Future<String?> pickSuggestionAccount(
  BuildContext context, {
  required Iterable<AccountRow> accounts,
}) async {
  final picked = await showChoiceSheet<String?>(
    context,
    title: 'De qual conta saiu?',
    current: null,
    options: <Choice<String?>>[
      for (final a in accounts) (value: a.id, label: a.name, leading: null),
    ],
  );
  return picked?.value;
}

Future<bool> confirmSuggestion(BuildContext context, ReviewItem item) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          item.isAlreadyLaunched
              ? 'Parece já lançado'
              : 'Pode já estar no extrato',
        ),
        content: Text(
          item.isAlreadyLaunched
              ? 'Já existe um lançamento com o mesmo valor nesta conta, perto '
                    'desta data. Se for outra compra, pode lançar.'
              : 'Esta data já foi coberta pelo último recebimento da conta. '
                    'Confira se a compra não veio nele antes de lançar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lançar mesmo assim'),
          ),
        ],
      ),
    ) ??
    false;
