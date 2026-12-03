import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/money_format.dart';
import '../../accounts/providers/account_provider.dart';
import '../models/budget.dart';
import '../providers/budget_provider.dart';
import '../widgets/budget_home_widget.dart';
import 'pin_budget.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key, this.initialMonth, this.focusedBudgetId});

  final DateTime? initialMonth;
  final int? focusedBudgetId;

  @override
  ConsumerState<BudgetsScreen> createState() =>
      _BudgetsScreenState();
}

class _BudgetsScreenState
    extends ConsumerState<BudgetsScreen> {
  late DateTime _selectedMonth;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();

    _selectedMonth = widget.initialMonth ?? DateTime(
      now.year,
      now.month,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refresh();
    });
  }

  @override
  void didUpdateWidget(covariant BudgetsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMonth != widget.initialMonth ||
        oldWidget.focusedBudgetId != widget.focusedBudgetId) {
      _selectedMonth = widget.initialMonth ?? DateTime(DateTime.now().year, DateTime.now().month);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refresh();
      });
    }
  }

  Future<void> _loadBudgets() async {
    await ref
        .read(budgetProvider.notifier)
        .loadBudgets(
          month: _selectedMonth.month,
          year: _selectedMonth.year,
        );
  }

  Future<void> _refresh() async {
    await Future.wait([
      _loadBudgets(),
      ref.read(accountProvider.notifier).loadAccounts(),
    ]);
  }

  Future<void> _createBudget() async {
    final budget = await context.push<BudgetModel>('/budgets/add');
    if (!mounted || budget == null) return;
    setState(() => _selectedMonth = DateTime(budget.year, budget.month));
    await _refresh();
    if (!mounted) return;
    if (!BudgetHomeWidget.isAndroid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Budget créé avec succès.')),
      );
      return;
    }
    final pin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Budget créé'),
        content: const Text('Suivre ce budget sur l’écran d’accueil du téléphone ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Plus tard'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Épingler'),
          ),
        ],
      ),
    );
    if (mounted && pin == true) {
      await pinBudget(context, ref.read(budgetHomeWidgetProvider), budget);
    }
  }

  void _previousMonth() {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month - 1,
      );
    });

    _loadBudgets();
  }

  void _nextMonth() {
    final now = DateTime.now();

    final currentMonth = DateTime(
      now.year,
      now.month,
    );

    if (!_selectedMonth.isBefore(currentMonth)) {
      return;
    }

    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + 1,
      );
    });

    _loadBudgets();
  }

  String _monthLabel(DateTime date) {
    const months = [
      'Janvier',
      'Février',
      'Mars',
      'Avril',
      'Mai',
      'Juin',
      'Juillet',
      'Août',
      'Septembre',
      'Octobre',
      'Novembre',
      'Décembre',
    ];

    return '${months[date.month - 1]} ${date.year}';
  }

  bool get _isCurrentMonth {
    final now = DateTime.now();

    return _selectedMonth.year == now.year &&
        _selectedMonth.month == now.month;
  }

  double get _totalBudget {
    final budgets =
        ref.read(budgetProvider).budgets;

    return budgets.fold(
      0,
      (total, budget) => total + budget.budget,
    );
  }

  double get _totalSpent {
    final budgets =
        ref.read(budgetProvider).budgets;

    return budgets.fold(
      0,
      (total, budget) => total + budget.spent,
    );
  }

  double get _totalRemaining {
    return _totalBudget - _totalSpent;
  }

  double get _overallPercentage {
    if (_totalBudget <= 0) {
      return 0;
    }

    return (_totalSpent / _totalBudget) * 100;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(budgetProvider);
    final accounts = ref.watch(accountProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: state.isLoading
                ? null
                : _refresh,
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _buildBody(context, state, accounts),
      ),

      floatingActionButton: FloatingActionButton(
        heroTag: 'add-budget',
        onPressed: _createBudget,
        child: const Icon(
          Icons.add_rounded,
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    BudgetState state,
    AccountState accounts,
  ) {
    if (state.isLoading &&
        state.budgets.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state.error != null &&
        state.budgets.isEmpty) {
      return ListView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height:
                MediaQuery.of(context).size.height *
                    0.25,
          ),
          _ErrorView(
            message: state.error!,
            onRetry: _loadBudgets,
          ),
        ],
      );
    }

    if (state.budgets.isEmpty) {
      return ListView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height:
                MediaQuery.of(context).size.height *
                    0.18,
          ),
          _EmptyBudgets(onAdd: _createBudget),
        ],
      );
    }

    final currency = accounts.budgetCurrency;
    final focusedId = widget.focusedBudgetId;
    final budgets = [
      ...state.budgets.where((budget) => budget.id == focusedId),
      ...state.budgets.where((budget) => budget.id != focusedId),
    ];
    return ListView(
      physics:
          const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        _buildMonthSelector(context),

        const SizedBox(height: 16),

        if (currency != null)
          _buildSummary(context, currency)
        else if (accounts.error != null)
          const Text('Impossible de vérifier la devise des comptes. Actualisez pour réessayer.')
        else if (accounts.hasLoaded && !accounts.isLoading)
          const Text('Le suivi des dépenses est disponible avec une seule devise de compte.'),

        const SizedBox(height: 20),

        Text(
          'Mes budgets',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),

        const SizedBox(height: 12),

        ...budgets.map(
          (budget) => Padding(
            padding:
                const EdgeInsets.only(bottom: 12),
            child: _BudgetCard(
              budget: budget,
              currency: currency,
              onPin: BudgetHomeWidget.isAndroid
                  ? () => pinBudget(context, ref.read(budgetHomeWidgetProvider), budget)
                  : null,
              onEdit: () => _editBudget(budget),
              onDelete: () =>
                  _deleteBudget(budget),
            ),
          ),
        ),

        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildMonthSelector(
    BuildContext context,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 6,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Mois précédent',
              onPressed: _previousMonth,
              icon: const Icon(
                Icons.chevron_left_rounded,
              ),
            ),

            Expanded(
              child: Center(
                child: Column(
                  children: [
                    Text(
                      'Période',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _monthLabel(
                        _selectedMonth,
                      ),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(
                            fontWeight:
                                FontWeight.bold,
                          ),
                    ),
                  ],
                ),
              ),
            ),

            IconButton(
              tooltip: 'Mois suivant',
              onPressed: _isCurrentMonth
                  ? null
                  : _nextMonth,
              icon: const Icon(
                Icons.chevron_right_rounded,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(
    BuildContext context,
    String currency,
  ) {
    final totalBudget = _totalBudget;
    final totalSpent = _totalSpent;
    final totalRemaining = _totalRemaining;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              'Résumé',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _SummaryItem(
                    icon:
                        Icons.account_balance_wallet_outlined,
                    label: 'Budget',
                    value:
                        formatMoney(totalBudget, currency),
                  ),
                ),

                Expanded(
                  child: _SummaryItem(
                    icon:
                        Icons.shopping_cart_outlined,
                    label: 'Dépensé',
                    value:
                        formatMoney(totalSpent, currency),
                  ),
                ),

                Expanded(
                  child: _SummaryItem(
                    icon:
                        Icons.savings_outlined,
                    label: 'Restant',
                    value:
                        formatMoney(totalRemaining, currency),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(child: Text('Utilisation globale')),
                const SizedBox(width: 8),
                Text(
                  '${_overallPercentage.toStringAsFixed(1)} %',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            ClipRRect(
              borderRadius:
                  BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value:
                    (_overallPercentage / 100)
                        .clamp(0.0, 1.0),
                minHeight: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editBudget(
    BudgetModel budget,
  ) async {
    final result =
        await context.push<bool>(
      '/budgets/${budget.id}/edit',
      extra: budget,
    );

    if (result == true) {
      await _refresh();
    }
  }

  Future<void> _deleteBudget(
    BudgetModel budget,
  ) async {
    final confirmed =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Supprimer le budget',
          ),
          content: Text(
            'Voulez-vous vraiment supprimer le budget "${budget.categoryName}" ?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(context)
                      .pop(false),
              child: const Text(
                'Annuler',
              ),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context)
                      .pop(true),
              child: const Text(
                'Supprimer',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    final success =
        await ref
            .read(budgetProvider.notifier)
            .deleteBudget(budget.id);

    if (!mounted) {
      return;
    }

    if (success) {
      unawaited(ref.read(budgetHomeWidgetProvider).refresh());
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Budget supprimé.',
          ),
        ),
      );
    } else {
      final error =
          ref.read(budgetProvider).error;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            error ??
                'Impossible de supprimer le budget.',
          ),
        ),
      );
    }
  }

}

