import 'package:dio/dio.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../models/auth_response.dart';
import '../models/user.dart';

class EmailVerificationRequired implements Exception {
  const EmailVerificationRequired();
}

class AuthRepository {
  final ApiClient apiClient;
  final TokenStorage tokenStorage;

  AuthRepository({required this.apiClient, required this.tokenStorage});

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final Response<dynamic> response;
    try {
      response = await apiClient.dio.post(
        ApiConfig.login,
        data: {'email': email, 'password': password},
        options: Options(extra: {ApiClient.skipAuthRefresh: true}),
      );
    } on DioException catch (error) {
      final data = error.response?.data;
      if (error.response?.statusCode == 401 &&
          data is Map<String, dynamic> &&
          (data['code'] == 'EMAIL_NOT_VERIFIED' ||
              data['message'] ==
                  'Please verify your email address before logging in.')) {
        throw const EmailVerificationRequired();
      }
      rethrow;
    }

    final authResponse = AuthResponse.fromJson(response.data);

    await tokenStorage.saveTokens(
      accessToken: authResponse.accessToken,
      refreshToken: authResponse.refreshToken,
    );

    return authResponse;
  }

  Future<User> getMe() async {
    final response = await apiClient.dio.get(ApiConfig.me);

    return User.fromJson(response.data as Map<String, dynamic>);
  }

  Future<bool> register({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
  }) async {
    final response = await apiClient.dio.post(
      ApiConfig.register,
      data: {
        'email': email,
        'password': password,
        'firstName': firstName,
        'lastName': lastName,
      },
      options: Options(receiveTimeout: const Duration(seconds: 25)),
    );
    final data = response.data;
    return data is! Map<String, dynamic> ||
        data['verificationEmailSent'] != false;
  }

  Future<void> verifyEmail({
    required String email,
    required String code,
  }) async {
    await apiClient.dio.post(
      ApiConfig.verifyEmail,
      data: {'email': email, 'code': code},
      options: Options(extra: {ApiClient.skipAuthRefresh: true}),
    );
  }

  Future<void> resendVerification(String email) async {
    await apiClient.dio.post(
      ApiConfig.resendVerification,
      data: {'email': email},
      options: Options(receiveTimeout: const Duration(seconds: 25)),
    );
  }

  Future<void> logout() async {
    try {
      if (await tokenStorage.getRefreshToken() != null) {
        await apiClient.dio.post(ApiConfig.logout);
      }
    } on DioException {
      // Local logout still works while the device is offline.
    } finally {
      await tokenStorage.clearTokens();
    }
  }

  Future<void> deleteAccount(String password) async {
    await apiClient.dio.post(
      ApiConfig.deleteAccount,
      data: {'password': password},
    );
  }

  Future<void> requestPasswordReset(String email) async {
    await apiClient.dio.post(
      ApiConfig.forgotPassword,
      data: {'email': email},
      options: Options(extra: {ApiClient.skipAuthRefresh: true}),
    );
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
  }) async {
    await apiClient.dio.post(
      ApiConfig.resetPassword,
      data: {'email': email, 'code': code, 'password': password},
      options: Options(extra: {ApiClient.skipAuthRefresh: true}),
    );
  }
}
