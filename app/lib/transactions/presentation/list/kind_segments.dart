import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../categories/application/categories_provider.dart';
import '../../../database/app_database.dart';
import '../../../theme/tokens.dart';
import '../../application/transaction_filter.dart';
import '../../application/transactions_list_providers.dart';
import 'result_strip.dart';

const _labels = {
  KindSegment.all: 'Tudo',
  KindSegment.expense: 'Gastos',
  KindSegment.income: 'Entradas',
  KindSegment.review: 'Conferir',
};

const _gap = 2.0;
const _cellSlack = 8.0;

class KindSegments extends ConsumerStatefulWidget {
  const KindSegments({super.key});

  @override
  ConsumerState<KindSegments> createState() => _KindSegmentsState();
}

class _KindSegmentsState extends ConsumerState<KindSegments> {
  bool _isOpen = false;

  void _pick(KindSegment segment, List<CategoryRow> categories) {
    ref
        .read(transactionFilterProvider.notifier)
        .setSegment(segment, categories: categories);
    setState(() => _isOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(
      transactionFilterProvider.select((f) => f.segment),
    );
    final categories =
        ref.watch(allCategoriesProvider).value ?? const <CategoryRow>[];
    final reviewCount = watchCurrentList(ref)?.reviewCount ?? 0;
    if (!_isOpen) {
      return _KindPill(
        label: _labels[current]!,
        reviewCount: reviewCount,
        onTap: () => setState(() => _isOpen = true),
      );
    }
    return Container(
      padding: const EdgeInsets.all(_gap),
      decoration: BoxDecoration(
        color: context.colors.track,
        borderRadius: BorderRadius.circular(VRadius.pill),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final gaps = _gap * (_labels.length - 1);
          final cell = (box.maxWidth - gaps) / _labels.length - _cellSlack;
          return Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: _gap,
            runSpacing: _gap,
            children: [
              for (final MapEntry(key: segment, value: label)
                  in _labels.entries)
                _Segment(
                  label: label,
                  count: segment == KindSegment.review ? reviewCount : 0,
                  isSelected: segment == current,
                  minWidth: cell,
                  onTap: () => _pick(segment, categories),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _KindPill extends StatelessWidget {
  const _KindPill({
    required this.label,
    required this.reviewCount,
    required this.onTap,
  });

  static const _height = 36.0;
  static const _iconSize = 20.0;

  final String label;
  final int reviewCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(VRadius.search);
    return MergeSemantics(
      child: Semantics(
        button: true,
        expanded: false,
        label: [
          'Tipo: $label',
          if (reviewCount > 0) '$reviewCount para conferir',
        ].join(', '),
        child: InkWell(
          key: const Key('kind-pill'),
          onTap: onTap,
          borderRadius: radius,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Container(
                  constraints: const BoxConstraints(minHeight: _height),
                  padding: const EdgeInsets.only(left: 12, right: 8),
                  decoration: BoxDecoration(
                    color: c.surface1,
                    border: Border.all(color: c.divider),
                    borderRadius: radius,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (reviewCount > 0) _Counter(reviewCount),
                      Icon(
                        Icons.expand_more_rounded,
                        size: _iconSize,
                        color: c.textVariant,
                      ),
                    ],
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

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.minWidth,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final double minWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(VRadius.pill - _gap);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        expanded: isSelected ? true : null,
        child: Material(
          color: isSelected ? c.surface1 : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: minWidth, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      style: text.bodySmall!.copyWith(
                        color: isSelected ? c.text : c.textVariant,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                    if (count > 0) ...[
                      const SizedBox(width: 4),
                      _Counter(count),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minWidth: 18),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: c.warning,
        borderRadius: BorderRadius.circular(VRadius.pill),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelMedium!.copyWith(
          color: c.page,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
