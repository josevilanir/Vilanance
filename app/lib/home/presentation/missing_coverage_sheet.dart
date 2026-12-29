import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../database/app_database.dart';
import '../../months/application/month_status_service.dart';
import '../../shell/routes.dart';
import '../application/coverage_text.dart';

Future<void> showMissingCoverageSheet(BuildContext context, YearMonth month) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _MissingCoverageSheet(month),
    );

class _MissingCoverageSheet extends ConsumerWidget {
  const _MissingCoverageSheet(this.month);

  final YearMonth month;

  void _receive(BuildContext context) {
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(Routes.receipt);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missing =
        ref.watch(monthCompletenessProvider(month)).value?.missing ?? const [];
    final accounts = {
      for (final a
          in ref.watch(allAccountsProvider).value ?? const <AccountRow>[])
        a.id: a,
    };
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final m in missing)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                missingCoverageText(m, accounts[m.accountId]),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: () => _receive(context),
            child: const Text('Receber'),
          ),
        ],
      ),
    );
  }
}
