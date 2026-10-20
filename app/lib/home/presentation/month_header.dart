import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/dates.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/tokens.dart';
import '../application/home_providers.dart';

/// T02 item 1: "Outubro 2026", setas de mês e o modo discreto (R13.5).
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
    return AppBar(
      title: Text(monthTitle(month)),
      actions: [
        IconButton(
          tooltip: 'Mês anterior',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: selector.previous,
        ),
        IconButton(
          tooltip: 'Próximo mês',
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: selector.canGoNext ? selector.next : null,
        ),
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
