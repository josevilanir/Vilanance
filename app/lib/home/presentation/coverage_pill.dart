import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../months/application/month_status_service.dart';
import '../../shell/routes.dart';
import '../../theme/tokens.dart';
import '../application/home_providers.dart';

class CoveragePill extends ConsumerWidget {
  const CoveragePill({super.key});

  static const _targetSize = 44.0;
  static const _height = 32.0;
  static const _radius = BorderRadius.all(Radius.circular(_height / 2));
  static const _maxScreenShare = 0.28;
  static const _fullLabelWidth = 360.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final completeness = ref.watch(monthCompletenessProvider(month)).value;
    final total = completeness?.accountCount ?? 0;
    if (completeness == null || total == 0) return const SizedBox.shrink();
    final covered = total - completeness.missing.length;
    final noun = total == 1 ? 'extrato' : 'extratos';
    final screenWidth = MediaQuery.sizeOf(context).width;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final isNarrow = screenWidth < _fullLabelWidth * scale;
    final received = total == 1 ? 'recebido' : 'recebidos';

    return Semantics(
      container: true,
      button: true,
      label: 'Cobertura: $covered de $total $noun $received',
      child: InkWell(
        borderRadius: _radius,
        onTap: () => context.push(Routes.receipt),
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: _targetSize,
              minHeight: _targetSize,
              maxWidth: screenWidth * _maxScreenShare,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: _pill(
                context,
                isNarrow ? '$covered/$total' : '$covered/$total $noun',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(BuildContext context, String label) {
    final c = context.colors;
    return SizedBox(
      height: _height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.primary.withValues(alpha: 0.11),
          borderRadius: _radius,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            widthFactor: 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall!.copyWith(
                  color: c.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
