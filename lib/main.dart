import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/finance_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/budgets/notifications/budget_notifications.dart';
import 'features/budgets/widgets/budget_home_widget.dart';
import 'features/onboarding/providers/onboarding_provider.dart';

void main() {
  runApp(const ProviderScope(child: FinanceApp()));
}

class FinanceApp extends ConsumerStatefulWidget {
  const FinanceApp({super.key});

  @override
  ConsumerState<FinanceApp> createState() => _FinanceAppState();
}

class _FinanceAppState extends ConsumerState<FinanceApp> {
  AppLifecycleListener? _widgetLifecycle;
  Map<Object?, Object?>? _openedBudget;

  @override
  void initState() {
    super.initState();

    if (BudgetHomeWidget.isAndroid) {
      _widgetLifecycle = AppLifecycleListener(
        onResume: () {
          unawaited(ref.read(budgetHomeWidgetProvider).refresh());
          unawaited(ref.read(budgetNotificationsProvider).check());
        },
      );
      BudgetHomeWidget.channel.setMethodCallHandler((call) async {
        if (call.method == 'budgetOpened') await _takeOpenedBudget();
      });
      unawaited(_takeOpenedBudget());
    }
    Future.microtask(_initializeApp);
  }

  @override
  void dispose() {
    _widgetLifecycle?.dispose();
    if (_widgetLifecycle != null) {
      BudgetHomeWidget.channel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  Future<void> _takeOpenedBudget() async {
    try {
      final target = await BudgetHomeWidget.channel
          .invokeMapMethod<Object?, Object?>('takeOpenedBudget');
      if (!mounted || target == null) return;
      _openedBudget = target;
      _openBudget();
    } on MissingPluginException {
      // Only Android opens budget widgets and notifications.
    } on PlatformException {
      debugPrint('Impossible d’ouvrir le budget.');
    }
  }

  void _openBudget() {
    final target = _openedBudget;
    if (target == null || !ref.read(authProvider).isAuthenticated) return;
    _openedBudget = null;
    final location = Uri(
      path: '/budgets',
      queryParameters: {
        if (target['budgetId'] case final int id) 'budget': '$id',
        if (target['month'] case final int month) 'month': '$month',
        if (target['year'] case final int year) 'year': '$year',
      },
    );
    ref.read(appRouterProvider).go(location.toString());
  }

  Future<void> _initializeApp() async {
    final onboardingNotifier = ref.read(onboardingProvider.notifier);

    await onboardingNotifier.initialize();

    final onboardingState = ref.read(onboardingProvider);

    if (onboardingState.isCompleted) {
      await ref.read(authProvider.notifier).restoreSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    if (BudgetHomeWidget.isAndroid) {
      ref.listen(
        authProvider.select((state) => (state.status, state.user?.id)),
        (_, session) {
          final (status, id) = session;
          if (status == AuthStatus.checking) return;
          if (status == AuthStatus.unauthenticated && _openedBudget != null) {
            _openedBudget = {};
          }
          final notifications = ref.read(budgetNotificationsProvider);
          unawaited(
            ref
                .read(budgetHomeWidgetProvider)
                .sessionChanged(status == AuthStatus.authenticated ? id : null)
                .then((_) => mounted ? notifications.check() : null),
          );
          _openBudget();
        },
      );
    }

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
