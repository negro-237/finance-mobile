import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/formatting/money_format.dart';
import '../../accounts/providers/account_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/budget.dart';
import '../providers/budget_provider.dart';

final budgetHomeWidgetProvider = Provider<BudgetHomeWidget>(
  BudgetHomeWidget.new,
);

class BudgetHomeWidget {
  BudgetHomeWidget(this._ref);

  static const channel = MethodChannel('finance/budget_widget');
  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  final Ref _ref;
  Future<void> _refreshing = Future.value();

  int? get _owner {
    final session = _ref.read(authProvider);
    return session.isAuthenticated ? session.user?.id : null;
  }

  Future<void> sessionChanged(int? owner) async {
    if (!isAndroid) return;
    try {
      await channel.invokeMethod<void>('setOwner', owner);
      if (owner != null && owner == _owner) unawaited(refresh());
    } on MissingPluginException {
      // The channel exists only in the Android app.
    } on PlatformException {
      debugPrint('Impossible de mettre à jour la session du widget Budget.');
    }
  }

  Future<bool> pin(BudgetModel budget) async {
    if (!isAndroid) return false;
    final owner = _owner;
    if (owner == null) return false;
    try {
      final snapshot = (await _snapshots([_targetFor(budget)])).single;
      if (_owner != owner) return false;
      return await channel.invokeMethod<bool>('pin', {
            'owner': owner,
            'snapshot': snapshot,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> refresh({BudgetModel? changed}) {
    if (!isAndroid) return Future.value();
    final owner = _owner;
    if (owner == null) return Future.value();
    _refreshing = _refreshing.then((_) => _refresh(owner, changed));
    return _refreshing;
  }

  Future<void> _refresh(int owner, BudgetModel? changed) async {
    if (_owner != owner) return;
    try {
      final targets = await channel.invokeListMethod<Map<Object?, Object?>>(
        'targets',
        owner,
      );
      if (targets == null || targets.isEmpty || _owner != owner) return;
      final snapshots = await _snapshots([
        for (final target in targets)
          if (changed != null && changed.id == target['budgetId'])
            _targetFor(changed)
          else
            (
              id: target['budgetId'] as int,
              month: target['month'] as int,
              year: target['year'] as int,
            ),
      ]);
      if (_owner != owner) return;
      await channel.invokeMethod<void>('update', {
        'owner': owner,
        'snapshots': snapshots,
      });
    } on MissingPluginException {
      // Nothing is pinned outside Android.
    } catch (_) {
      // Keep the last successful summary while offline.
      debugPrint('Impossible de mettre à jour le widget Budget.');
    }
  }

  Future<List<Map<String, Object>>> _snapshots(
    List<_BudgetTarget> targets,
  ) async {
    final repository = _ref.read(budgetRepositoryProvider);
    final periods = {for (final target in targets) (target.year, target.month)};
    final (accounts, summaries) = await (
      _ref.read(accountRepositoryProvider).getAccounts(),
      Future.wait([
        for (final (year, month) in periods)
          repository.getSummary(month: month, year: year),
      ]),
    ).wait;
    final currency = AccountState(
      hasLoaded: true,
      accounts: accounts,
    ).budgetCurrency;
    final budgets = {
      for (final summary in summaries)
        for (final budget in summary) budget.id: budget,
    };
    return [
      for (final target in targets)
        _snapshot(target, budgets[target.id], currency),
    ];
  }

  Map<String, Object> _snapshot(
    _BudgetTarget target,
    BudgetModel? budget,
    String? currency,
  ) {
    final period = DateFormat.yMMMM('fr')
        .format(DateTime(target.year, target.month));
    return {
      'budgetId': target.id,
      'month': target.month,
      'year': target.year,
      'title': budget?.categoryName ?? 'Budget indisponible',
      'period': period,
      if (budget == null)
        'message': 'Ce budget n’est plus disponible.'
      else if (currency == null)
        'message': 'Suivi indisponible avec plusieurs devises.'
      else ...{
        'spent':
            '${formatMoney(budget.spent, currency)} dépensés sur ${formatMoney(budget.budget, currency)}',
        'remaining': budget.remaining < 0
            ? '${formatMoney(-budget.remaining, currency)} de dépassement'
            : '${formatMoney(budget.remaining, currency)} restants',
        'percentage':
            '${NumberFormat('0.#', 'fr').format(budget.percentage)} %',
        'progress': budget.percentage.round().clamp(0, 100),
      },
    };
  }
}

typedef _BudgetTarget = ({int id, int month, int year});

_BudgetTarget _targetFor(BudgetModel budget) =>
    (id: budget.id, month: budget.month, year: budget.year);
