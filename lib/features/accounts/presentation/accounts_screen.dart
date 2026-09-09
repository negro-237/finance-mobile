import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/account.dart';
import '../providers/account_provider.dart';

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({
    super.key,
  });

  @override
  ConsumerState<AccountsScreen> createState() =>
      _AccountsScreenState();
}

class _AccountsScreenState
    extends ConsumerState<AccountsScreen> {
  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref
          .read(accountProvider.notifier)
          .loadAccounts();
    });
  }

  Future<void> _refresh() async {
    await ref
        .read(accountProvider.notifier)
        .refresh();
  }

  Future<void> _addAccount() async {
    final result =
        await context.push('/accounts/add');

    if (!mounted) return;

    if (result == true) {
      await _refresh();
    }
  }

  Future<void> _editAccount(
    AccountModel account,
  ) async {
    final result = await context.push(
      '/accounts/${account.id}/edit',
      extra: account,
    );

    if (!mounted) return;

    if (result == true) {
      await _refresh();
    }
  }

  Future<void> _deleteAccount(
    AccountModel account,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Supprimer le compte ?',
          ),
          content: Text(
            'Le compte « ${account.name} » sera supprimé.\n\n'
            'Attention : les transactions associées '
            'à ce compte seront également supprimées.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await ref
          .read(accountProvider.notifier)
          .deleteAccount(account.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Compte supprimé avec succès.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      final state = ref.read(accountProvider);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            state.error ??
                'Impossible de supprimer le compte.',
          ),
        ),
      );
    }
  }

  String _formatBalance(
    double balance,
    String currency,
  ) {
    return '${balance.toStringAsFixed(2)} $currency';
  }

  IconData _getAccountIcon(String type) {
    switch (type) {
      case 'CREDIT_CARD':
        return Icons.credit_card_rounded;
      case 'SAVINGS':
        return Icons.savings_rounded;
      case 'CASH':
        return Icons.payments_rounded;
      case 'BANK':
      default:
        return Icons.account_balance_rounded;
    }
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'BANK':
        return 'Compte bancaire';
      case 'SAVINGS':
        return 'Compte épargne';
      case 'CASH':
        return 'Espèces';
      case 'CREDIT_CARD':
        return 'Carte de crédit';
      default:
        return type;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(accountProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes comptes'),
        actions: [
          IconButton(
            onPressed: state.isLoading
                ? null
                : _refresh,
            tooltip: 'Actualiser',
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _buildBody(
          context,
          state,
          theme,
        ),
      ),
      floatingActionButton:
          FloatingActionButton.extended(
        onPressed: _addAccount,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AccountState state,
    ThemeData theme,
  ) {
    if (state.isLoading &&
        state.accounts.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state.error != null &&
        state.accounts.isEmpty) {
      return ListView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 56,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    state.error!,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _refresh,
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
          ),
        ],
      );
    }

    if (state.accounts.isEmpty) {
      return _buildEmptyState(theme);
    }

    return ListView(
      physics:
          const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        16,
        16,
        16,
        120,
      ),
      children: [
        _buildSummaryCard(
          state,
          theme,
        ),

        const SizedBox(height: 24),

        Row(
          children: [
            Text(
              'Comptes',
              style: theme.textTheme.titleLarge
                  ?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            Text(
              '${state.activeAccountsCount} actif(s)',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),

        const SizedBox(height: 12),

        ...state.accounts.map(
          (account) => Padding(
            padding:
                const EdgeInsets.only(bottom: 12),
            child: _buildAccountCard(
              account,
              theme,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    AccountState state,
    ThemeData theme,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    theme.colorScheme.primary,
                foregroundColor:
                    theme.colorScheme.onPrimary,
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Solde total',
                style: theme.textTheme.titleMedium
                    ?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Text(
            _formatBalance(
              state.totalBalance,
              'CAD',
            ),
            style: theme.textTheme.headlineMedium
                ?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Tous vos comptes actifs',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(
    AccountModel account,
    ThemeData theme,
  ) {
    return Card(
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _editAccount(account),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 25,
                child: Icon(
                  _getAccountIcon(account.type),
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            account.name,
                            style: theme
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                              fontWeight:
                                  FontWeight.w600,
                            ),
                            overflow:
                                TextOverflow.ellipsis,
                          ),
                        ),

                        if (!account.isActive)
                          Container(
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(
                                20,
                              ),
                            ),
                            child: const Text(
                              'Inactif',
                              style: TextStyle(
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    Text(
                      _getTypeLabel(account.type),
                      style:
                          theme.textTheme.bodySmall,
                    ),

                    if (account.description !=
                            null &&
                        account.description!
                            .isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        account.description!,
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style: theme
                            .textTheme
                            .bodySmall,
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Column(
                crossAxisAlignment:
                    CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatBalance(
                      account.balance,
                      account.currency,
                    ),
                    style: theme
                        .textTheme
                        .titleMedium
                        ?.copyWith(
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 4),

                  PopupMenuButton<String>(
                    tooltip: 'Actions',
                    onSelected: (value) {
                      if (value == 'edit') {
                        _editAccount(account);
                      }

                      if (value == 'delete') {
                        _deleteAccount(account);
                      }
                    },
                    itemBuilder: (context) {
                      return const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(
                                Icons.edit_outlined,
                              ),
                              SizedBox(width: 12),
                              Text('Modifier'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_outline,
                              ),
                              SizedBox(width: 12),
                              Text('Supprimer'),
                            ],
                          ),
                        ),
                      ];
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    ThemeData theme,
  ) {
    return ListView(
      physics:
          const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 100),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 72,
                  color: theme
                      .colorScheme
                      .primary,
                ),
                const SizedBox(height: 20),
                Text(
                  'Aucun compte',
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Ajoutez votre premier compte '
                  'pour commencer à suivre vos finances.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _addAccount,
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Ajouter un compte',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}