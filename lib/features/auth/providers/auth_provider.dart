import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../data/auth_repository.dart';
import '../models/user.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStorage = ref.read(tokenStorageProvider);

  return ApiClient(
    tokenStorage: tokenStorage,
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    apiClient: ref.read(apiClientProvider),
    tokenStorage: ref.read(tokenStorageProvider),
  );
});

enum AuthStatus {
  checking,
  authenticated,
  unauthenticated,
}

class AuthState {
  final AuthStatus status;
  final bool isLoading;
  final User? user;
  final String? error;

  const AuthState({
    this.status = AuthStatus.checking,
    this.isLoading = false,
    this.user,
    this.error,
  });

  bool get isAuthenticated =>
      status == AuthStatus.authenticated;

  bool get isUnauthenticated =>
      status == AuthStatus.unauthenticated;

  bool get isChecking =>
      status == AuthStatus.checking;

  AuthState copyWith({
    AuthStatus? status,
    bool? isLoading,
    User? user,
    String? error,
  }) {
    return AuthState(
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      error: error,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  late final AuthRepository _repository;
  late final TokenStorage _tokenStorage;

  @override
  AuthState build() {
    _repository = ref.read(authRepositoryProvider);
    _tokenStorage = ref.read(tokenStorageProvider);

    return const AuthState();
  }

  /// Vérifie s'il existe une session sauvegardée.
  Future<void> restoreSession() async {
    state = state.copyWith(
      status: AuthStatus.checking,
      error: null,
    );

    try {
      final refreshToken = await _tokenStorage.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          isLoading: false,
        );
        return;
      }

      // Pour le moment, la présence du refresh token
      // signifie qu'une session existe.
      //
      // Si le token est expiré/invalide, ApiClient le détectera
      // lors du prochain appel API et supprimera les tokens.
      state = state.copyWith(
        status: AuthStatus.authenticated,
        isLoading: false,
      );
    } catch (e) {
      await _tokenStorage.clearTokens();

      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isLoading: false,
        error: _getErrorMessage(e),
      );
    }
  }

  Future<void> register({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
  }) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
    );

    try {
      await _repository.register(
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
      );

      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isLoading: false,
        error: _getErrorMessage(e),
      );

      rethrow;
    }
  }

  Future<void> verifyEmail({
    required String email,
    required String code,
  }) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
    );

    try {
      await _repository.verifyEmail(
        email: email,
        code: code,
      );

      state = state.copyWith(
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _getErrorMessage(e),
      );

      rethrow;
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
    );

    try {
      final response = await _repository.login(
        email: email,
        password: password,
      );

      state = state.copyWith(
        status: AuthStatus.authenticated,
        isLoading: false,
        user: response.user,
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isLoading: false,
        error: _getErrorMessage(e),
      );

      rethrow;
    }
  }

  Future<void> logout() async {
    await _repository.logout();

    state = const AuthState(
      status: AuthStatus.unauthenticated,
    );
  }

  String _getErrorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map<String, dynamic> &&
          data['message'] != null) {
        final message = data['message'];

        if (message is List) {
          return message.join('\n');
        }

        return message.toString();
      }

      return 'Une erreur est survenue.';
    }

    return 'Une erreur est survenue.';
  }
}

final authProvider =
    NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);