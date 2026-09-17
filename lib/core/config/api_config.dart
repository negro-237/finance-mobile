//import 'dart:io';
//import 'package:flutter/foundation.dart';


class ApiConfig {
    static const String baseUrl = 'http://localhost:3000/api/v1/';

    /* static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000/api/v1/';
    }

    if (Platform.isAndroid) {
      return 'http://10.0.2.2:3000/api/v1/';
    }

    return 'http://localhost:3000/api/v1/';
  } */

  static const String login = 'auth/login';
  static const String register = 'auth/register';
  static const String verifyEmail = 'auth/verify-email';
  static const String refresh = 'auth/refresh';
  static const String logout = 'auth/logout';
  static const String me = '/auth/me';

  static const String dashboard = '/dashboard';
  static const String transactions = '/transactions';
  static const String accounts = '/accounts';
  static const String categories = '/categories';
  static const String transfers = '/transfers';
  static const String budgets = '/budgets';
}