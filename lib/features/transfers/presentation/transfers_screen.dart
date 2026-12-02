import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/money_format.dart';
import '../../accounts/providers/account_provider.dart';
import '../models/transfer.dart';
import '../providers/transfer_provider.dart';

enum _TransferPeriod {
  all,
  thisMonth,
  lastMonth,
}

class TransfersScreen extends ConsumerStatefulWidget {
  const TransfersScreen({super.key});

  @override
  ConsumerState<TransfersScreen> createState() =>
      _TransfersScreenState();
}

class _TransfersScreenState extends ConsumerState<TransfersScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  String _searchQuery = '';

  _TransferPeriod _selectedPeriod = _TransferPeriod.all;

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref.read(transferProvider.notifier).loadTransfers();
    });

    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await ref.read(transferProvider.notifier).refresh();
    await ref.read(accountProvider.notifier).refresh();
  }

  Future<void> _createTransfer() async {
    final result = await context.push('/transactions/transfer');

    if (result == true && mounted) {
      await _refresh();
    }
  }

  Future<void> _deleteTransfer(TransferModel transfer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Supprimer le virement ?'),
          content: Text(
            'Le virement de ${transfer.formattedAmount} '
            'sera supprimé.\n\n'
            'Les soldes des comptes seront restaurés.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    try {
      await ref
          .read(transferProvider.notifier)
          .deleteTransfer(transfer.id);

      await ref.read(accountProvider.notifier).refresh();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Virement supprimé avec succès.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      final error = ref.read(transferProvider).error;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error ?? 'Impossible de supprimer le virement.',
          ),
        ),
      );
    }
  }

  List<TransferModel> _filteredTransfers(
    List<TransferModel> transfers,
  ) {
    final now = DateTime.now();

    return transfers.where((transfer) {
      // -------------------------
      // Recherche
      // -------------------------

      if (_searchQuery.isNotEmpty) {
        final description =
            transfer.description?.toLowerCase() ?? '';

        final source =
            transfer.sourceAccountName.toLowerCase();

        final destination =
            transfer.destinationAccountName.toLowerCase();

        final matchesSearch =
            description.contains(_searchQuery) ||
            source.contains(_searchQuery) ||
            destination.contains(_searchQuery);

        if (!matchesSearch) {
          return false;
        }
      }

      // -------------------------
      // Filtre période
      // -------------------------

      switch (_selectedPeriod) {
        case _TransferPeriod.all:
          return true;

        case _TransferPeriod.thisMonth:
          return transfer.date.year == now.year &&
              transfer.date.month == now.month;

        case _TransferPeriod.lastMonth:
          final lastMonth = DateTime(
            now.year,
            now.month - 1,
          );

          return transfer.date.year == lastMonth.year &&
              transfer.date.month == lastMonth.month;
      }
    }).toList();
  }

  String _periodLabel() {
    switch (_selectedPeriod) {
      case _TransferPeriod.all:
        return 'Toutes les périodes';

      case _TransferPeriod.thisMonth:
        return 'Ce mois-ci';

      case _TransferPeriod.lastMonth:
        return 'Mois précédent';
    }
  }

  void _showPeriodFilter() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Filtrer par période',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              RadioListTile<_TransferPeriod>(
                value: _TransferPeriod.all,
                groupValue: _selectedPeriod,
                title: const Text('Toutes les périodes'),
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    _selectedPeriod = value;
                  });

                  Navigator.of(context).pop();
                },
              ),
              RadioListTile<_TransferPeriod>(
                value: _TransferPeriod.thisMonth,
                groupValue: _selectedPeriod,
                title: const Text('Ce mois-ci'),
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    _selectedPeriod = value;
                  });

                  Navigator.of(context).pop();
                },
              ),
              RadioListTile<_TransferPeriod>(
                value: _TransferPeriod.lastMonth,
                groupValue: _selectedPeriod,
                title: const Text('Mois précédent'),
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    _selectedPeriod = value;
                  });

                  Navigator.of(context).pop();
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(transferProvider);

    final transfers = _filteredTransfers(state.transfers);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Virements',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: state.isLoading ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _buildBody(
        state,
        transfers,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createTransfer,
        icon: const Icon(Icons.swap_horiz_rounded),
        label: const Text('Nouveau virement'),
      ),
    );
  }

  Widget _buildBody(
    TransferState state,
    List<TransferModel> transfers,
  ) {
    if (state.isLoading && state.transfers.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state.error != null && state.transfers.isEmpty) {
      return _buildErrorState(state.error!);
    }

    if (state.transfers.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          16,
          16,
          16,
          100,
        ),
        children: [
          _buildSummary(
            transfers,
          ),

          const SizedBox(height: 16),

          _buildSearchAndFilter(),

          const SizedBox(height: 16),

          if (transfers.isEmpty)
            _buildNoResults()
          else
            ...transfers.map(
              (transfer) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Dismissible(
                  key: ValueKey(transfer.id),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) async {
                    await _deleteTransfer(transfer);
                    return false;
                  },
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .error,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.white,
                    ),
                  ),
                  child: _TransferCard(
                    transfer: transfer,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummary(List<TransferModel> transfers) {
    final theme = Theme.of(context);
    final totals = <String, double>{};
    for (final transfer in transfers) {
      final currency = transfer.currency;
      if (currency == null || currency.isEmpty || transfer.hasMixedCurrencies) continue;
      totals.update(currency, (total) => total + transfer.amount,
          ifAbsent: () => transfer.amount);
    }

    return Card(
      elevation: 0,
      color: theme.colorScheme.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Expanded(
              child: _SummaryItem(
                icon: Icons.swap_horiz_rounded,
                label: 'Virements',
                value: transfers.length.toString(),
              ),
            ),
            Container(
              width: 1,
              height: 45,
              color: theme.colorScheme.onPrimaryContainer
                  .withValues(alpha: 0.15),
            ),
            Expanded(
              child: _SummaryItem(
                icon: Icons.payments_outlined,
                label: 'Montant total',
                value: totals.isEmpty
                    ? '—'
                    : totals.entries.map((total) => formatMoney(total.value, total.key)).join('\n'),
                alignment: CrossAxisAlignment.end,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    final theme = Theme.of(context);

    return Column(
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Rechercher un compte ou un virement...',
            prefixIcon: const Icon(
              Icons.search_rounded,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    tooltip: 'Effacer',
                    onPressed: () {
                      _searchController.clear();
                    },
                    icon: const Icon(
                      Icons.clear_rounded,
                    ),
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            filled: true,
          ),
        ),

        const SizedBox(height: 10),

        Align(
          alignment: Alignment.centerLeft,
          child: FilterChip(
            selected:
                _selectedPeriod != _TransferPeriod.all,
            label: Text(_periodLabel()),
            avatar: const Icon(
              Icons.calendar_month_outlined,
              size: 18,
            ),
            onSelected: (_) {
              _showPeriodFilter();
            },
            side: BorderSide(
              color: theme.colorScheme.outlineVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoResults() {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 60,
        horizontal: 24,
      ),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 58,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucun résultat',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Aucun virement ne correspond à ta recherche '
            'ou à ton filtre.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: 24,
        ),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.22,
          ),
          Icon(
            Icons.swap_horiz_rounded,
            size: 72,
            color: Theme.of(context)
                .colorScheme
                .primary
                .withValues(alpha: 0.35),
          ),
          const SizedBox(height: 20),
          const Text(
            'Aucun virement',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Les virements entre tes comptes apparaîtront ici.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context)
                  .colorScheme
                  .onSurfaceVariant,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 28),
          Center(
            child: FilledButton.icon(
              onPressed: _createTransfer,
              icon: const Icon(
                Icons.swap_horiz_rounded,
              ),
              label: const Text(
                'Effectuer un virement',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 100),
          Icon(
            Icons.error_outline_rounded,
            size: 64,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 20),
          const Text(
            'Impossible de charger les virements',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            error,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context)
                  .colorScheme
                  .onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: FilledButton.icon(
              onPressed: _refresh,
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label: const Text('Réessayer'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final CrossAxisAlignment alignment;

  const _SummaryItem({
    required this.icon,
    required this.label,
    required this.value,
    this.alignment = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: alignment,
      children: [
        Icon(
          icon,
          size: 22,
          color: theme.colorScheme.onPrimaryContainer,
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onPrimaryContainer
                .withValues(alpha: 0.75),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
      ],
    );
  }
}

class _TransferCard extends StatelessWidget {
  final TransferModel transfer;

  const _TransferCard({
    required this.transfer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.swap_horiz_rounded,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    transfer.description?.trim().isNotEmpty == true
                        ? transfer.description!
                        : 'Virement',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 2,
                  child: Text(
                    transfer.formattedAmount,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme
                    .colorScheme
                    .surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _AccountColumn(
                      label: 'Source',
                      name: transfer.sourceAccountName,
                      icon: Icons.account_balance_outlined,
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: theme.colorScheme.primary,
                    ),
                  ),

                  Expanded(
                    child: _AccountColumn(
                      label: 'Destination',
                      name: transfer.destinationAccountName,
                      icon: Icons
                          .account_balance_wallet_outlined,
                      alignment:
                          CrossAxisAlignment.end,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: theme
                      .colorScheme
                      .onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  transfer.formattedDate,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme
                        .colorScheme
                        .onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountColumn extends StatelessWidget {
  final String label;
  final String name;
  final IconData icon;
  final CrossAxisAlignment alignment;

  const _AccountColumn({
    required this.label,
    required this.name,
    required this.icon,
    this.alignment = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment:
              alignment == CrossAxisAlignment.end
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 17,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign:
                    alignment == CrossAxisAlignment.end
                        ? TextAlign.end
                        : TextAlign.start,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
