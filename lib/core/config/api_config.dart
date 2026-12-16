import 'package:flutter/foundation.dart' show kReleaseMode;

class ApiConfig {
  static const String baseUrl = kReleaseMode
      ? 'https://finance.negro-services.com/api/v1/'
      : 'http://localhost:3000/api/v1/';

  static const String login = 'auth/login';
  static const String register = 'auth/register';
  static const String forgotPassword = 'auth/forgot-password';
  static const String resetPassword = 'auth/reset-password';
  static const String verifyEmail = 'auth/verify-email';
  static const String resendVerification = 'auth/resend-verification';
  static const String refresh = 'auth/refresh';
  static const String logout = 'auth/logout';
  static const String deleteAccount = 'auth/delete-account';
  static const String me = '/auth/me';

  static Uri get privacyPolicy => Uri.parse(baseUrl).resolve('privacy');

  static const String dashboard = '/dashboard';
  static const String transactions = '/transactions';
  static const String accounts = '/accounts';
  static const String categories = '/categories';
  static const String transfers = '/transfers';
  static const String budgets = '/budgets';
}
