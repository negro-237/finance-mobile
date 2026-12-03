import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/formatting/money_format.dart';
import 'package:flutter_application_1/core/storage/token_storage.dart';
import 'package:flutter_application_1/features/accounts/presentation/account_form_screen.dart';
import 'package:flutter_application_1/features/auth/providers/auth_provider.dart';
import 'package:flutter_application_1/features/budgets/presentation/budgets_screen.dart';
import 'package:flutter_application_1/features/dashboard/presentation/dashboard_screen.dart';
import 'package:flutter_application_1/features/transactions/presentation/add_transaction_screen.dart';
import 'package:flutter_application_1/features/transactions/presentation/transactions_screen.dart';
import 'package:flutter_application_1/features/transfers/presentation/add_transfer_screen.dart';
import 'package:flutter_application_1/features/transfers/presentation/transfers_screen.dart';
import 'package:flutter_application_1/main.dart';

const testEmail = 'finance+test@example.com';
const testUser = {'id': 1, 'email': testEmail, 'emailVerified': true};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  for (final emailSent in [true, false]) {
    testWidgets('Registration and login with email sent = $emailSent', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final storage = TokenStorage();
      final calls = <String>[];
      final client = ApiClient(tokenStorage: storage);
      client.dio.httpClientAdapter = _MockAdapter((options) {
        final path = options.uri.path;
        calls.add(path);
        switch (path) {
          case '/api/v1/auth/register':
            expect(options.data['email'], testEmail);
            return _json(201, {'verificationEmailSent': emailSent});
          case '/api/v1/auth/resend-verification':
            expect(options.data['email'], testEmail);
            return _json(201);
          case '/api/v1/auth/verify-email':
            expect(options.data, {'email': testEmail, 'code': '123456'});
            return _json(200);
          case '/api/v1/auth/login':
            return _json(200, {
              'user': testUser,
              'accessToken': 'access-token',
              'refreshToken': 'refresh-token',
            });
          case '/api/v1/dashboard':
            expect(options.headers['Authorization'], 'Bearer access-token');
            return _json(200);
          case '/api/v1/transactions':
          case '/api/v1/budgets/summary':
          case '/api/v1/accounts':
            expect(options.headers['Authorization'], 'Bearer access-token');
            return _json(200, []);
          default:
            throw StateError('Unexpected route: $path');
        }
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStorageProvider.overrideWithValue(storage),
            apiClientProvider.overrideWithValue(client),
          ],
          child: const FinanceApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bienvenue'), findsOneWidget);
      await tester.tap(find.text('Passer'));
      await tester.pumpAndSettle();
      expect(find.text('Se connecter'), findsOneWidget);

      await tester.tap(find.text('Créer un compte'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      for (final (index, value) in [
        'Camille',
        'Test',
        testEmail,
        'Test1234!',
      ].indexed) {
        await tester.enterText(fields.at(index), value);
      }
      await tester.tap(find.text('Créer mon compte'));
      await tester.pumpAndSettle();
      expect(find.text('Vérification email'), findsOneWidget);
      expect(find.text('Compte créé'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      if (!emailSent) {
        expect(find.textContaining('L’envoi du code'), findsOneWidget);
        await tester.tap(find.text('Renvoyer le code'));
        await tester.pumpAndSettle();
      }

      await tester.enterText(find.byType(TextField), '123456');
      await tester.tap(find.text('Vérifier mon email'));
      await tester.pumpAndSettle();
      expect(find.text('Se connecter'), findsOneWidget);

      await tester.enterText(fields.at(0), testEmail);
      await tester.enterText(fields.at(1), 'Test1234!');
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();
      expect(find.text('Solde total'), findsOneWidget);
      expect(calls, [
        '/api/v1/auth/register',
        if (!emailSent) '/api/v1/auth/resend-verification',
        '/api/v1/auth/verify-email',
        '/api/v1/auth/login',
        '/api/v1/dashboard',
      ]);
      expect(await storage.getRefreshToken(), 'refresh-token');

      await tester.binding.setSurfaceSize(const Size(360, 800));
      await tester.pumpAndSettle();
      expect(find.text('Solde total'), findsOneWidget);

      final navigation = find.byType(NavigationBar);
      for (final tab in ['Transactions', 'Budgets', 'Comptes', 'Profil']) {
        await tester.tap(
          find.descendant(of: navigation, matching: find.text(tab)),
        );
        await tester.pumpAndSettle();
      }
      expect(find.text(testEmail), findsOneWidget);
      expect(
        calls,
        containsAll([
          '/api/v1/transactions',
          '/api/v1/budgets/summary',
          '/api/v1/accounts',
        ]),
      );
    });
  }

  testWidgets('Password visibility can be toggled on login and registration', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    await tester.pumpWidget(const ProviderScope(child: FinanceApp()));
    await tester.pumpAndSettle();

    for (final screen in ['login', 'register']) {
      if (screen == 'register') {
        await tester.tap(find.text('Créer un compte'));
        await tester.pumpAndSettle();
      }
      final password = find.widgetWithText(TextFormField, 'Mot de passe');
      final editable = find.descendant(
        of: password,
        matching: find.byType(EditableText),
      );
      await tester.enterText(password, 'MonMotDePasse');
      expect(tester.widget<EditableText>(editable).obscureText, isTrue);
      await tester.tap(find.byTooltip('Afficher le mot de passe'));
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(editable).obscureText, isFalse);
      await tester.tap(find.byTooltip('Masquer le mot de passe'));
      await tester.pumpAndSettle();
      final masked = tester.widget<EditableText>(editable);
      expect(masked.obscureText, isTrue);
      expect(masked.controller.text, 'MonMotDePasse');
    }
  });

  testWidgets('Forgotten password requests a code and returns to login', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final storage = TokenStorage();
    final client = ApiClient(tokenStorage: storage);
    var resets = 0;
    var requests = 0;
    client.dio.httpClientAdapter = _MockAdapter((request) {
      switch (request.uri.path) {
        case '/api/v1/auth/forgot-password':
          requests++;
          expect(request.data, {'email': testEmail});
          return _json(202);
        case '/api/v1/auth/reset-password':
          resets++;
          expect(request.data, {
            'email': testEmail,
            'code': resets == 1 ? '111111' : '123456',
            'password': 'Nouveau123!',
          });
          return _json(resets == 1 ? 401 : 204);
        default:
          throw StateError('Unexpected route: ${request.uri.path}');
      }
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(client)],
        child: const FinanceApp(),
      ),
    );
    await tester.pumpAndSettle();
    final email = find.widgetWithText(TextFormField, 'Adresse email');
    await tester.enterText(email, testEmail);
    await tester.tap(find.text('Mot de passe oublié ?'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(email).controller!.text, testEmail);
    await tester.tap(find.text('Envoyer le code'));
    await tester.pumpAndSettle();
    expect(requests, 1);

    final code = find.widgetWithText(TextFormField, 'Code de réinitialisation');
    final password = find.widgetWithText(TextFormField, 'Nouveau mot de passe');
    final confirmation = find.widgetWithText(
      TextFormField,
      'Confirmer le nouveau mot de passe',
    );
    final reset = find.text('Réinitialiser le mot de passe');
    await tester.enterText(code, '111111');
    await tester.enterText(password, 'Nouveau123!');
    await tester.enterText(confirmation, 'Différent123!');
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(
      find.text('Les mots de passe ne correspondent pas.'),
      findsOneWidget,
    );
    expect(resets, 0);
    await tester.enterText(confirmation, 'Nouveau123!');
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(find.textContaining('Code incorrect ou expiré'), findsOneWidget);
    await tester.enterText(code, '123456');
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(resets, 2);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(tester.widget<TextFormField>(email).controller!.text, testEmail);
    expect(find.textContaining('Mot de passe modifié'), findsOneWidget);
  });

  testWidgets('A pending account can request a new verification code', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final storage = TokenStorage();
    final client = ApiClient(tokenStorage: storage);
    final calls = <String>[];
    client.dio.httpClientAdapter = _MockAdapter((options) {
      final path = options.uri.path;
      calls.add(path);
      expect(options.data['email'], testEmail);
      switch (path) {
        case '/api/v1/auth/login':
          return _json(401, {
            'message': 'Please verify your email address before logging in.',
          });
        case '/api/v1/auth/resend-verification':
          return _json(201);
        default:
          throw StateError('Unexpected route: $path');
      }
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          apiClientProvider.overrideWithValue(client),
        ],
        child: const FinanceApp(),
      ),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), testEmail);
    await tester.enterText(fields.at(1), 'Test1234!');
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmez votre adresse e-mail'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(find.text('Renvoyer le code'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('un nouveau code vous a été envoyé'),
      findsOneWidget,
    );
    expect(calls, ['/api/v1/auth/login', '/api/v1/auth/resend-verification']);
  });

  for (final expectedCurrency in ['XAF', 'EUR', 'GBP', 'CHF']) {
    testWidgets('Account form sends $expectedCurrency', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final editing = expectedCurrency == 'CHF';
      final storage = TokenStorage();
      final client = ApiClient(tokenStorage: storage);
      final account = {
        'id': 7,
        'name': 'Compte test',
        'type': 'BANK',
        'currency': expectedCurrency,
      };
      final submitted = <String>[];
      client.dio.httpClientAdapter = _MockAdapter((request) {
        final path = request.uri.path;
        if (request.method == 'GET' && path == '/api/v1/accounts/7') {
          return _json(200, account);
        }
        expect(request.method, editing ? 'PATCH' : 'POST');
        expect(path, editing ? '/api/v1/accounts/7' : '/api/v1/accounts');
        submitted.add(request.data['currency'] as String);
        return _json(editing ? 200 : 201, account);
      });

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(body: Text('Comptes')),
          ),
          GoRoute(
            path: '/account',
            builder: (context, state) =>
                AccountFormScreen(accountId: editing ? 7 : null),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(client)],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      router.push('/account');
      await tester.pumpAndSettle();

      final name = find.widgetWithText(TextFormField, 'Nom du compte');
      if (!editing) {
        expect(find.text('XAF — Franc CFA (BEAC)'), findsOneWidget);
        await tester.enterText(name, 'Compte test');
      }
      if (expectedCurrency == 'EUR' || expectedCurrency == 'GBP') {
        await tester.tap(find.text('XAF — Franc CFA (BEAC)'));
        await tester.pumpAndSettle();
        for (final label in [
          'XOF — Franc CFA (BCEAO)',
          'EUR — Euro',
          'CAD — Dollar canadien',
          'USD — Dollar américain',
        ]) {
          expect(find.text(label), findsOneWidget);
        }
        await tester.tap(
          find.text(expectedCurrency == 'EUR' ? 'EUR — Euro' : 'Autre devise'),
        );
        await tester.pumpAndSettle();
      }
      if (expectedCurrency == 'GBP') {
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Code de la devise'),
          'gbp',
        );
      } else if (editing) {
        expect(find.text('CHF'), findsOneWidget);
      }
      await tester.tap(
        find.text(
          editing ? 'Enregistrer les modifications' : 'Créer le compte',
        ),
      );
      await tester.pumpAndSettle();
      expect(submitted, [expectedCurrency]);
      expect(find.byType(AccountFormScreen), findsNothing);
    });
  }

  for (final supportsCurrencyFilter in [false, true]) {
    testWidgets(
      'Dashboard keeps currencies separate, filter = $supportsCurrencyFilter',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 840));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final client = ApiClient(tokenStorage: TokenStorage());
        final requests = <String>[];
        const accounts = [
          {'id': 1, 'name': 'Compte CFA', 'currency': 'XAF', 'balance': 45000},
          {'id': 2, 'name': 'Compte euro', 'currency': 'EUR', 'balance': 120.5},
        ];
        client.dio.httpClientAdapter = _MockAdapter((request) {
          expect(request.uri.path, '/api/v1/dashboard');
          final currency = request.queryParameters['currency'] as String;
          requests.add(currency);
          return _json(200, {
            if (supportsCurrencyFilter) 'currency': currency,
            if (supportsCurrencyFilter) 'currencies': ['EUR', 'XAF'],
            'summary': {
              'totalBalance': supportsCurrencyFilter
                  ? (currency == 'XAF' ? 45000 : 120.5)
                  : 45120.5,
              'monthlyIncome': supportsCurrencyFilter && currency == 'EUR'
                  ? 25
                  : 50000,
            },
            'accounts': accounts,
            'recentTransactions': [
              {
                'id': 3,
                'amount': 74.3,
                'type': 'INCOME',
                'date': '2026-12-02T10:00:00Z',
                'account': accounts[1],
              },
            ],
            'recentTransfers': [
              {
                'id': 4,
                'amount': 1150,
                'date': '2026-12-02T10:00:00Z',
                'sourceAccountId': 1,
                'destinationAccountId': 5,
                'sourceAccount': accounts[0],
                'destinationAccount': {'name': 'Autre compte CFA'},
              },
            ],
          });
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [apiClientProvider.overrideWithValue(client)],
            child: const MaterialApp(home: DashboardScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(requests, ['XAF']);
        expect(formatMoney(45000, 'XAF'), endsWith('FCFA'));
        expect(formatMoney(120.5, 'EUR'), endsWith('EUR'));
        expect(formatMoney(75, 'CAD'), endsWith('CAD'));
        expect(formatMoney(75, 'USD'), endsWith('USD'));
        expect(formatMoney(75, 'XOF'), endsWith('XOF'));
        expect(find.text(formatMoney(45000, 'XAF')), findsWidgets);
        expect(find.text(formatMoney(120.5, 'EUR')), findsWidgets);
        expect(find.text(formatMoney(45120.5, 'XAF')), findsNothing);
        expect(find.text('+${formatMoney(74.3, 'EUR')}'), findsOneWidget);
        expect(find.text(formatMoney(1150, 'XAF')), findsOneWidget);

        if (supportsCurrencyFilter) {
          expect(find.text(formatMoney(50000, 'XAF')), findsOneWidget);
          await tester.tap(find.text('XAF — FCFA'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('EUR').last);
          await tester.pumpAndSettle();
          expect(requests, ['XAF', 'EUR']);
          expect(find.text(formatMoney(25, 'EUR')), findsOneWidget);
          expect(find.text(formatMoney(50000, 'XAF')), findsNothing);
        } else {
          expect(find.text('Revenus'), findsNothing);
        }
      },
    );
  }

  testWidgets('Transaction uses the selected account currency', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final client = ApiClient(tokenStorage: TokenStorage());
    Map<String, dynamic>? submitted;
    client.dio.httpClientAdapter = _MockAdapter((options) {
      switch (options.uri.path) {
        case '/api/v1/accounts':
          return _json(200, [
            {
              'id': 1,
              'name': 'Compte CFA',
              'currency': 'XAF',
              'balance': 45000,
            },
            {'id': 2, 'name': 'Compte euro', 'currency': 'EUR', 'balance': 120},
          ]);
        case '/api/v1/categories':
          return _json(200, [
            {'id': 3, 'name': 'Courses', 'type': 'EXPENSE'},
          ]);
        case '/api/v1/transactions' when options.method == 'POST':
          submitted = Map<String, dynamic>.from(options.data as Map);
          return _json(201, {'id': 9, ...submitted!});
        default:
          throw StateError('Unexpected route: ${options.uri.path}');
      }
    });
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold()),
        GoRoute(
          path: '/transaction',
          builder: (_, _) => const AddTransactionScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(client)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    router.push('/transaction');
    await tester.pumpAndSettle();

    final amount = find.widgetWithText(TextFormField, 'Montant (FCFA)');
    await tester.enterText(amount, '1200,50');
    await tester.pumpAndSettle();
    final cfaAmount = formatMoney(1200.50, 'XAF');
    expect(find.text(cfaAmount), findsOneWidget);

    await tester.tap(find.text('Compte CFA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compte euro').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Montant (EUR)'), findsOneWidget);
    expect(find.text(formatMoney(1200.50, 'EUR')), findsOneWidget);
    expect(find.text(cfaAmount), findsNothing);

    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(submitted, containsPair('accountId', 2));
    expect(submitted, containsPair('amount', 1200.50));
    expect(submitted, isNot(contains('currency')));
  });

  testWidgets('Transaction menu keeps the type and the French calendar date', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final storage = TokenStorage();
    await storage.saveTokens(accessToken: 'access', refreshToken: 'refresh');
    final client = ApiClient(tokenStorage: storage);
    Map<String, dynamic>? submitted;
    client.dio.httpClientAdapter = _MockAdapter((request) {
      switch (request.uri.path) {
        case '/api/v1/auth/me':
          return _json(200, testUser);
        case '/api/v1/dashboard':
          return _json(200);
        case '/api/v1/transactions' when request.method == 'POST':
          submitted = Map<String, dynamic>.from(request.data as Map);
          return _json(201, {'id': 9, ...submitted!});
        case '/api/v1/transactions':
          return _json(200, []);
        case '/api/v1/accounts':
          return _json(200, [
            {'id': 1, 'name': 'Compte courant', 'currency': 'XAF'},
          ]);
        case '/api/v1/categories':
          return _json(200, [
            {'id': 2, 'name': 'Courses', 'type': 'EXPENSE'},
            {'id': 3, 'name': 'Salaire', 'type': 'INCOME'},
          ]);
        default:
          throw StateError('Unexpected route: ${request.uri.path}');
      }
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          apiClientProvider.overrideWithValue(client),
        ],
        child: const FinanceApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Transactions'),
      ),
    );
    await tester.pumpAndSettle();

    final typeSelector = find.byType(SegmentedButton<String>);
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter une dépense'));
    await tester.pumpAndSettle();
    expect(tester.widget<SegmentedButton<String>>(typeSelector).selected, {
      'EXPENSE',
    });
    expect(find.text('Courses'), findsOneWidget);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter un revenu'));
    await tester.pumpAndSettle();
    expect(tester.widget<SegmentedButton<String>>(typeSelector).selected, {
      'INCOME',
    });
    expect(find.text('Salaire'), findsOneWidget);

    final dateField = find.widgetWithText(InputDecorator, 'Date');
    await tester.ensureVisible(dateField);
    await tester.tap(dateField);
    await tester.pumpAndSettle();
    final dialog = find.byType(DatePickerDialog);
    expect(dialog, findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
    final picker = find.byType(CalendarDatePicker);
    final initialDate = tester.widget<CalendarDatePicker>(picker).initialDate!;
    final selectedDay = initialDate.day == 1 ? 2 : 1;
    await tester.tap(
      find.descendant(of: picker, matching: find.text('$selectedDay')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: dialog, matching: find.text('OK')));
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
    final expected = DateTime(initialDate.year, initialDate.month, selectedDay);
    final formattedDate =
        '${expected.day.toString().padLeft(2, '0')}/'
        '${expected.month.toString().padLeft(2, '0')}/${expected.year}';
    expect(
      find.descendant(of: dateField, matching: find.text(formattedDate)),
      findsOneWidget,
    );

    final amount = find.widgetWithText(TextFormField, 'Montant (FCFA)');
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '500');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(submitted, containsPair('type', 'INCOME'));
    expect(submitted, containsPair('categoryId', 3));
    expect(
      DateUtils.dateOnly(DateTime.parse(submitted!['date'] as String)),
      expected,
    );
  });

  testWidgets('Transaction history totals each currency separately', (
    tester,
  ) async {
    await _pumpMoneyScreen(tester, const TransactionsScreen(), (request) {
      expect(request.uri.path, '/api/v1/transactions');
      return _json(200, [
        for (final (id, amount, currency) in [
          (1, 100, 'XAF'),
          (2, 40, 'XAF'),
          (3, 12, 'EUR'),
        ])
          {
            'id': id,
            'accountId': id,
            'categoryId': 1,
            'account': {'name': 'Compte $id', 'currency': currency},
            'amount': amount,
            'type': 'EXPENSE',
            'date': '2026-11-25T12:00:00Z',
          },
      ]);
    });

    expect(find.text(formatMoney(140, 'XAF')), findsOneWidget);
    expect(find.text(formatMoney(12, 'EUR')), findsOneWidget);
    expect(find.text('-${formatMoney(100, 'XAF')}'), findsOneWidget);
    expect(find.text('-${formatMoney(12, 'EUR')}'), findsOneWidget);
  });

  testWidgets('Transfer history excludes mixed legacy transfers from totals', (
    tester,
  ) async {
    await _pumpMoneyScreen(tester, const TransfersScreen(), (request) {
      expect(request.uri.path, '/api/v1/transfers');
      return _json(200, [
        for (final (id, amount, source, destination) in [
          (1, 120, 'XAF', 'XAF'),
          (2, 20, 'EUR', 'EUR'),
          (3, 7, 'XAF', 'EUR'),
        ])
          {
            'id': id,
            'sourceAccountId': 1,
            'destinationAccountId': 2,
            'sourceAccount': {'name': 'Courant', 'currency': source},
            'destinationAccount': {'name': 'Épargne', 'currency': destination},
            'amount': amount,
            'date': '2026-11-25T12:00:00Z',
          },
      ]);
    });

    expect(
      find.text('${formatMoney(120, 'XAF')}\n${formatMoney(20, 'EUR')}'),
      findsOneWidget,
    );
    expect(
      find.text('${formatMoney(7, 'XAF')} → ${formatMoney(7, 'EUR')}'),
      findsOneWidget,
    );
  });

  testWidgets('Transfer form offers destinations in the source currency', (
    tester,
  ) async {
    await _pumpMoneyScreen(tester, const AddTransferScreen(), (request) {
      expect(request.uri.path, '/api/v1/accounts');
      return _json(200, [
        {'id': 1, 'name': 'Compte CFA', 'currency': 'XAF', 'balance': 1000},
        {'id': 2, 'name': 'Compte euro', 'currency': 'EUR', 'balance': 100},
        {'id': 3, 'name': 'Épargne CFA', 'currency': 'XAF', 'balance': 50},
      ]);
    });

    final amountField = find.widgetWithText(TextFormField, 'Montant (FCFA)');
    await tester.enterText(amountField, '25');
    await tester.pumpAndSettle();
    expect(find.text(formatMoney(25, 'XAF')), findsOneWidget);

    await tester.tap(find.text('Épargne CFA').first);
    await tester.pumpAndSettle();
    expect(find.text('Compte euro'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Compte CFA').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compte euro').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Montant (EUR)'), findsOneWidget);
    expect(find.text(formatMoney(25, 'EUR')), findsOneWidget);
  });

  for (final multipleCurrencies in [false, true]) {
    testWidgets(
      'Budget figures with multiple currencies = $multipleCurrencies',
      (tester) async {
        await _pumpMoneyScreen(tester, const BudgetsScreen(), (request) {
          switch (request.uri.path) {
            case '/api/v1/accounts':
              return _json(200, [
                {'id': 1, 'name': 'Courant', 'currency': 'XAF'},
                if (multipleCurrencies)
                  {
                    'id': 2,
                    'name': 'Épargne',
                    'currency': 'EUR',
                    'isActive': false,
                  },
              ]);
            case '/api/v1/budgets/summary':
              return _json(200, [
                {
                  'id': 1,
                  'categoryName': 'Courses',
                  'budget': 2000,
                  'spent': 1200,
                  'remaining': 800,
                  'percentage': 60,
                },
              ]);
            default:
              throw StateError('Unexpected route: ${request.uri.path}');
          }
        });

        expect(find.text('Courses'), findsOneWidget);
        expect(
          find.text('${formatMoney(1200, 'XAF')} dépensé'),
          multipleCurrencies ? findsNothing : findsOneWidget,
        );
        expect(
          find.byType(LinearProgressIndicator),
          multipleCurrencies ? findsNothing : findsWidgets,
        );
      },
    );
  }

  test('An unsuccessful retry completes after token refresh', () async {
    final storage = TokenStorage();
    await storage.saveTokens(accessToken: 'expired', refreshToken: 'refresh');
    final client = ApiClient(tokenStorage: storage);
    final calls = <String>[];
    client.dio.httpClientAdapter = _MockAdapter((options) {
      final route = options.uri.path;
      calls.add(route);
      if (route == '/api/v1/auth/refresh') {
        expect(options.data, {'refreshToken': 'refresh'});
        return _json(200, {
          'accessToken': 'renewed',
          'refreshToken': 'rotated',
        });
      }
      if (options.headers['Authorization'] == 'Bearer expired') {
        return _json(401);
      }
      expect(options.headers['Authorization'], 'Bearer renewed');
      return _json(route.endsWith('/transactions') ? 400 : 200);
    });

    await expectLater(
      client.dio.get('/transactions').timeout(const Duration(seconds: 3)),
      throwsA(
        isA<DioException>().having(
          (error) => error.response?.statusCode,
          'HTTP status',
          400,
        ),
      ),
    );
    expect(calls, [
      '/api/v1/transactions',
      '/api/v1/auth/refresh',
      '/api/v1/transactions',
    ]);
    expect(await storage.getRefreshToken(), 'rotated');
    expect((await client.dio.get('/accounts')).statusCode, 200);
  });
}

Future<void> _pumpMoneyScreen(
  WidgetTester tester,
  Widget screen,
  ResponseBody Function(RequestOptions) respond,
) async {
  await tester.binding.setSurfaceSize(const Size(360, 1100));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final client = ApiClient(tokenStorage: TokenStorage());
  client.dio.httpClientAdapter = _MockAdapter(respond);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [apiClientProvider.overrideWithValue(client)],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

ResponseBody _json(int status, [Object body = const <String, Object>{}]) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

class _MockAdapter implements HttpClientAdapter {
  const _MockAdapter(this.respond);

  final ResponseBody Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => respond(options);

  @override
  void close({bool force = false}) {}
}
