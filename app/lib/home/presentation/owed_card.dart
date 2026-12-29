import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../people/application/people_providers.dart';
import '../../people/presentation/balance_text.dart';
import '../../settings/application/settings_providers.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../../transactions/presentation/lancar/receivable_shortcut.dart';
import 'home_card.dart';

typedef _Debt = ({String id, String name, int cents});

class OwedCard extends ConsumerWidget {
  const OwedCard({super.key});

  static const _shownPeople = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balances = ref.watch(personBalancesProvider);
    final discreet = ref.watch(discreetModeProvider);
    if (balances.hasError) return const _ReadFailure();
    final byId = balances.value;
    if (byId == null) return const SizedBox.shrink();
    if (!byId.values.any((b) => b.dueCents > 0)) return _empty(context);
    final people = ref.watch(allPeopleProvider);
    if (people.hasError) return const _ReadFailure();
    final list = people.value;
    if (list == null) return const SizedBox.shrink();
    final debts = <_Debt>[
      for (final p in list)
        if (byId[p.id] case final balance? when balance.dueCents > 0)
          (id: p.id, name: p.name, cents: balance.dueCents),
    ]..sort(_largestFirst);
    if (debts.isEmpty) return _empty(context);
    return _card(context, debts, discreet: discreet);
  }

  static int _largestFirst(_Debt a, _Debt b) {
    final byCents = b.cents.compareTo(a.cents);
    return byCents != 0 ? byCents : a.name.compareTo(b.name);
  }

  Widget _empty(BuildContext context) => HomeCard(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HomeCardTitle('A receber'),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Ninguém te deve agora',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium!.copyWith(color: context.colors.textVariant),
          ),
        ),
        _AddButton(onPressed: () => addReceivable(context)),
      ],
    ),
  );

  Widget _card(
    BuildContext context,
    List<_Debt> debts, {
    required bool discreet,
  }) {
    final total = debts.fold(0, (sum, debt) => sum + debt.cents);
    return HomeCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeCardTitle(
            debts.length > 1
                ? 'A receber · ${moneyText(total, discreet: discreet)}'
                : 'A receber',
            action: TextButton(
              onPressed: () => context.push(Routes.people),
              child: const Text(
                'Ver todas',
                semanticsLabel: 'Ver todas as pessoas',
              ),
            ),
          ),
          for (final debt in debts.take(_shownPeople))
            _OwedRow(
              key: ValueKey(('owed', debt.id)),
              debt: debt,
              discreet: discreet,
            ),
          _AddButton(onPressed: () => addReceivable(context)),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: TextButton.icon(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: onPressed,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Adicionar', semanticsLabel: addReceivableLabel),
      ),
    ),
  );
}

class _ReadFailure extends StatelessWidget {
  const _ReadFailure();

  @override
  Widget build(BuildContext context) => HomeCard(
    child: Text(
      'Não consegui ler o que há a receber.',
      style: Theme.of(
        context,
      ).textTheme.bodyMedium!.copyWith(color: context.colors.textVariant),
    ),
  );
}

class _OwedRow extends StatelessWidget {
  const _OwedRow({required this.debt, required this.discreet, super.key});

  static const _minHeight = 48.0;

  final _Debt debt;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodyMedium;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push(Routes.person(debt.id)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    children: [
                      Text(debt.name, style: text),
                      Text(
                        moneyText(debt.cents, discreet: discreet),
                        style: text,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
