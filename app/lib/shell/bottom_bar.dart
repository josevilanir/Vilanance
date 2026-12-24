import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'bottom_bar_items.dart';

/// Barra flutuante: Início · Extrato · Ajustes, com o "+ Lançar" acima, à
/// direita (spec §7). O "+" não é aba: é a ação do dia a dia.
class VBottomBar extends StatelessWidget {
  const VBottomBar({
    required this.currentTab,
    required this.onTab,
    required this.onLaunch,
    super.key,
    this.showLaunch = true,
  });

  static const _sideMargin = 20.0;
  static const _bottomMargin = 24.0;
  static const _launchMargin = 24.0;
  static const _launchGap = 12.0;
  static const _fadeStart = 0.45;

  /// Índice da aba (0 Início, 1 Extrato, 2 Ajustes).
  final int currentTab;
  final ValueChanged<int> onTab;
  final VoidCallback onLaunch;

  final bool showLaunch;

  @override
  Widget build(BuildContext context) {
    final page = context.colors.page;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [page, page.withValues(alpha: 0)],
                  stops: const [_fadeStart, 1],
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          bottom: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showLaunch)
                Padding(
                  padding: const EdgeInsets.only(
                    right: _launchMargin,
                    bottom: _launchGap,
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: BarLaunchButton(onTap: onLaunch),
                  ),
                ),
              Listener(
                behavior: HitTestBehavior.opaque,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(
                    _sideMargin,
                    0,
                    _sideMargin,
                    _bottomMargin,
                  ),
                  child: BarTabs(currentTab: currentTab, onTab: onTab),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
