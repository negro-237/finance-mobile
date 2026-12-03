import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/finance_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/onboarding/providers/onboarding_provider.dart';

void main() {
  runApp(
    const ProviderScope(
      child: FinanceApp(),
    ),
  );
}

class FinanceApp extends ConsumerStatefulWidget {
  const FinanceApp({super.key});

  @override
  ConsumerState<FinanceApp> createState() => _FinanceAppState();
}

class _FinanceAppState extends ConsumerState<FinanceApp> {
  @override
  void initState() {
    super.initState();

    Future.microtask(_initializeApp);
  }

  Future<void> _initializeApp() async {
    final onboardingNotifier =
        ref.read(onboardingProvider.notifier);

    await onboardingNotifier.initialize();

    final onboardingState = ref.read(onboardingProvider);

    if (onboardingState.isCompleted) {
      await ref.read(authProvider.notifier).restoreSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Finance App',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('fr')],
      theme: FinanceTheme.light,
    );
  }
}