// ============================================================
// BUDGET CARD
// ============================================================

class _BudgetCard extends StatelessWidget {
  final BudgetModel budget;
  final String? currency;
  final VoidCallback? onPin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BudgetCard({
    required this.budget,
    required this.currency,
    required this.onPin,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme =
        Theme.of(context);

    final percentage =
        budget.percentage.clamp(0, 100);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                _CategoryIcon(
                  budget: budget,
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        budget.categoryName,
                        style: theme
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              fontWeight:
                                  FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 3),
                      if (currency != null) Text(
                        budget.statusLabel,
                        style: theme
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                              color:
                                  _statusColor(
                                context,
                                budget.status,
                              ),
                              fontWeight:
                                  FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),

                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'pin') {
                      onPin?.call();
                    }
                    if (value == 'edit') {
                      onEdit();
                    }

                    if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (context) => [
                    if (onPin != null)
                      const PopupMenuItem(
                        value: 'pin',
                        child: ListTile(
                          leading: Icon(Icons.push_pin_outlined),
                          title: Text('Épingler à l’écran d’accueil'),
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(
                          Icons.edit_outlined,
                        ),
                        title: Text(
                          'Modifier',
                        ),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(
                          Icons.delete_outline,
                        ),
                        title: Text(
                          'Supprimer',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                if (currency != null) ...[
                  Expanded(
                    child: Text('${formatMoney(budget.spent, currency)} dépensé'),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    '${formatMoney(budget.budget, currency)} budget',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (currency != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (percentage / 100).clamp(0.0, 1.0),
                  minHeight: 9,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${budget.percentage.toStringAsFixed(1)} % utilisé',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${formatMoney(budget.remaining, currency)} restant',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: budget.remaining < 0 ? theme.colorScheme.error : null,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _statusColor(
    BuildContext context,
    String status,
  ) {
    final scheme =
        Theme.of(context).colorScheme;

    switch (status) {
      case 'EXCEEDED':
        return scheme.error;

      case 'WARNING':
        return Colors.orange;

      case 'ON_TRACK':
        return Colors.green;

      default:
        return scheme.onSurfaceVariant;
    }
  }
}

// ============================================================
// CATEGORY ICON
// ============================================================

class _CategoryIcon extends StatelessWidget {
  final BudgetModel budget;

  const _CategoryIcon({
    required this.budget,
  });

  @override
  Widget build(BuildContext context) {
    IconData icon =
        Icons.category_outlined;

    switch (budget.categoryIcon) {
      case 'restaurant':
      case 'restaurant_outlined':
        icon = Icons.restaurant_outlined;
        break;

      case 'directions_car':
      case 'directions_car_outlined':
        icon = Icons.directions_car_outlined;
        break;

      case 'home':
      case 'home_outlined':
        icon = Icons.home_outlined;
        break;

      case 'shopping_cart':
      case 'shopping_cart_outlined':
        icon =
            Icons.shopping_cart_outlined;
        break;

      case 'movie':
      case 'movie_outlined':
        icon = Icons.movie_outlined;
        break;

      case 'payments':
      case 'payments_outlined':
        icon = Icons.payments_outlined;
        break;
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius:
            BorderRadius.circular(14),
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,
      ),
      child: Icon(icon),
    );
  }
}

// ============================================================
// SUMMARY ITEM
// ============================================================

class _SummaryItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 22),
        const SizedBox(height: 6),
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .bodySmall,
        ),
        const SizedBox(height: 3),
        Text(
          value,
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }
}

// ============================================================
// EMPTY
// ============================================================

class _EmptyBudgets extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyBudgets({
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 64,
              color: Theme.of(context)
                  .colorScheme
                  .onSurfaceVariant,
            ),

            const SizedBox(height: 16),

            Text(
              'Aucun budget',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),

            const SizedBox(height: 8),

            Text(
              'Vous n’avez pas encore créé de budget pour ${_monthName(DateTime.now().month)}.',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium,
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(
                Icons.add_rounded,
              ),
              label: const Text(
                'Créer un budget',
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _monthName(int month) {
    const months = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];

    return months[month - 1];
  }
}

// ============================================================
// ERROR
// ============================================================

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline,
              size: 52,
            ),

            const SizedBox(height: 16),

            const Text(
              'Impossible de charger les budgets.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              message,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label: const Text(
                'Réessayer',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
