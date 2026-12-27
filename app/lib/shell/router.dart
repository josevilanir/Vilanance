import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../accounts/presentation/account_detail_screen.dart';
import '../accounts/presentation/accounts_screen.dart';
import '../analysis/application/analysis_providers.dart';
import '../analysis/presentation/analysis_screen.dart';
import '../budgets/presentation/budgets_screen.dart';
import '../categories/presentation/categories_screen.dart';
import '../home/presentation/home_screen.dart';
import '../home_widget/presentation/widget_launch_listener.dart';
import '../import_batches/presentation/history_screen.dart';
import '../import_batches/presentation/receipt_screen.dart';
import '../investments/presentation/investments_screen.dart';
import '../merchant_rules/presentation/rules_screen.dart';
import '../notification_suggestions/presentation/review_queue_screen.dart';
import '../notification_suggestions/presentation/suggestions_setup_screen.dart';
import '../onboarding/presentation/onboarding_screen.dart';
import '../people/presentation/people_screen.dart';
import '../people/presentation/person_screen.dart';
import '../settings/application/settings_providers.dart';
import '../settings/presentation/settings_screen.dart';
import '../transactions/presentation/detail/detail_screen.dart';
import '../transactions/presentation/list/transactions_screen.dart';
import 'app_shell.dart';
import 'routes.dart';

export 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final rootKey = GlobalKey<NavigatorState>();
  // T01: o redirecionamento reavalia quando o onboarding fica feito (ou é
  // desfeito por "Apagar todos os dados").
  final onboardingDone = ValueNotifier<bool?>(null);
  ref
    ..listen(
      settingsProvider.select((s) => s.value?.onboardingDone),
      (_, done) => onboardingDone.value = done,
      fireImmediately: true,
    )
    ..onDispose(onboardingDone.dispose);
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: Routes.home,
    refreshListenable: onboardingDone,
    redirect: (context, state) => onboardingRedirect(
      done: onboardingDone.value,
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(
        path: Routes.welcome,
        builder: (context, state) =>
            const WidgetLaunchDiscarder(child: OnboardingScreen()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.transactions,
                builder: (context, state) => TransactionsScreen(
                  categoryId: state.uri.queryParameters['categoria'],
                  month: YearMonth.tryParse(state.uri.queryParameters['mes']),
                ),
                routes: [
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) =>
                        DetailScreen(id: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.analysis,
        parentNavigatorKey: rootKey,
        builder: (context, state) {
          final query = state.uri.queryParameters;
          final category = query['categoria'];
          return AnalysisScreen(
            side: query['lado'] == LedgerSide.income.name
                ? LedgerSide.income
                : LedgerSide.expense,
            initial: category == null
                ? null
                : AnalysisSelection.category(
                    category.isEmpty ? null : category,
                  ),
          );
        },
      ),
      GoRoute(
        path: Routes.receipt,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const ReceiptScreen(),
      ),
      GoRoute(
        path: Routes.receiptHistory,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: Routes.accounts,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const AccountsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                AccountDetailScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: Routes.categories,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const CategoriesScreen(),
      ),
      GoRoute(
        path: Routes.rules,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const RulesScreen(),
      ),
      GoRoute(
        path: Routes.people,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const PeopleScreen(),
        routes: [
          GoRoute(
            path: ':id',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                PersonScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: Routes.investments,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const InvestmentsScreen(),
      ),
      GoRoute(
        path: Routes.reviewQueue,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const ReviewQueueScreen(),
      ),
      GoRoute(
        path: Routes.bankSuggestions,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const SuggestionsSetupScreen(),
      ),
      GoRoute(
        path: Routes.budgets,
        parentNavigatorKey: rootKey,
        builder: (context, state) => const BudgetsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
