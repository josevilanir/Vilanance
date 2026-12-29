import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../../database/app_database.dart';
import '../../../l10n/dates.dart';
import '../../../theme/choice_sheet.dart';
import '../../../theme/tokens.dart';

enum _DateOption { today, yesterday, other }

class ContextPills extends StatelessWidget {
  const ContextPills({
    required this.accounts,
    required this.accountId,
    required this.onAccount,
    required this.date,
    required this.today,
    required this.onDate,
    required this.onDetails,
    super.key,
    this.owner,
    this.detailsFilled = false,
  });

  static const _wrapSpacing = 8.0;
  static const _wrapRunSpacing = 4.0;
  static const _choiceIconSize = 20.0;
  static const _minYear = 2000;

  final List<AccountRow> accounts;
  final String accountId;
  final ValueChanged<String> onAccount;
  final DateTime date;
  final DateTime today;
  final ValueChanged<DateTime> onDate;
  final Widget? owner;
  final bool detailsFilled;
  final VoidCallback onDetails;

  static IconData _accountIcon(AccountKind kind) => switch (kind) {
    AccountKind.creditCard => Icons.credit_card_rounded,
    AccountKind.checking => Icons.account_balance_rounded,
    AccountKind.wallet => Icons.payments_outlined,
  };

  Future<void> _pickAccount(BuildContext context) async {
    if (accounts.isEmpty) return;
    final picked = await showChoiceSheet<String>(
      context,
      title: 'Conta',
      current: accountId,
      options: <Choice<String>>[
        for (final account in accounts)
          (
            value: account.id,
            label: account.name,
            leading: Icon(_accountIcon(account.kind), size: _choiceIconSize),
          ),
      ],
    );
    if (!context.mounted) return;
    if (picked != null) {
      onAccount(picked.value);
    }
  }

  Future<void> _pickDate(
    BuildContext context, {
    required DateTime todayDate,
    required DateTime yesterday,
    required _DateOption currentOption,
  }) async {
    final picked = await showChoiceSheet<_DateOption>(
      context,
      title: 'Data',
      current: currentOption,
      options: const <Choice<_DateOption>>[
        (value: _DateOption.today, label: 'Hoje', leading: null),
        (value: _DateOption.yesterday, label: 'Ontem', leading: null),
        (
          value: _DateOption.other,
          label: 'Outro dia',
          leading: Icon(Icons.calendar_month_outlined, size: _choiceIconSize),
        ),
      ],
    );
    if (!context.mounted || picked == null) return;
    switch (picked.value) {
      case _DateOption.today:
        onDate(todayDate);
      case _DateOption.yesterday:
        onDate(yesterday);
      case _DateOption.other:
        final first = DateTime(_minYear);
        final last = DateTime(todayDate.year, todayDate.month, todayDate.day);
        final localDate = DateTime(date.year, date.month, date.day);
        final initial = localDate.isAfter(last)
            ? last
            : localDate.isBefore(first)
            ? first
            : localDate;
        final chosen = await showDatePicker(
          context: context,
          initialDate: initial,
          firstDate: first,
          lastDate: last,
        );
        if (!context.mounted || chosen == null) return;
        onDate(chosen.dateOnly);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = accounts.where((a) => a.id == accountId).firstOrNull;
    final todayDate = today.dateOnly;
    final yesterday = todayDate.subtract(const Duration(days: 1));
    final isToday = date.isSameDay(todayDate);
    final isYesterday = date.isSameDay(yesterday);
    final dateLabel = isToday
        ? 'Hoje'
        : isYesterday
        ? 'Ontem'
        : fullDate(date);
    final currentDateOption = isToday
        ? _DateOption.today
        : isYesterday
        ? _DateOption.yesterday
        : _DateOption.other;

    return Wrap(
      spacing: _wrapSpacing,
      runSpacing: _wrapRunSpacing,
      children: [
        ContextPill(
          key: const Key('context-pill-account'),
          label: account?.name ?? 'Conta',
          semanticsLabel: 'Conta: ${account?.name ?? 'não selecionada'}',
          icon: _accountIcon(account?.kind ?? AccountKind.wallet),
          onTap: () async {
            await _pickAccount(context);
          },
        ),
        ContextPill(
          key: const Key('context-pill-date'),
          label: dateLabel,
          semanticsLabel: 'Data: $dateLabel',
          icon: Icons.calendar_today_rounded,
          onTap: () async {
            await _pickDate(
              context,
              todayDate: todayDate,
              yesterday: yesterday,
              currentOption: currentDateOption,
            );
          },
        ),
        ?owner,
        ContextPill(
          key: const Key('context-pill-details'),
          label: '+ detalhes',
          semanticsLabel: detailsFilled
              ? 'Detalhes preenchidos'
              : 'Adicionar detalhes',
          highlighted: detailsFilled,
          selected: detailsFilled,
          onTap: onDetails,
        ),
      ],
    );
  }
}

class ContextPill extends StatelessWidget {
  const ContextPill({
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
    super.key,
    this.icon,
    this.highlighted = false,
    this.selected,
  });

  static const _targetSize = 44.0;
  static const _pillHeight = 36.0;
  static const _radius = BorderRadius.all(Radius.circular(_pillHeight / 2));
  static const _iconSize = 16.0;
  static const _dotSize = 6.0;
  static const _horizontalPadding = 12.0;
  static const _verticalPadding = 6.0;
  static const _gap = 6.0;

  final String label;
  final String semanticsLabel;
  final VoidCallback onTap;
  final IconData? icon;
  final bool highlighted;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final background = highlighted
        ? c.primary.withValues(alpha: 0.11)
        : c.surface1;
    final borderColor = highlighted ? c.primary : c.divider;
    final foreground = highlighted ? c.primary : c.text;
    final iconColor = highlighted ? c.primary : c.textVariant;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticsLabel,
      child: InkWell(
        borderRadius: _radius,
        onTap: onTap,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: _targetSize,
              minHeight: _targetSize,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _pillHeight),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: background,
                    border: Border.all(color: borderColor),
                    borderRadius: _radius,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: _horizontalPadding,
                      vertical: _verticalPadding,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon case final iconData?) ...[
                          Icon(iconData, size: _iconSize, color: iconColor),
                          const SizedBox(width: _gap),
                        ],
                        if (highlighted && icon == null) ...[
                          SizedBox.square(
                            dimension: _dotSize,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: c.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: _gap),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium!.copyWith(
                              color: foreground,
                              fontWeight: highlighted
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
