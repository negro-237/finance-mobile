import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/presentation/accounts_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/verify_email_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/budgets/presentation/budget_form_screen.dart';
import '../../features/budgets/presentation/budgets_screen.dart';
import '../../features/categories/models/category.dart';
import '../../features/categories/presentation/categories_screen.dart';
import '../../features/categories/presentation/category_form_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/settings_screen.dart';
import '../../features/transactions/presentation/add_transaction_screen.dart';
import '../../features/transactions/presentation/transactions_screen.dart';
import '../navigation/main_navigation_screen.dart';
import '../../features/accounts/presentation/account_form_screen.dart';
import '../../features/accounts/models/account.dart';
import '../../features/transfers/presentation/add_transfer_screen.dart';
import '../../features/transfers/presentation/transfers_screen.dart';
import '../../features/profile/presentation/profile_info_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/login',

    redirect: (context, state) {
      final authState = ref.read(authProvider);

      final status = authState.status;

      final location =
          state.matchedLocation;

      final isAuthPage =
          location == '/login' ||
          location == '/register' ||
          location == '/verify-email';

      if (status == AuthStatus.checking) {
        if (isAuthPage) {
          return null;
        }

        return '/loading';
      }

      if (status == AuthStatus.authenticated) {
        if (isAuthPage ||
            location == '/loading') {
          return '/dashboard';
        }

        return null;
      }

      if (status == AuthStatus.unauthenticated) {
        if (!isAuthPage) {
          return '/login';
        }

        return null;
      }

      return null;
    },

    routes: [
      // ========================================================
      // LOADING
      // ========================================================

      GoRoute(
        path: '/loading',
        builder: (
          context,
          state,
        ) {
          return const Scaffold(
            body: Center(
              child:
                  CircularProgressIndicator(),
            ),
          );
        },
      ),

      // ========================================================
      // AUTH
      // ========================================================

      GoRoute(
        path: '/login',
        builder: (
          context,
          state,
        ) {
          return const LoginScreen();
        },
      ),

      GoRoute(
        path: '/register',
        builder: (
          context,
          state,
        ) {
          return const RegisterScreen();
        },
      ),

      GoRoute(
        path: '/verify-email',
        builder: (
          context,
          state,
        ) {
          final email =
              state.uri.queryParameters[
                    'email'
                  ] ??
                  '';

          return VerifyEmailScreen(
            email: email,
          );
        },
      ),

      // ========================================================
      // MAIN APPLICATION
      // ========================================================

      StatefulShellRoute.indexedStack(
        builder: (
          context,
          state,
          navigationShell,
        ) {
          return MainNavigationScreen(
            navigationShell:
                navigationShell,
          );
        },

        branches: [
          // ====================================================
          // DASHBOARD
          // ====================================================

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (
                  context,
                  state,
                ) {
                  return const DashboardScreen();
                },
              ),
            ],
          ),

          // ====================================================
          // TRANSACTIONS
          // ====================================================

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transactions',
                builder: (context, state) {
                  return const TransactionsScreen();
                },
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (context, state) {
                      return const AddTransactionScreen();
                    },
                  ),
                  GoRoute(
                    path: 'transfer',
                    builder: (context, state) {
                      return const AddTransferScreen();
                    },
                  ),
                  GoRoute(
                    path: 'transfers',
                    builder: (context, state) =>
                        const TransfersScreen(),
                  ),
                ],
              ),
            ],
          ),

          // ====================================================
          // BUDGETS
          // ====================================================

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/budgets',
                builder: (
                  context,
                  state,
                ) {
                  return const BudgetsScreen();
                },
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (context, state) {
                      return const BudgetFormScreen();
                    },
                  ),
                ]        
              ),
            ],
          ),

          // ====================================================
          // COMPTES
          // ====================================================

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/accounts',
                builder: (context, state) {
                  return const AccountsScreen();
                },
                routes: [
                  GoRoute(
                    path: 'add',
                    builder: (context, state) {
                      return const AccountFormScreen();
                    },
                  ),

                  GoRoute(
                    path: ':id/edit',
                    builder: (context, state) {
                      final id = int.tryParse(
                        state.pathParameters['id'] ?? '',
                      );

                      final account =
                          state.extra is AccountModel
                              ? state.extra as AccountModel
                              : null;

                      if (id == null && account == null) {
                        return const Scaffold(
                          body: Center(
                            child: Text(
                              'Compte invalide.',
                            ),
                          ),
                        );
                      }

                      return AccountFormScreen(
                        account: account,
                        accountId: id,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // ====================================================
          // PROFIL
          // ====================================================

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (
                  context,
                  state,
                ) {
                  return const ProfileScreen();
                },
                routes: [

                  GoRoute(
                    path: 'info',
                    builder: (context, state) {
                      return const ProfileInfoScreen();
                    },
                  ),

                  GoRoute(
                    path: 'settings',
                    builder: (context, state) {
                      return const SettingsScreen();
                    },
                  ),
                  // ====================================================
                  // CATÉGORIES
                  // ====================================================

                  GoRoute(
                    path: 'categories',
                    builder: (
                      context,
                      state,
                    ) {
                      return const CategoriesScreen();
                    },
                    routes: [
                      // Ajouter une catégorie
                      GoRoute(
                        path: 'add',
                        builder: (
                          context,
                          state,
                        ) {
                          return const CategoryFormScreen();
                        },
                      ),

                      // Modifier une catégorie
                      GoRoute(
                        path: ':id/edit',
                        builder: (
                          context,
                          state,
                        ) {
                          final id = int.tryParse(
                            state.pathParameters['id'] ?? '',
                          );

                          final category =
                              state.extra is CategoryModel
                                  ? state.extra as CategoryModel
                                  : null;

                          if (id == null && category == null) {
                            return const Scaffold(
                              body: Center(
                                child: Text(
                                  'Catégorie invalide.',
                                ),
                              ),
                            );
                          }

                          return CategoryFormScreen(
                            category: category,
                            categoryId: id,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.listen<AuthState>(
    authProvider,
    (
      previous,
      next,
    ) {
      router.refresh();
    },
  );

  ref.onDispose(
    router.dispose,
  );

  return router;
});