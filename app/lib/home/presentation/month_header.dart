import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../months/application/selected_month_provider.dart';
import '../../months/presentation/month_selector.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/tokens.dart';
import 'missing_coverage_button.dart';

class HomeAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const HomeAppBar({this.shownMonth, super.key});

  final YearMonth? shownMonth;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedMonthProvider);
    final discreet = ref.watch(discreetModeProvider);
    final c = context.colors;
    return AppBar(
      centerTitle: false,
      titleSpacing: 8,
      title: MonthSelector(
        style: Theme.of(
          context,
        ).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w600),
      ),
      actions: [
        MissingCoverageButton(month: shownMonth ?? selected),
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
