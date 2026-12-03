import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/formatting/money_format.dart';
import '../../accounts/providers/account_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/budget.dart';
import '../providers/budget_provider.dart';

final budgetNotificationsProvider = Provider<BudgetNotifications>(
  BudgetNotifications.new,
);

class BudgetNotifications {
  BudgetNotifications(this._ref);

  static const channel = MethodChannel('finance/budget_notifications');
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  final Ref _ref;
  Future<void> _checks = Future.value();

  int? get _owner {
    final session = _ref.read(authProvider);
    return session.isAuthenticated ? session.user?.id : null;
  }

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

  Future<bool> setEnabled(bool enabled) async {
    final owner = _owner;
    if (!isAndroid || owner == null) return false;
    return await channel.invokeMethod<bool>('setEnabled', {
          'owner': owner,
          'enabled': enabled,
        }) ??
        false;
  }

  Future<void> openSettings() => channel.invokeMethod<void>('openSettings');

  Future<void> check() {
    final owner = _owner;
    if (owner == null) return Future.value();
    _checks = _checks.then((_) => _check(owner));
    return _checks;
  }

  Future<void> _check(int owner) async {
    if (_owner != owner || !await enabled() || _owner != owner) return;
    try {
      final now = DateTime.now();
      final (accounts, budgets) = await (
        _ref.read(accountRepositoryProvider).getAccounts(),
        _ref
            .read(budgetRepositoryProvider)
            .getSummary(month: now.month, year: now.year),
      ).wait;
      if (_owner != owner) return;
      final currency = AccountState(
        hasLoaded: true,
        accounts: accounts,
      ).budgetCurrency;
      if (currency == null) return;

      final preferences = await SharedPreferences.getInstance();
      String key(BudgetModel budget) =>
          'budget_alert_${owner}_${budget.year}_${budget.month}_${budget.id}';
      final pending = {
        for (final budget in budgets)
          if (_threshold(budget) case final threshold
              when threshold > (preferences.getInt(key(budget)) ?? 0))
            budget.id: (
              key: key(budget),
              threshold: threshold,
              alert: _alert(budget, currency, threshold),
            ),
      };
      if (pending.isEmpty || _owner != owner) return;
      final published = await channel.invokeListMethod<int>('publish', {
        'owner': owner,
        'alerts': [for (final entry in pending.values) entry.alert],
      });
      for (final id in published ?? <int>[]) {
        final entry = pending[id];
        if (entry != null) await preferences.setInt(entry.key, entry.threshold);
      }
    } catch (_) {
      // A failed refresh must not prevent the transaction or the app from opening.
      debugPrint('Impossible de vérifier les alertes de budget.');
    }
  }

  int _threshold(BudgetModel budget) {
    final total = (budget.budget * 100).round();
    final spent = (budget.spent * 100).round();
    if (total <= 0 || spent * 5 < total * 4) return 0;
    return spent >= total ? 100 : 80;
  }

  Map<String, Object> _alert(
    BudgetModel budget,
    String currency,
    int threshold,
  ) {
    final reachedLimit = threshold == 100;
    final message = switch (budget.remaining) {
      < 0 when reachedLimit =>
        'Budget dépassé de ${formatMoney(-budget.remaining, currency)}.',
      _ when reachedLimit =>
        'Limite atteinte. ${formatMoney(budget.spent, currency)} dépensés.',
      _ => 'Il vous reste ${formatMoney(budget.remaining, currency)}.',
    };
    return {
      'budgetId': budget.id,
      'month': budget.month,
      'year': budget.year,
      'threshold': threshold,
      'title': 'Budget · ${budget.categoryName}',
      'message': message,
    };
  }
}
