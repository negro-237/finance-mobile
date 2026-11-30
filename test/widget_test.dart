import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/storage/token_storage.dart';
import 'package:flutter_application_1/features/auth/providers/auth_provider.dart';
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
