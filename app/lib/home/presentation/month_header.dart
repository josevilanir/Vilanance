import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/database_provider.dart';
import '../../l10n/dates.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/tokens.dart';
import '../application/home_providers.dart';
import 'coverage_pill.dart';

class HomeAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const HomeAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final selector = ref.read(selectedMonthProvider.notifier);
    final discreet = ref.watch(discreetModeProvider);
    final c = context.colors;
    final currentYear = ref.read(clockProvider)().year;
    final title = Theme.of(context).textTheme.titleLarge!;
    return AppBar(
      centerTitle: false,
      titleSpacing: 8,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Mês anterior',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: selector.previous,
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                monthHeading(month, currentYear: currentYear),
                style: title.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Próximo mês',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: selector.canGoNext ? selector.next : null,
          ),
        ],
      ),
      actions: [
        const CoveragePill(),
        IconButton(
          tooltip: discreet ? 'Mostrar valores' : 'Ocultar valores',
          icon: Icon(
            discreet
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: discreet ? c.primary : null,
          ),
          onPressed: ref.read(toggleDiscreetModeProvider),
        ),
      ],
    );
  }
}
