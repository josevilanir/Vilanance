import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'app_shell.dart';
import 'placeholder_screen.dart';

/// Caminhos das telas (spec §8).
abstract final class Routes {
  static const home = '/inicio';
  static const transactions = '/transacoes';
  static const receive = '/receber';
  static const settings = '/ajustes';
  static const budgets = '/tetos';

  /// T04, empilhada por cima da barra.
  static String transaction(String id) => '$transactions/$id';
}

final routerProvider = Provider<GoRouter>((ref) {
  final rootKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: Routes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const PlaceholderScreen(
                  title: 'Início',
                  icon: Icons.home_outlined,
                  message: 'O resumo do mês aparece aqui.',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.transactions,
                builder: (context, state) => const PlaceholderScreen(
                  title: 'Transações',
                  icon: Icons.receipt_long_outlined,
                  message: 'A lista de lançamentos aparece aqui.',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.receive,
                builder: (context, state) => const PlaceholderScreen(
                  title: 'Receber',
                  icon: Icons.download_outlined,
                  message:
                      'Aqui você vai receber a fatura ou o extrato do banco '
                      'e conciliar com o que lançou.',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                builder: (context, state) => const PlaceholderScreen(
                  title: 'Ajustes',
                  icon: Icons.settings_outlined,
                  message: 'Contas, categorias, regras e segurança.',
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.budgets,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const PlaceholderScreen(
          title: 'Tetos',
          icon: Icons.tune_rounded,
          message: 'Escolha o que acompanhar e defina tetos por categoria.',
          showBack: true,
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
