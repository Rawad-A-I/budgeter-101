import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/accounts/account_form_screen.dart';
import '../features/accounts/accounts_screen.dart';
import '../features/budget/budget_screen.dart';
import '../features/budget/planned_transaction_form_screen.dart';
import '../features/categories/categories_screen.dart';
import '../features/categories/category_form_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/settings/currency_settings_screen.dart';
import '../features/settings/exchange_rates_screen.dart';
import '../features/settings/export_screen.dart';
import '../features/settings/pin_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/transactions/activity_screen.dart';
import '../features/transactions/transaction_form_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();

GoRouter createRouter({required bool onboardingComplete}) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: onboardingComplete ? '/' : '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) =>
            _MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/',
              builder: (_, __) => const DashboardScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/activity',
              builder: (_, __) => const ActivityScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/budget',
              builder: (_, __) => const BudgetScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/more',
              builder: (_, __) => const SettingsScreen(),
            ),
          ]),
        ],
      ),
      GoRoute(
        path: '/transaction/new',
        builder: (_, state) => TransactionFormScreen(
          initialType: state.uri.queryParameters['type'],
          initialAccountId:
              int.tryParse(state.uri.queryParameters['accountId'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/transaction/:id',
        builder: (_, state) => TransactionFormScreen(
          transactionId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/accounts',
        builder: (_, __) => const AccountsScreen(),
      ),
      GoRoute(
        path: '/accounts/new',
        builder: (_, __) => const AccountFormScreen(),
      ),
      GoRoute(
        path: '/accounts/:id',
        builder: (_, state) => AccountFormScreen(
          accountId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/categories',
        builder: (_, __) => const CategoriesScreen(),
      ),
      GoRoute(
        path: '/categories/new',
        builder: (_, state) => CategoryFormScreen(
          parentId: int.tryParse(state.uri.queryParameters['parentId'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/categories/:id',
        builder: (_, state) => CategoryFormScreen(
          categoryId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/budget/planned/new',
        builder: (_, __) => const PlannedTransactionFormScreen(),
      ),
      GoRoute(
        path: '/budget/planned/:id',
        builder: (_, state) => PlannedTransactionFormScreen(
          plannedId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/reports',
        builder: (_, __) => const ReportsScreen(),
      ),
      GoRoute(
        path: '/export',
        builder: (_, __) => const ExportScreen(),
      ),
      GoRoute(
        path: '/settings/currency',
        builder: (_, __) => const CurrencySettingsScreen(),
      ),
      GoRoute(
        path: '/settings/exchange-rates',
        builder: (_, __) => const ExchangeRatesScreen(),
      ),
      GoRoute(
        path: '/pin',
        builder: (_, state) => PinScreen(
          setup: state.uri.queryParameters['setup'] == 'true',
        ),
      ),
    ],
  );
}

class _MainShell extends StatelessWidget {
  const _MainShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: navigationShell.goBranch,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Activity'),
          NavigationDestination(icon: Icon(Icons.pie_chart_outline), selectedIcon: Icon(Icons.pie_chart), label: 'Budget'),
          NavigationDestination(icon: Icon(Icons.more_horiz), selectedIcon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
    );
  }
}
