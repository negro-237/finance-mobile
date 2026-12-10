import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (BudgetNotifications.isAndroid) await Firebase.initializeApp();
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
  final _pushSubscriptions = <StreamSubscription<dynamic>>[];

  @override
  void initState() {
    super.initState();

    if (BudgetHomeWidget.isAndroid) {
      _widgetLifecycle = AppLifecycleListener(
        onResume: () {
          unawaited(ref.read(budgetHomeWidgetProvider).refresh());
          unawaited(ref.read(budgetNotificationsProvider).sync());
        },
      );
      BudgetHomeWidget.channel.setMethodCallHandler((call) async {
        if (call.method == 'budgetOpened') await _takeOpenedBudget();
      });
      unawaited(_takeOpenedBudget());
      final push = ref.read(budgetNotificationsProvider);
      final messaging = push.messaging;
      if (messaging != null) {
        _pushSubscriptions.addAll([
          FirebaseMessaging.onMessage.listen(push.showForeground),
          FirebaseMessaging.onMessageOpenedApp.listen(_openPush),
          messaging.onRegistered.listen(push.registrationChanged),
        ]);
        unawaited(
          messaging
              .getInitialMessage()
              .then((message) {
                if (mounted && message != null) _openPush(message);
              })
              .catchError((Object _) {
                debugPrint('Impossible de lire la notification d’ouverture.');
              }),
        );
      }
    }
    Future.microtask(_initializeApp);
  }

  @override
  void dispose() {
    _widgetLifecycle?.dispose();
    for (final subscription in _pushSubscriptions) {
      unawaited(subscription.cancel());
    }
    if (_widgetLifecycle != null) {
      BudgetHomeWidget.channel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  void _openPush(RemoteMessage message) {
    if (!mounted) return;
    final target = ref.read(budgetNotificationsProvider).target(message);
    if (target == null) return;
    _openedBudget = target;
    _openBudget();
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
    if (target['owner'] case final int owner
        when owner != ref.read(authProvider).user?.id) {
      return;
    }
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
          if (status == AuthStatus.unauthenticated &&
              _openedBudget != null &&
              !_openedBudget!.containsKey('owner')) {
            _openedBudget = {};
          }
          final notifications = ref.read(budgetNotificationsProvider);
          unawaited(
            ref
                .read(budgetHomeWidgetProvider)
                .sessionChanged(status == AuthStatus.authenticated ? id : null)
                .then((_) async {
                  if (!mounted) return;
                  if (status == AuthStatus.authenticated) {
                    await notifications.sync();
                  } else {
                    await notifications.sessionEnded();
                  }
                }),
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
