import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'routing/app_router.dart';
import 'providers/providers.dart';

class BudgeterApp extends ConsumerStatefulWidget {
  const BudgeterApp({super.key});

  @override
  ConsumerState<BudgeterApp> createState() => _BudgeterAppState();
}

class _BudgeterAppState extends ConsumerState<BudgeterApp> {
  GoRouter? _router;

  @override
  Widget build(BuildContext context) {
    final onboarding = ref.watch(onboardingCompleteProvider);

    return onboarding.when(
      data: (complete) {
        _router ??= createRouter(onboardingComplete: complete);
        return MaterialApp.router(
          title: 'Budgeter 101',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4)),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF6750A4),
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          themeMode: ThemeMode.system,
          routerConfig: _router!,
        );
      },
      loading: () => const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      error: (e, _) => MaterialApp(
        home: Scaffold(body: Center(child: Text('Error: $e'))),
      ),
    );
  }
}
