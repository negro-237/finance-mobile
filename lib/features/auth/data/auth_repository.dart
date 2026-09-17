import 'package:flutter/material.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../models/auth_response.dart';
import '../models/user.dart';

class AuthRepository {
  final ApiClient apiClient;
  final TokenStorage tokenStorage;

  AuthRepository({
    required this.apiClient,
    required this.tokenStorage,
  });

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await apiClient.dio.post(
      ApiConfig.login,
      data: {
        'email': email,
        'password': password,
      },
    );

    final authResponse =
        AuthResponse.fromJson(response.data);

    await tokenStorage.saveTokens(
      accessToken: authResponse.accessToken,
      refreshToken: authResponse.refreshToken,
    );

    return authResponse;
  }

  Future<User> getMe() async {
    final response = await apiClient.dio.get(
      ApiConfig.me
    );

    return User.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

   Future<void> register({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
  }) async {
    await apiClient.dio.post(
      ApiConfig.register,
      data: {
        'email': email,
        'password': password,
        'firstName': firstName,
        'lastName': lastName,
      },
    );
  }

  Future<void> verifyEmail({
    required String email,
    required String code,
  }) async {
    await apiClient.dio.post(
      ApiConfig.verifyEmail,
      data: {
        'email': email,
        'code': code,
      },
    );
  }

  Future<void> logout() async {
    await tokenStorage.clearTokens();
  }
}