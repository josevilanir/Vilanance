import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../import_batches/application/import_batch_providers.dart';
import '../../import_batches/presentation/staging_strip.dart';
import '../../notification_suggestions/application/review_queue.dart';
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
    final queue = ref.watch(reviewQueueProvider);
    if (!queue.hasValue && !queue.hasError) return const SizedBox.shrink();
    final toReview = queue.value?.length ?? 0;
    if (toReview > 0) {
      return HomeCard(padding: EdgeInsets.zero, child: _ToReview(toReview));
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

class _ToReview extends StatelessWidget {
  const _ToReview(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push(Routes.reviewQueue),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count para revisar',
                    style: text.bodyMedium!.copyWith(
                      color: c.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    count == 1
                        ? 'Sugestão dos avisos do banco'
                        : 'Sugestões dos avisos do banco',
                    style: text.bodySmall!.copyWith(color: c.textVariant),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textVariant),
          ],
        ),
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
