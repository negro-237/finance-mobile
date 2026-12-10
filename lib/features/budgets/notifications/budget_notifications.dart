import 'dart:async';
import 'dart:math';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/providers/auth_provider.dart';

final budgetNotificationsProvider = Provider<BudgetNotifications>(
  BudgetNotifications.new,
);

class BudgetNotifications {
  BudgetNotifications(this._ref);

  static const channel = MethodChannel('finance/budget_notifications');
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static const _devicePreference = 'finance_push_device';

  final Ref _ref;
  Future<void> _pending = Future.value();
  int? _registeredOwner;
  String? _installationId;
  final _shown = <String>{};

  int? get _owner {
    if (!_ref.mounted) return null;
    final session = _ref.read(authProvider);
    return session.isAuthenticated ? session.user?.id : null;
  }

  FirebaseMessaging? get messaging =>
      isAndroid && Firebase.apps.isNotEmpty ? FirebaseMessaging.instance : null;

  Future<bool> enabled() async {
    final owner = _owner;
    if (!isAndroid || owner == null) return false;
    try {
      return await channel.invokeMethod<bool>('enabled', owner) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> setEnabled(bool value) async {
    final owner = _owner;
    if (!isAndroid || owner == null) return false;
    final allowed = await _setNative(owner, value);
    if (!value) {
      await _serialize(() => _unregister(owner));
      return false;
    }
    if (!allowed) return false;

    try {
      await _serialize(() => _register(owner));
      return _registeredOwner == owner;
    } catch (_) {
      if (_owner == owner) await _setNative(owner, false);
      rethrow;
    }
  }

  Future<bool> _setNative(int owner, bool enabled) async =>
      await channel.invokeMethod<bool>('setEnabled', {
        'owner': owner,
        'enabled': enabled,
      }) ??
      false;

  Future<void> openSettings() => channel.invokeMethod<void>('openSettings');

  Future<void> sync() {
    final owner = _owner;
    if (owner == null || messaging == null) return Future.value();
    return _serialize(() async {
      try {
        if (_owner != owner) return;
        if (await enabled()) {
          await _register(owner);
        } else if (_registeredOwner == owner) {
          await _unregister(owner);
        }
      } catch (_) {
        debugPrint('Impossible de synchroniser les alertes de budget.');
      }
    });
  }

  Future<void> _serialize(Future<void> Function() action) {
    final operation = _pending.then((_) => action());
    _pending = operation.catchError((Object _) {});
    return operation;
  }

  Future<void> _register(int owner) async {
    final firebase = messaging;
    if (firebase == null || _owner != owner) return;
    final registration = firebase.onRegistered.first;
    final (installationId, _) = await (
      registration.timeout(const Duration(seconds: 12)),
      firebase.register(),
    ).wait;
    if (_owner != owner || !await enabled()) return;
    await _saveRegistration(owner, installationId);
  }

  Future<void> registrationChanged(String installationId) async {
    final owner = _owner;
    if (owner == null ||
        _registeredOwner != owner ||
        _installationId == installationId) {
      return;
    }
    await _serialize(() async {
      try {
        if (_owner == owner &&
            _installationId != installationId &&
            await enabled()) {
          await _saveRegistration(owner, installationId);
        }
      } catch (_) {
        debugPrint('Impossible d’actualiser l’inscription aux alertes.');
      }
    });
  }

  Future<void> _saveRegistration(int owner, String installationId) async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_devicePreference) ?? _deviceId();
    await prefs.setString(_devicePreference, id);
    if (_owner != owner) return;
    await _ref
        .read(apiClientProvider)
        .dio
        .put('push-devices/$id', data: {'installationId': installationId});
    if (_owner == owner) {
      _registeredOwner = owner;
      _installationId = installationId;
    }
  }

  Future<void> _unregister(int owner) async {
    _registeredOwner = null;
    _installationId = null;
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_devicePreference);
    try {
      if (id != null && _owner == owner) {
        await _ref.read(apiClientProvider).dio.delete('push-devices/$id');
      }
    } finally {
      await messaging?.unregister();
    }
  }

  Future<void> sessionEnded() async {
    _registeredOwner = null;
    _installationId = null;
    _shown.clear();
    await _serialize(() async {
      if (_owner != null) return;
      try {
        final prefs = await SharedPreferences.getInstance();
        if (prefs.containsKey(_devicePreference)) await messaging?.unregister();
      } catch (_) {
        debugPrint('Impossible de désinscrire cette installation de Firebase.');
      }
    });
  }

  Map<Object?, Object?>? target(RemoteMessage message) {
    if (message.data['kind'] != 'budget_alert') return null;
    final owner = int.tryParse(message.data['owner'] ?? '');
    final id = int.tryParse(message.data['budgetId'] ?? '');
    final month = int.tryParse(message.data['month'] ?? '');
    final year = int.tryParse(message.data['year'] ?? '');
    if (owner == null ||
        id == null ||
        month == null ||
        year == null ||
        owner <= 0 ||
        id <= 0 ||
        month < 1 ||
        month > 12 ||
        year < 2020 ||
        year > 2100) {
      return null;
    }
    return {'owner': owner, 'budgetId': id, 'month': month, 'year': year};
  }

  Future<void> showForeground(RemoteMessage message) async {
    final route = target(message);
    final owner = _owner;
    final alertId = message.data['alertId'];
    final threshold = int.tryParse(message.data['threshold'] ?? '');
    if (route == null ||
        owner == null ||
        route['owner'] != owner ||
        alertId == null ||
        (threshold != 80 && threshold != 100) ||
        !await enabled() ||
        !_shown.add(alertId)) {
      return;
    }

    try {
      await channel.invokeListMethod<int>('publish', {
        'owner': owner,
        'alerts': [
          {
            ...route,
            'alertId': alertId,
            'threshold': threshold,
            'title': message.notification?.title ?? 'Alerte de budget',
            'message':
                message.notification?.body ??
                'Un seuil de budget a été atteint.',
          },
        ],
      });
    } on PlatformException {
      _shown.remove(alertId);
    }
  }

  static String _deviceId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
