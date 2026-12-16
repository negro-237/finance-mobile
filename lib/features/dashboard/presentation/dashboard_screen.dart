import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/money_format.dart';
import '../../../core/theme/finance_theme.dart';
import '../../../core/widgets/finance_mark.dart';
import '../../accounts/models/account.dart';
import '../../transfers/models/transfer.dart';
import '../models/dashboard.dart';
import '../providers/dashboard_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() =>
      _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();

    Future.microtask(() async {
      await ref.read(dashboardProvider.notifier).loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardProvider);

    return Scaffold(
      backgroundColor:
          Theme.of(context).colorScheme.surface,
      appBar: _buildAppBar(context),
      body: _buildBody(
        context,
        state,
      ),
    );
  }

  // ============================================================
  // APP BAR
  // ============================================================

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
  ) {
    return AppBar(
      elevation: 0,
      backgroundColor: Theme.of(context).colorScheme.surface,
      titleSpacing: 20,
      title: const Row(
        children: [
          FinanceMark(size: 30),
          SizedBox(width: 10),
          Text(
            'Ma Kombi',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Actualiser',
          onPressed: () async {
            await ref
                .read(dashboardProvider.notifier)
                .refresh();
          },
          icon: const Icon(
            Icons.refresh_rounded,
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  // ============================================================
  // BODY
  // ============================================================

  Widget _buildBody(
    BuildContext context,
    DashboardState state,
  ) {
    if (state.isLoading && state.dashboard == null) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state.error != null && state.dashboard == null) {
      return _buildErrorState(
        context,
        state.error!,
      );
    }

    final dashboard = state.dashboard;

    if (dashboard == null) {
      return _buildEmptyState(context);
    }

    final currency = dashboard.currency;
    return RefreshIndicator(
      onRefresh: () async {
        await ref
            .read(dashboardProvider.notifier)
            .refresh();
      },
      child: LayoutBuilder(
        builder: (
          context,
          constraints,
        ) {
          final isDesktop = constraints.maxWidth >= 1000;

          final horizontalPadding =
              isDesktop ? 40.0 : 20.0;

          final maxWidth =
              isDesktop ? 1400.0 : double.infinity;

          return ListView(
            physics:
                const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 24,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: maxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      // ------------------------------------------------
                      // HEADER
                      // ------------------------------------------------

                      _buildHeader(context),

                      const SizedBox(height: 24),
                      if (currency != null && dashboard.currencies.length > 1) ...[
                        _buildCurrencyPicker(dashboard, currency, state.isLoading),
                        const SizedBox(height: 16),
                      ],
                      if (state.error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            state.error!,
                            style: TextStyle(color: Theme.of(context).colorScheme.error),
                          ),
                        ),

                      // ------------------------------------------------
                      // SUMMARY
                      // ------------------------------------------------

                      _buildSummaryCards(
                        context,
                        dashboard,
                      ),

                      const SizedBox(height: 28),

                      // ------------------------------------------------
                      // ACCOUNTS
                      // ------------------------------------------------

                      _buildAccountsSection(
                        context,
                        dashboard,
                      ),

                      const SizedBox(height: 28),

                      // ------------------------------------------------
                      // BUDGETS
                      // ------------------------------------------------

                      if (currency != null) ...[
                        _buildBudgetsSection(context, dashboard, currency),
                        const SizedBox(height: 28),
                      ],

                      // ------------------------------------------------
                      // CHARTS
                      // ------------------------------------------------

                      if (currency != null) ...[
                        _buildChartsSection(context, dashboard, isDesktop),
                        const SizedBox(height: 28),
                      ],

                      // ------------------------------------------------
                      // TRANSACTIONS
                      // ------------------------------------------------

                      _buildTransactionsSection(
                        context,
                        dashboard,
                      ),

                      const SizedBox(height: 28),

                      // ------------------------------------------------
                      // TRANSFERS
                      // ------------------------------------------------

                      _buildTransfersSection(
                        context,
                        dashboard,
                      ),

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(
    BuildContext context,
  ) {
    final now = DateTime.now();

    final monthNames = [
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

    final month = monthNames[now.month - 1];

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          'Tableau de bord',
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Voici un aperçu de vos finances pour $month ${now.year}.',
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurfaceVariant,
              ),
        ),
      ],
    );
  }

  // ============================================================
  // SUMMARY
  // ============================================================

  Widget _buildCurrencyPicker(Dashboard dashboard, String currency, bool busy) {
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Devise du tableau de bord'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          isDense: true,
          value: currency,
          items: [
            for (final code in dashboard.currencies)
              DropdownMenuItem(
                value: code,
                child: Text(code == 'XAF' ? 'XAF — FCFA' : code),
              ),
          ],
          onChanged: busy ? null : (code) {
            if (code != null && code != currency) {
              ref.read(dashboardProvider.notifier).loadDashboard(currency: code);
            }
          },
        ),
      ),
    );
  }

  Widget _buildSummaryCards(
    BuildContext context,
    Dashboard dashboard,
  ) {
    final currency = dashboard.currency;
    if (currency == null) {
      // Older API versions only supply unfiltered aggregates.
      final balances = <String, double>{};
      for (final account in dashboard.accounts) {
        balances.update(account.currency, (total) => total + account.balance,
            ifAbsent: () => account.balance);
      }
      if (balances.isEmpty) balances[AccountModel.defaultCurrency] = 0;
      return Column(
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final balance in balances.entries)
            _buildBalanceCard(context, balance.value, balance.key),
        ],
      );
    }
    final summary = dashboard.summary;

    final cards = [
      _SummaryCardData(
        title: 'Revenus',
        value: summary.monthlyIncome,
        icon: Icons.trending_up_rounded,
        subtitle: 'Ce mois',
      ),
      _SummaryCardData(
        title: 'Dépenses',
        value: summary.monthlyExpense,
        icon: Icons.trending_down_rounded,
        subtitle: 'Ce mois',
      ),
      _SummaryCardData(
        title: 'Épargne',
        value: summary.monthlySavings,
        icon: Icons.savings_rounded,
        subtitle:
            '${summary.monthlySavingsPercentage.toStringAsFixed(1)} % d’épargne',
        accent: true,
      ),
    ];

    return Column(
      spacing: 12,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBalanceCard(context, summary.totalBalance, currency),
        IntrinsicHeight(
          child: Row(
            spacing: 10,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final card in cards)
                Expanded(child: _buildSummaryCard(context, card, currency)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceCard(BuildContext context, double balance, String currency) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [FinanceTheme.petrol, Color(0xFF24574D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Solde total',
                    style: textTheme.titleMedium?.copyWith(
                      color: FinanceTheme.ivory,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: FinanceTheme.ivory.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: FinanceTheme.lightOchre,
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                formatMoney(balance, currency),
                style: textTheme.displaySmall?.copyWith(
                  color: FinanceTheme.ivory,
                  fontSize: 42,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Comptes actifs en $currency',
              style: textTheme.bodyMedium?.copyWith(
                color: FinanceTheme.ivory.withValues(alpha: 0.82),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    _SummaryCardData data,
    String currency,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(18),
      ),
      child: Padding(
        padding:
            const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration:
                      BoxDecoration(
                    color: data.accent
                        ? colorScheme.secondaryContainer
                        : colorScheme.primaryContainer,
                    borderRadius:
                        BorderRadius.circular(12),
                  ),
                  child: Icon(
                    data.icon,
                    color: data.accent ? colorScheme.secondary : colorScheme.primary,
                    size: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              data.title,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(
                    color: colorScheme
                        .onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 5),
            FittedBox(
              alignment:
                  Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                formatMoney(data.value, currency),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(
                      fontWeight:
                          FontWeight.bold,
                    ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              data.subtitle,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(
                    color: colorScheme
                        .onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ACCOUNTS
  // ============================================================

  Widget _buildAccountsSection(
    BuildContext context,
    Dashboard dashboard,
  ) {
    return _SectionCard(
      title: 'Mes comptes',
      icon: Icons.account_balance_rounded,
      child: dashboard.accounts.isEmpty
          ? _buildSectionEmpty(
              context,
              'Aucun compte disponible.',
            )
          : Column(
              children: dashboard.accounts
                  .map(
                    (account) =>
                        _buildAccountItem(
                      context,
                      account,
                    ),
                  )
                  .toList(),
            ),
    );
  }

  Widget _buildAccountItem(
    BuildContext context,
    DashboardAccount account,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Container(
      margin:
          const EdgeInsets.only(bottom: 10),
      padding:
          const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme
            .surfaceContainerLowest,
        borderRadius:
            BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colorScheme
                  .primaryContainer,
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.account_balance_rounded,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  account.name,
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  account.isActive
                      ? 'Compte actif'
                      : 'Compte inactif',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(
                        color: colorScheme
                            .onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          Text(
            formatMoney(account.balance, account.currency),
            style:
                const TextStyle(
              fontWeight:
                  FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUDGETS
  // ============================================================

  Widget _buildBudgetsSection(
    BuildContext context,
    Dashboard dashboard,
    String currency,
  ) {
    return _SectionCard(
      title: 'Mes budgets',
      icon: Icons.track_changes_rounded,
      child: dashboard.currencies.length > 1
          ? _buildSectionEmpty(
              context,
              'Les budgets ne sont pas associés à une devise.',
            )
          : dashboard.budgets.isEmpty
          ? _buildSectionEmpty(
              context,
              'Aucun budget configuré.',
            )
          : Column(
              children: dashboard.budgets
                  .map(
                    (budget) =>
                        _buildBudgetItem(
                      context,
                      budget,
                      currency,
                    ),
                  )
                  .toList(),
            ),
    );
  }

  Widget _buildBudgetItem(
    BuildContext context,
    DashboardBudget budget,
    String currency,
  ) {
    final percentage =
        (budget.percentage / 100)
            .clamp(0.0, 1.0);

    final colorScheme =
        Theme.of(context).colorScheme;

    final statusColor =
        _getBudgetStatusColor(
      context,
      budget.status,
    );

    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 20,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration:
                    BoxDecoration(
                  color: colorScheme
                      .surfaceContainerHighest,
                  borderRadius:
                      BorderRadius.circular(10),
                ),
                child: Icon(
                  _iconFromName(
                    budget.icon,
                  ),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  budget.categoryName,
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration:
                    BoxDecoration(
                  color: statusColor
                      .withValues(
                    alpha: 0.12,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    20,
                  ),
                ),
                child: Text(
                  _budgetStatusLabel(
                    budget.status,
                  ),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius:
                BorderRadius.circular(10),
            child:
                LinearProgressIndicator(
              value: percentage,
              minHeight: 9,
              backgroundColor:
                  colorScheme
                      .surfaceContainerHighest,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                '${formatMoney(budget.spent, currency)} dépensés',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall,
              ),
              Text(
                'Budget : ${formatMoney(budget.budget, currency)}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(
                      fontWeight:
                          FontWeight.w600,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CHARTS
  // ============================================================

  Widget _buildChartsSection(
    BuildContext context,
    Dashboard dashboard,
    bool isDesktop,
  ) {
    if (isDesktop) {
      return Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _buildExpenseChart(
              context,
              dashboard,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: _buildMonthlyChart(
              context,
              dashboard,
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        _buildExpenseChart(
          context,
          dashboard,
        ),
        const SizedBox(height: 20),
        _buildMonthlyChart(
          context,
          dashboard,
        ),
      ],
    );
  }

  Widget _buildExpenseChart(
    BuildContext context,
    Dashboard dashboard,
  ) {
    return _SectionCard(
      title: 'Dépenses par catégorie',
      icon: Icons.pie_chart_rounded,
      child:
          dashboard.expensesByCategory.isEmpty
              ? _buildSectionEmpty(
                  context,
                  'Aucune dépense ce mois-ci.',
                )
              : Column(
                  children: [
                    SizedBox(
                      height: 230,
                      child: _ExpensePieChart(
                        expenses: dashboard
                            .expensesByCategory,
                        currency: dashboard.currency,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ...dashboard
                        .expensesByCategory
                        .take(6)
                        .map(
                          (expense) =>
                              _buildExpenseLegend(
                            context,
                            expense,
                            dashboard.currency,
                          ),
                        ),
                  ],
                ),
    );
  }

  Widget _buildExpenseLegend(
    BuildContext context,
    ExpenseByCategory expense,
    String? currency,
  ) {
    final color = _parseColor(
      expense.color,
      Theme.of(context)
          .colorScheme
          .primary,
    );

    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 10,
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration:
                BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              expense.categoryName,
            ),
          ),
          Text(
            formatMoney(expense.amount, currency),
            style:
                const TextStyle(
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyChart(
    BuildContext context,
    Dashboard dashboard,
  ) {
    return _SectionCard(
      title: 'Évolution financière',
      icon: Icons.bar_chart_rounded,
      child: dashboard.monthlyOverview.isEmpty
          ? _buildSectionEmpty(
              context,
              'Aucune donnée disponible.',
            )
          : SizedBox(
              height: 280,
              child: _MonthlyBarChart(
                data:
                    dashboard.monthlyOverview,
              ),
            ),
    );
  }

  // ============================================================
  // TRANSACTIONS
  // ============================================================

  Widget _buildTransactionsSection(
    BuildContext context,
    Dashboard dashboard,
  ) {
    return _SectionCard(
      title: 'Transactions récentes',
      icon: Icons.receipt_long_rounded,
      child: dashboard.recentTransactions.isEmpty
          ? _buildSectionEmpty(
              context,
              'Aucune transaction récente.',
            )
          : Column(
              children: dashboard
                  .recentTransactions
                  .map(
                    (transaction) =>
                        _buildTransactionItem(
                      context,
                      transaction,
                    ),
                  )
                  .toList(),
            ),
    );
  }

  Widget _buildTransactionItem(
    BuildContext context,
    RecentTransaction transaction,
  ) {
    final isIncome =
        transaction.type.toUpperCase() ==
            'INCOME';

    final colorScheme =
        Theme.of(context).colorScheme;

    final iconColor = isIncome
        ? Colors.green
        : colorScheme.error;

    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 10,
      ),
      padding:
          const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme
            .surfaceContainerLowest,
        borderRadius:
            BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration:
                BoxDecoration(
              color: iconColor.withValues(
                alpha: 0.12,
              ),
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: Icon(
              isIncome
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: iconColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.description ??
                      transaction.categoryName ??
                      'Transaction',
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${transaction.accountName} • ${_formatDate(transaction.date)}',
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(
                        color: colorScheme
                            .onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${isIncome ? '+' : '-'}${formatMoney(transaction.amount, transaction.currency)}',
            style: TextStyle(
              color: iconColor,
              fontWeight:
                  FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TRANSFERS
  // ============================================================

  Widget _buildTransfersSection(
    BuildContext context,
    Dashboard dashboard,
  ) {
    final transfers =
        dashboard.recentTransfers.take(5).toList();

    return _SectionCard(
      title: 'Derniers virements',
      icon: Icons.swap_horiz_rounded,
      child: transfers.isEmpty
          ? Column(
              children: [
                _buildSectionEmpty(
                  context,
                  'Aucun virement récent.',
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () {
                    context.push(
                      '/transactions/transfers',
                    );
                  },
                  icon: const Icon(
                    Icons.swap_horiz_rounded,
                  ),
                  label: const Text(
                    'Voir les virements',
                  ),
                ),
              ],
            )
          : Column(
              children: [
                ...transfers.map(
                  (transfer) =>
                      _buildDashboardTransferItem(
                    context,
                    transfer,
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment:
                      Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () {
                      context.push(
                        '/transactions/transfers',
                      );
                    },
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                    ),
                    label: const Text(
                      'Voir tous les virements',
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildDashboardTransferItem(
    BuildContext context,
    TransferModel transfer,
  ) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 10,
      ),
      padding:
          const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme
            .surfaceContainerLowest,
        borderRadius:
            BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // ------------------------------------------------------
          // ICON
          // ------------------------------------------------------

          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colorScheme
                  .primaryContainer,
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.swap_horiz_rounded,
              color: colorScheme.primary,
            ),
          ),

          const SizedBox(width: 12),

          // ------------------------------------------------------
          // INFOS
          // ------------------------------------------------------

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  transfer.description
                              ?.trim()
                              .isNotEmpty ==
                          true
                      ? transfer.description!
                      : 'Virement',
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 5),

                Row(
                  children: [
                    Flexible(
                      child: Text(
                        transfer.sourceAccountName,
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                              color: colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ),

                    Padding(
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 5,
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color:
                            colorScheme.primary,
                      ),
                    ),

                    Flexible(
                      child: Text(
                        transfer.destinationAccountName,
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                              color: colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 4),

                Text(
                  transfer.formattedDate,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(
                        color: colorScheme
                            .onSurfaceVariant,
                        fontSize: 11,
                      ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // ------------------------------------------------------
          // MONTANT
          // ------------------------------------------------------

          Text(
            transfer.formattedAmount,
            style: TextStyle(
              fontWeight:
                  FontWeight.bold,
              color: colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ERROR / EMPTY
  // ============================================================

  Widget _buildErrorState(
    BuildContext context,
    String error,
  ) {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(24),
        child: Column(
          mainAxisSize:
              MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 60,
              color: Theme.of(context)
                  .colorScheme
                  .error,
            ),
            const SizedBox(height: 16),
            const Text(
              'Impossible de charger le tableau de bord',
              textAlign:
                  TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign:
                  TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                await ref
                    .read(
                      dashboardProvider
                          .notifier,
                    )
                    .loadDashboard();
              },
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

  Widget _buildEmptyState(
    BuildContext context,
  ) {
    return const Center(
      child: Text(
        'Aucune donnée disponible.',
      ),
    );
  }

  Widget _buildSectionEmpty(
    BuildContext context,
    String text,
  ) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        vertical: 25,
      ),
      child: Center(
        child: Text(
          text,
          textAlign:
              TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurfaceVariant,
              ),
        ),
      ),
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================

  String _formatDate(DateTime date) {
    final day = date.day
        .toString()
        .padLeft(2, '0');

    final month = date.month
        .toString()
        .padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Color _getBudgetStatusColor(
    BuildContext context,
    String status,
  ) {
    switch (status.toUpperCase()) {
      case 'EXCEEDED':
        return Theme.of(context)
            .colorScheme
            .error;

      case 'WARNING':
        return Theme.of(context).colorScheme.secondary;

      case 'ON_TRACK':
      default:
        return Colors.green;
    }
  }

  String _budgetStatusLabel(
    String status,
  ) {
    switch (status.toUpperCase()) {
      case 'EXCEEDED':
        return 'Dépassé';

      case 'WARNING':
        return 'Attention';

      case 'ON_TRACK':
      default:
        return 'En bonne voie';
    }
  }

  IconData _iconFromName(
    String? icon,
  ) {
    switch (icon) {
      case 'home':
        return Icons.home_rounded;

      case 'food':
      case 'restaurant':
        return Icons.restaurant_rounded;

      case 'car':
      case 'transport':
        return Icons.directions_car_rounded;

      case 'shopping':
        return Icons.shopping_bag_rounded;

      case 'health':
        return Icons.health_and_safety_rounded;

      case 'education':
        return Icons.school_rounded;

      case 'entertainment':
        return Icons.movie_rounded;

      case 'travel':
        return Icons.flight_rounded;

      case 'phone':
        return Icons.phone_android_rounded;

      default:
        return Icons.category_rounded;
    }
  }

  Color _parseColor(
    String? color,
    Color fallback,
  ) {
    if (color == null || color.isEmpty) {
      return fallback;
    }

    try {
      var hex = color.replaceAll(
        '#',
        '',
      );

      if (hex.length == 6) {
        hex = 'FF$hex';
      }

      return Color(
        int.parse(
          hex,
          radix: 16,
        ),
      );
    } catch (_) {
      return fallback;
    }
  }
}

// ============================================================
// SUMMARY CARD DATA
// ============================================================

class _SummaryCardData {
  final String title;
  final double value;
  final IconData icon;
  final String subtitle;
  final bool accent;

  const _SummaryCardData({
    required this.title,
    required this.value,
    required this.icon,
    required this.subtitle,
    this.accent = false,
  });
}

// ============================================================
// SECTION CARD
// ============================================================

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(18),
      ),
      child: Padding(
        padding:
            const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: Theme.of(context)
                      .colorScheme
                      .primary,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

// ============================================================
// PIE CHART
// ============================================================

class _ExpensePieChart
    extends StatelessWidget {
  final List<ExpenseByCategory> expenses;
  final String? currency;

  const _ExpensePieChart({
    required this.expenses,
    this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final total =
        expenses.fold<double>(
      0,
      (sum, item) =>
          sum + item.amount,
    );

    if (total <= 0) {
      return const Center(
        child: Text(
          'Aucune donnée',
        ),
      );
    }

    return CustomPaint(
      painter:
          _ExpensePieChartPainter(
        expenses: expenses,
        total: total,
        fallbackColor:
            Theme.of(context)
                .colorScheme
                .primary,
      ),
      child: Center(
        child: Column(
          mainAxisSize:
              MainAxisSize.min,
          children: [
            SizedBox(
              width: 112,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatMoney(total, currency),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Total',
              style:
                  Theme.of(context)
                      .textTheme
                      .bodySmall,
            ),
          ],
        ),
      ),
    );
  }

}

class _ExpensePieChartPainter
    extends CustomPainter {
  final List<ExpenseByCategory> expenses;
  final double total;
  final Color fallbackColor;

  _ExpensePieChartPainter({
    required this.expenses,
    required this.total,
    required this.fallbackColor,
  });

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    final radius =
        math.min(
              size.width,
              size.height,
            ) /
            2 -
        10;

    var startAngle =
        -math.pi / 2;

    for (var i = 0;
        i < expenses.length;
        i++) {
      final expense =
          expenses[i];

      final sweepAngle =
          (expense.amount / total) *
              2 *
              math.pi;

      final color =
          _parseColor(
        expense.color,
        fallbackColor,
        i,
      );

      final paint = Paint()
        ..style =
            PaintingStyle.stroke
        ..strokeWidth = 32
        ..strokeCap =
            StrokeCap.butt
        ..color = color;

      canvas.drawArc(
        Rect.fromCircle(
          center: center,
          radius: radius,
        ),
        startAngle,
        sweepAngle,
        false,
        paint,
      );

      startAngle +=
          sweepAngle;
    }
  }

  Color _parseColor(
    String? color,
    Color fallback,
    int index,
  ) {
    if (color != null &&
        color.isNotEmpty) {
      try {
        var hex =
            color.replaceAll(
          '#',
          '',
        );

        if (hex.length == 6) {
          hex = 'FF$hex';
        }

        return Color(
          int.parse(
            hex,
            radix: 16,
          ),
        );
      } catch (_) {}
    }

    final colors = [
      fallback,
      Colors.orange,
      Colors.green,
      Colors.blue,
      Colors.purple,
      Colors.red,
    ];

    return colors[
        index % colors.length];
  }

  @override
  bool shouldRepaint(
    covariant
        _ExpensePieChartPainter
            oldDelegate,
  ) {
    return oldDelegate.expenses !=
        expenses;
  }
}

// ============================================================
// MONTHLY BAR CHART
// ============================================================

class _MonthlyBarChart
    extends StatelessWidget {
  final List<MonthlyOverview> data;

  const _MonthlyBarChart({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final maxValue =
        data.fold<double>(
      0,
      (max, item) => math.max(
        max,
        math.max(
          item.income,
          item.expense,
        ),
      ),
    );

    if (maxValue <= 0) {
      return const Center(
        child: Text(
          'Aucune donnée',
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: CustomPaint(
            painter:
                _MonthlyBarChartPainter(
              data: data,
              maxValue: maxValue,
              incomeColor: FinanceTheme.petrol,
              expenseColor: FinanceTheme.ochre,
              gridColor:
                  Theme.of(context)
                      .colorScheme
                      .outlineVariant,
            ),
            child:
                const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment:
              MainAxisAlignment
                  .center,
          children: [
            const _ChartLegend(
              label: 'Revenus',
              color: FinanceTheme.petrol,
            ),
            const SizedBox(width: 20),
            const _ChartLegend(
              label: 'Dépenses',
              color: FinanceTheme.ochre,
            ),
          ],
        ),
      ],
    );
  }
}

class _ChartLegend
    extends StatelessWidget {
  final String label;
  final Color color;

  const _ChartLegend({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration:
              BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style:
              Theme.of(context)
                  .textTheme
                  .bodySmall,
        ),
      ],
    );
  }
}

class _MonthlyBarChartPainter
    extends CustomPainter {
  final List<MonthlyOverview> data;
  final double maxValue;
  final Color incomeColor;
  final Color expenseColor;
  final Color gridColor;

  _MonthlyBarChartPainter({
    required this.data,
    required this.maxValue,
    required this.incomeColor,
    required this.expenseColor,
    required this.gridColor,
  });

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    const topPadding = 10.0;
    const bottomPadding = 30.0;
    const leftPadding = 8.0;
    const rightPadding = 8.0;

    final chartHeight =
        size.height -
        topPadding -
        bottomPadding;

    final chartWidth =
        size.width -
        leftPadding -
        rightPadding;

    final paint = Paint()
      ..strokeWidth = 1;

    // ----------------------------------------------------------
    // GRID
    // ----------------------------------------------------------

    for (var i = 0; i <= 4; i++) {
      final y =
          topPadding +
          chartHeight -
          (chartHeight / 4 * i);

      paint.color = gridColor;

      canvas.drawLine(
        Offset(
          leftPadding,
          y,
        ),
        Offset(
          size.width -
              rightPadding,
          y,
        ),
        paint,
      );
    }

    final groupWidth =
        chartWidth / data.length;

    final barWidth =
        math.min(
      14.0,
      groupWidth * 0.22,
    );

    for (var i = 0;
        i < data.length;
        i++) {
      final item = data[i];

      final centerX =
          leftPadding +
          groupWidth * i +
          groupWidth / 2;

      final incomeHeight =
          item.income /
              maxValue *
              chartHeight;

      final expenseHeight =
          item.expense /
              maxValue *
              chartHeight;

      final incomePaint = Paint()
        ..color = incomeColor;

      final expensePaint = Paint()
        ..color = expenseColor;

      final incomeRect =
          Rect.fromLTWH(
        centerX -
            barWidth -
            2,
        topPadding +
            chartHeight -
            incomeHeight,
        barWidth,
        incomeHeight,
      );

      final expenseRect =
          Rect.fromLTWH(
        centerX + 2,
        topPadding +
            chartHeight -
            expenseHeight,
        barWidth,
        expenseHeight,
      );

      canvas.drawRRect(
        RRect.fromRectAndCorners(
          incomeRect,
          topLeft:
              const Radius.circular(5),
          topRight:
              const Radius.circular(5),
        ),
        incomePaint,
      );

      canvas.drawRRect(
        RRect.fromRectAndCorners(
          expenseRect,
          topLeft:
              const Radius.circular(5),
          topRight:
              const Radius.circular(5),
        ),
        expensePaint,
      );

      final monthText =
          _monthShortName(
        item.month,
      );

      final textPainter =
          TextPainter(
        text: TextSpan(
          text: monthText,
          style:
              const TextStyle(
            fontSize: 10,
          ),
        ),
        textDirection:
            TextDirection.ltr,
      );

      textPainter.layout();

      textPainter.paint(
        canvas,
        Offset(
          centerX -
              textPainter.width /
                  2,
          size.height - 18,
        ),
      );
    }
  }

  String _monthShortName(
    int month,
  ) {
    const months = [
      'Jan',
      'Fév',
      'Mar',
      'Avr',
      'Mai',
      'Juin',
      'Juil',
      'Aoû',
      'Sep',
      'Oct',
      'Nov',
      'Déc',
    ];

    if (month < 1 ||
        month > 12) {
      return '';
    }

    return months[month - 1];
  }

  @override
  bool shouldRepaint(
    covariant
        _MonthlyBarChartPainter
            oldDelegate,
  ) {
    return oldDelegate.data !=
            data ||
        oldDelegate.maxValue !=
            maxValue;
  }
}
