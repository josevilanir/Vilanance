import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../import_batches/application/import_batch_providers.dart';
import '../../import_batches/presentation/staging_strip.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../application/coverage_text.dart';
import '../application/home_providers.dart';
import 'home_card.dart';

class PendingActionCard extends ConsumerWidget {
  const PendingActionCard({required this.data, super.key});

  final HomeData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staging = ref.watch(stagingBatchProvider);
    if (!staging.hasValue && !staging.hasError) return const SizedBox.shrink();
    final batch = staging.value;
    if (batch != null) {
      return HomeCard(
        padding: EdgeInsets.zero,
        child: ResumeReceipt(
          batch,
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
        ),
      );
    }
    final missing = data.completeness.missing;
    if (missing.isEmpty) return const SizedBox.shrink();
    return HomeCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      child: _MissingCoverage(
        missingCoverageText(
          missing.first,
          data.accounts[missing.first.accountId],
        ),
        others: missing.length - 1,
      ),
    );
  }
}

class _MissingCoverage extends StatelessWidget {
  const _MissingCoverage(this.message, {required this.others});

  static const _targetSize = 44.0;

  final String message;
  final int others;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Text(
          message,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium!.copyWith(color: context.colors.warning),
        ),
      ),
      Wrap(
        alignment: WrapAlignment.end,
        spacing: 8,
        children: [
          if (others > 0)
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.square(_targetSize),
              ),
              onPressed: () => context.push(Routes.receipt),
              child: Text('e mais $others'),
            ),
          TextButton(
            onPressed: () => context.push(Routes.receipt),
            child: const Text('Receber'),
          ),
        ],
      ),
    ],
  );
}
