import 'package:flutter/material.dart';
import 'package:flutter_application_1/features/transactions/presentation/add_transaction_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/transaction.dart';
import '../providers/transaction_provider.dart';

class TransactionsScreen
    extends ConsumerStatefulWidget {
  const TransactionsScreen({
    super.key,
  });

  @override
  ConsumerState<TransactionsScreen>
      createState() =>
          _TransactionsScreenState();
}

class _TransactionsScreenState
    extends ConsumerState<TransactionsScreen> {
  final _searchController =
      TextEditingController();

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref
          .read(
            transactionProvider
                .notifier,
          )
          .loadTransactions();
    });

    _searchController.addListener(() {
      ref
          .read(
            transactionProvider
                .notifier,
          )
          .setSearchQuery(
            _searchController.text,
          );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddOptions(
    BuildContext context,
  ) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding:
                const EdgeInsets.fromLTRB(
              16,
              8,
              16,
              24,
            ),
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              children: [
                ListTile(
                  leading: const CircleAvatar(
                    child: Icon(
                      Icons.arrow_upward_rounded,
                    ),
                  ),
                  title: const Text(
                    'Ajouter une dépense',
                  ),
                  subtitle: const Text(
                    'Enregistrer une sortie d’argent',
                  ),
                  onTap: () async {
                    Navigator.pop(context);

                    final result =
                        await context.push(
                      '/transactions/add',
                    );

                    if (!mounted) return;

                    if (result == true) {
                      await ref
                          .read(
                            transactionProvider
                                .notifier,
                          )
                          .refresh();
                    }
                  },
                ),

                const SizedBox(
                  height: 4,
                ),

                ListTile(
                  leading: const CircleAvatar(
                    child: Icon(
                      Icons.arrow_downward_rounded,
                    ),
                  ),
                  title: const Text(
                    'Ajouter un revenu',
                  ),
                  subtitle: const Text(
                    'Enregistrer une entrée d’argent',
                  ),
                  onTap: () async {
                    Navigator.pop(context);

                    final result =
                        await context.push(
                      '/transactions/add',
                    );

                    if (!mounted) return;

                    if (result == true) {
                      await ref
                          .read(
                            transactionProvider
                                .notifier,
                          )
                          .refresh();
                    }
                  },
                ),

                const SizedBox(
                  height: 4,
                ),

                ListTile(
                  leading: const CircleAvatar(
                    child: Icon(
                      Icons.swap_horiz_rounded,
                    ),
                  ),
                  title: const Text(
                    'Effectuer un virement',
                  ),
                  subtitle: const Text(
                    'Déplacer de l’argent entre deux comptes',
                  ),
                  onTap: () async {
                    Navigator.pop(context);

                    final result =
                        await context.push(
                      '/transactions/transfer',
                    );

                    if (!mounted) return;

                    if (result == true) {
                      await ref
                          .read(
                            transactionProvider
                                .notifier,
                          )
                          .refresh();
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state =
        ref.watch(transactionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Transactions',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Virements',
            onPressed: () {
              context.push('/transactions/transfers');
            },
            icon: const Icon(
              Icons.swap_horiz_rounded,
            ),
          ),
        ],
      ),

      floatingActionButton:
          FloatingActionButton.extended(
            onPressed: () async  {
              _showAddOptions(context);
            },
            icon: const Icon(
              Icons.add_rounded,
            ),
            label: const Text(
              'Ajouter',
            ),
      ),

      body: _buildBody(
        context,
        state,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    TransactionState state,
  ) {
    if (state.isLoading &&
        state.transactions.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state.error != null &&
        state.transactions.isEmpty) {
      return _buildError(
        context,
        state.error!,
      );
    }

    return RefreshIndicator(
      onRefresh: () {
        return ref
            .read(
              transactionProvider
                  .notifier,
            )
            .refresh();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          16,
          16,
          16,
          100,
        ),
        children: [
          _buildSearch(),

          const SizedBox(height: 16),

          _buildFilters(
            context,
            state,
          ),

          const SizedBox(height: 20),

          _buildSummary(
            context,
            state,
          ),

          const SizedBox(height: 20),

          if (state.filteredTransactions
              .isEmpty)
            _buildEmpty(
              context,
            )
          else
            ...state.filteredTransactions
                .map(
                  (transaction) =>
                      _buildTransaction(
                    context,
                    transaction,
                  ),
                ),
        ],
      ),
    );
  }

  // ============================================================
  // SEARCH
  // ============================================================

  Widget _buildSearch() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText:
            'Rechercher une transaction...',
        prefixIcon: const Icon(
          Icons.search_rounded,
        ),
        suffixIcon:
            _searchController.text.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      _searchController
                          .clear();
                    },
                    icon: const Icon(
                      Icons.clear_rounded,
                    ),
                  )
                : null,
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
        ),
      ),
    );
  }

  // ============================================================
  // FILTERS
  // ============================================================

  Widget _buildFilters(
    BuildContext context,
    TransactionState state,
  ) {
    return SingleChildScrollView(
      scrollDirection:
          Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            context,
            label: 'Toutes',
            filter:
                TransactionFilter.all,
            selected:
                state.filter ==
                    TransactionFilter.all,
          ),

          const SizedBox(width: 8),

          _buildFilterChip(
            context,
            label: 'Revenus',
            filter:
                TransactionFilter.income,
            selected:
                state.filter ==
                    TransactionFilter.income,
          ),

          const SizedBox(width: 8),

          _buildFilterChip(
            context,
            label: 'Dépenses',
            filter:
                TransactionFilter.expense,
            selected:
                state.filter ==
                    TransactionFilter.expense,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    BuildContext context, {
    required String label,
    required TransactionFilter filter,
    required bool selected,
  }) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        ref
            .read(
              transactionProvider
                  .notifier,
            )
            .setFilter(filter);
      },
    );
  }

  // ============================================================
  // SUMMARY
  // ============================================================

  Widget _buildSummary(
    BuildContext context,
    TransactionState state,
  ) {
    final transactions =
        state.filteredTransactions;

    final income =
        transactions
            .where(
              (transaction) =>
                  transaction.isIncome,
            )
            .fold<double>(
              0,
              (
                sum,
                transaction,
              ) =>
                  sum +
                  transaction.amount,
            );

    final expense =
        transactions
            .where(
              (transaction) =>
                  transaction.isExpense,
            )
            .fold<double>(
              0,
              (
                sum,
                transaction,
              ) =>
                  sum +
                  transaction.amount,
            );

    return Row(
      children: [
        Expanded(
          child: _SummaryItem(
            title: 'Revenus',
            value: income,
            icon:
                Icons.trending_up_rounded,
            iconColor: Colors.green,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryItem(
            title: 'Dépenses',
            value: expense,
            icon:
                Icons.trending_down_rounded,
            iconColor:
                Theme.of(context)
                    .colorScheme
                    .error,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // TRANSACTION
  // ============================================================

  Widget _buildTransaction(
    BuildContext context,
    TransactionModel transaction,
  ) {
    final isIncome =
        transaction.isIncome;

    final color = isIncome
        ? Colors.green
        : Theme.of(context)
            .colorScheme
            .error;

    return Dismissible(
      key: ValueKey(
        transaction.id,
      ),

      direction:
          DismissDirection.endToStart,

      confirmDismiss: (_) {
        return _confirmDelete(
          context,
          transaction,
        );
      },

      background: Container(
        margin:
            const EdgeInsets.only(
          bottom: 10,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context)
              .colorScheme
              .error,
          borderRadius:
              BorderRadius.circular(16),
        ),
        alignment:
            Alignment.centerRight,
        padding:
            const EdgeInsets.only(
          right: 20,
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.white,
        ),
      ),

      child: Card(
        elevation: 0,
        margin:
            const EdgeInsets.only(
          bottom: 10,
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 5,
          ),

          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(
                alpha: 0.12,
              ),
              borderRadius:
                  BorderRadius.circular(13),
            ),
            child: Icon(
              isIncome
                  ? Icons
                      .arrow_downward_rounded
                  : Icons
                      .arrow_upward_rounded,
              color: color,
            ),
          ),

          title: Text(
            transaction.description ??
                transaction.categoryName,
            maxLines: 1,
            overflow:
                TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),

          subtitle: Padding(
            padding:
                const EdgeInsets.only(
              top: 4,
            ),
            child: Text(
              '${transaction.categoryName} • ${transaction.accountName}\n${_formatDate(transaction.date)}',
              maxLines: 2,
              overflow:
                  TextOverflow.ellipsis,
            ),
          ),

          trailing: Text(
            '${isIncome ? '+' : '-'}${_formatMoney(transaction.amount)}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // DELETE
  // ============================================================

  Future<bool> _confirmDelete(
    BuildContext context,
    TransactionModel transaction,
  ) async {
    final result =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Supprimer la transaction ?',
          ),
          content: Text(
            'La transaction "${transaction.description ?? transaction.categoryName}" sera supprimée et le solde du compte sera automatiquement recalculé.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text(
                'Annuler',
              ),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: const Text(
                'Supprimer',
              ),
            ),
          ],
        );
      },
    );

    if (result != true) {
      return false;
    }

    try {
      await ref
          .read(
            transactionProvider
                .notifier,
          )
          .deleteTransaction(
            transaction.id,
          );

      if (!mounted) {
        return true;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Transaction supprimée.',
          ),
        ),
      );

      return true;
    } catch (_) {
      if (!mounted) {
        return false;
      }

      final error =
          ref.read(
            transactionProvider,
          ).error;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            error ??
                'Impossible de supprimer la transaction.',
          ),
        ),
      );

      return false;
    }
  }

  // ============================================================
  // EMPTY
  // ============================================================

  Widget _buildEmpty(
    BuildContext context,
  ) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        vertical: 70,
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 65,
            color: Theme.of(context)
                .colorScheme
                .onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucune transaction',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ajoutez votre première transaction.',
            style: TextStyle(
              color: Theme.of(context)
                  .colorScheme
                  .onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ERROR
  // ============================================================

  Widget _buildError(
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
            const Icon(
              Icons.cloud_off_rounded,
              size: 55,
            ),
            const SizedBox(height: 16),
            Text(
              error,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                ref
                    .read(
                      transactionProvider
                          .notifier,
                    )
                    .loadTransactions();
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

  // ============================================================
  // HELPERS
  // ============================================================

  String _formatMoney(
    double amount,
  ) {
    return '${amount.toStringAsFixed(2)} \$';
  }

  String _formatDate(
    DateTime date,
  ) {
    final day =
        date.day.toString().padLeft(
              2,
              '0',
            );

    final month =
        date.month.toString().padLeft(
              2,
              '0',
            );

    return '$day/$month/${date.year}';
  }
}

// ============================================================
// SUMMARY ITEM
// ============================================================

class _SummaryItem
    extends StatelessWidget {
  final String title;
  final double value;
  final IconData icon;
  final Color iconColor;

  const _SummaryItem({
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Card(
      elevation: 0,
      child: Padding(
        padding:
            const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withValues(
                  alpha: 0.12,
                ),
                borderRadius:
                    BorderRadius.circular(
                  10,
                ),
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall,
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    alignment:
                        Alignment.centerLeft,
                    child: Text(
                      '${value.toStringAsFixed(2)} \$',
                      style:
                          const TextStyle(
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}