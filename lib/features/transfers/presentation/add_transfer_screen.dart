import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/money_format.dart';
import '../../accounts/data/account_repository.dart';
import '../../accounts/models/account.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/transfer_provider.dart';

class AddTransferScreen
    extends ConsumerStatefulWidget {
  const AddTransferScreen({
    super.key,
  });

  @override
  ConsumerState<AddTransferScreen> createState() =>
      _AddTransferScreenState();
}

class _AddTransferScreenState
    extends ConsumerState<AddTransferScreen> {
  final _formKey =
      GlobalKey<FormState>();

  final _amountController =
      TextEditingController();

  final _descriptionController =
      TextEditingController();

  late final AccountRepository
      _accountRepository;

  List<AccountModel> _accounts = [];

  AccountModel? _sourceAccount;
  AccountModel? _destinationAccount;

  DateTime _selectedDate =
      DateTime.now();

  bool _isLoading = true;
  bool _isSaving = false;

  String? _error;

  @override
  void initState() {
    super.initState();

    _amountController.addListener(
      _onAmountChanged,
    );

    _accountRepository =
        AccountRepository(
      apiClient:
          ref.read(apiClientProvider),
    );

    _loadAccounts();
  }

  void _onAmountChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();

    _amountController.removeListener(
      _onAmountChanged,
    );

    super.dispose();
  }

  Future<void> _loadAccounts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final accounts =
          await _accountRepository
              .getAccounts();

      final activeAccounts = accounts
          .where(
            (account) =>
                account.isActive,
          )
          .toList();

      if (!mounted) return;

      setState(() {
        _accounts = activeAccounts;

        final source = activeAccounts.firstOrNull;
        _sourceAccount = source;
        _destinationAccount = activeAccounts
            .where((account) =>
                account.id != source?.id && account.currency == source?.currency)
            .firstOrNull;

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error =
            _getErrorMessage(e);
      });
    }
  }

  Future<void> _selectDate() async {
    final date =
        await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale(
        'fr',
        'CA',
      ),
    );

    if (date == null) return;

    setState(() {
      _selectedDate =
          DateTime(
        date.year,
        date.month,
        date.day,
        _selectedDate.hour,
        _selectedDate.minute,
      );
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!
        .validate()) {
      return;
    }

    if (_sourceAccount == null) {
      _showError(
        'Veuillez sélectionner le compte source.',
      );
      return;
    }

    if (_destinationAccount == null) {
      _showError(
        'Veuillez sélectionner le compte destination.',
      );
      return;
    }

    if (_sourceAccount!.id ==
        _destinationAccount!.id) {
      _showError(
        'Les comptes source et destination doivent être différents.',
      );
      return;
    }

    if (_sourceAccount!.currency !=
        _destinationAccount!.currency) {
      _showError(
        'Les deux comptes doivent utiliser la même devise.',
      );
      return;
    }

    final amount =
        double.tryParse(
      _amountController.text
          .trim()
          .replaceAll(',', '.'),
    );

    if (amount == null ||
        amount <= 0) {
      _showError(
        'Veuillez saisir un montant valide.',
      );
      return;
    }

    /* if (_sourceAccount!.type !=
            'CREDIT_CARD' &&
        amount >
            _sourceAccount!.balance) {
      _showError(
        'Le solde du compte source est insuffisant.',
      );
      return;
    } */
    if (amount > _sourceAccount!.balance) {
      _showError(
        'Le solde du compte source est insuffisant.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ref
          .read(
            transferProvider.notifier,
          )
          .createTransfer(
            amount: amount,
            sourceAccountId:
                _sourceAccount!.id,
            destinationAccountId:
                _destinationAccount!.id,
            description:
                _descriptionController
                        .text
                        .trim()
                        .isEmpty
                    ? null
                    : _descriptionController
                        .text
                        .trim(),
            date: _selectedDate,
          );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Virement effectué avec succès.',
          ),
        ),
      );

      context.pop(true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showError(
        _getErrorMessage(e),
      );
    }
  }

  String _getErrorMessage(
    Object error,
  ) {
    if (error is DioException) {
      final data =
          error.response?.data;

      if (data is Map<String, dynamic> &&
          data['message'] != null) {
        final message =
            data['message'];

        if (message is List) {
          return message.join('\n');
        }

        return message.toString();
      }

      if (error.response?.statusCode ==
          401) {
        return 'Session expirée.';
      }

      return 'Impossible d\'effectuer le virement.';
    }

    return 'Une erreur est survenue.';
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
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

  IconData _getAccountIcon(
    String type,
  ) {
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

  @override
  Widget build(
    BuildContext context,
  ) {
    final theme =
        Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Effectuer un virement',
        ),
      ),
      body: _isLoading
          ? const Center(
              child:
                  CircularProgressIndicator(),
            )
          : _error != null
              ? _buildErrorState()
              : _buildForm(theme),
      bottomNavigationBar:
          _isLoading || _error != null
              ? null
              : SafeArea(
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      16,
                    ),
                    child: FilledButton(
                      onPressed:
                          _isSaving
                              ? null
                              : _submit,
                      style:
                          FilledButton.styleFrom(
                        minimumSize:
                            const Size.fromHeight(
                          54,
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child:
                                  CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Effectuer le virement',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight:
                                    FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(24),
        child: Column(
          mainAxisSize:
              MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 52,
            ),
            const SizedBox(
              height: 16,
            ),
            Text(
              _error!,
              textAlign:
                  TextAlign.center,
            ),
            const SizedBox(
              height: 20,
            ),
            FilledButton.icon(
              onPressed:
                  _loadAccounts,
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

  Widget _buildForm(
    ThemeData theme,
  ) {
    final currency = _sourceAccount?.currency;
    return Form(
      key: _formKey,
      child: ListView(
        padding:
            const EdgeInsets.all(16),
        children: [
          _buildTransferHeader(theme),

          const SizedBox(
            height: 24,
          ),

          _buildSourceDropdown(),

          const SizedBox(
            height: 16,
          ),

          _buildSwapButton(),

          const SizedBox(
            height: 16,
          ),

          _buildDestinationDropdown(),

          const SizedBox(
            height: 24,
          ),

          TextFormField(
            controller:
                _amountController,
            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration:
                InputDecoration(
              labelText: currency == null
                  ? 'Montant'
                  : 'Montant (${currencyLabel(currency)})',
              hintText: '0,00',
              prefixIcon:
                  const Icon(
                Icons.swap_horiz_rounded,
              ),
              border:
                  OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
              ),
            ),
            validator: (value) {
              if (value == null ||
                  value.trim().isEmpty) {
                return 'Le montant est obligatoire.';
              }

              final amount =
                  double.tryParse(
                value.trim()
                    .replaceAll(
                      ',',
                      '.',
                    ),
              );

              if (amount == null ||
                  amount <= 0) {
                return 'Saisissez un montant valide.';
              }

              return null;
            },
          ),

          const SizedBox(
            height: 16,
          ),

          InkWell(
            onTap: _selectDate,
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            child: InputDecorator(
              decoration:
                  InputDecoration(
                labelText: 'Date',
                prefixIcon:
                    const Icon(
                  Icons
                      .calendar_today_outlined,
                ),
                border:
                    OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
              ),
              child: Text(
                _formatDate(
                  _selectedDate,
                ),
              ),
            ),
          ),

          const SizedBox(
            height: 16,
          ),

          TextFormField(
            controller:
                _descriptionController,
            maxLines: 3,
            textCapitalization:
                TextCapitalization
                    .sentences,
            decoration:
                InputDecoration(
              labelText:
                  'Description',
              hintText:
                  'Ex. Épargne mensuelle',
              prefixIcon:
                  const Padding(
                padding:
                    EdgeInsets.only(
                  bottom: 45,
                ),
                child: Icon(
                  Icons.notes_rounded,
                ),
              ),
              border:
                  OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
              ),
            ),
          ),

          const SizedBox(
            height: 24,
          ),

          _buildSummary(theme),

          const SizedBox(
            height: 100,
          ),
        ],
      ),
    );
  }

  Widget _buildTransferHeader(
    ThemeData theme,
  ) {
    return Container(
      padding:
          const EdgeInsets.all(20),
      decoration:
          BoxDecoration(
        color: theme
            .colorScheme
            .primaryContainer,
        borderRadius:
            BorderRadius.circular(
          20,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            child: const Icon(
              Icons.swap_horiz_rounded,
              size: 28,
            ),
          ),
          const SizedBox(
            width: 16,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  'Virement entre comptes',
                  style: theme
                      .textTheme
                      .titleLarge
                      ?.copyWith(
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  'Déplacez de l’argent d’un compte vers un autre.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSourceDropdown() {
    return DropdownButtonFormField<
        AccountModel>(
      value: _sourceAccount,
      isExpanded: true,
      decoration:
          InputDecoration(
        labelText:
            'Compte source',
        prefixIcon:
            Icon(
          _sourceAccount == null
              ? Icons
                  .account_balance_outlined
              : _getAccountIcon(
                  _sourceAccount!
                      .type,
                ),
        ),
        border:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            14,
          ),
        ),
      ),
      items:
          _accounts.map(
        (account) {
          return DropdownMenuItem<
              AccountModel>(
            value: account,
            child: Row(
              children: [
                Icon(
                  _getAccountIcon(
                    account.type,
                  ),
                  size: 22,
                ),
                const SizedBox(
                  width: 12,
                ),
                Expanded(
                  child: Text(
                    account.name,
                    overflow:
                        TextOverflow
                            .ellipsis,
                  ),
                ),
                const SizedBox(
                  width: 8,
                ),
                Text(
                  account
                      .formattedBalance,
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        },
      ).toList(),
      onChanged:
          (account) {
        setState(() {
          _sourceAccount =
              account;

          if (_destinationAccount?.id == account?.id ||
              _destinationAccount?.currency != account?.currency) {
            _destinationAccount =
                null;
          }
        });
      },
      validator: (value) {
        if (value == null) {
          return 'Sélectionnez un compte source.';
        }

        return null;
      },
    );
  }

  Widget _buildDestinationDropdown() {
    final destinations =
        _accounts.where(
      (account) =>
          account.id != _sourceAccount?.id &&
          account.currency == _sourceAccount?.currency,
    ).toList();

    return DropdownButtonFormField<
        AccountModel>(
      value:
          destinations.any(
        (account) =>
            account.id ==
            _destinationAccount
                ?.id,
      )
              ? _destinationAccount
              : null,
      isExpanded: true,
      decoration:
          InputDecoration(
        labelText:
            'Compte destination',
        prefixIcon:
            Icon(
          _destinationAccount ==
                  null
              ? Icons
                  .account_balance_outlined
              : _getAccountIcon(
                  _destinationAccount!
                      .type,
                ),
        ),
        border:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            14,
          ),
        ),
      ),
      items:
          destinations.map(
        (account) {
          return DropdownMenuItem<
              AccountModel>(
            value: account,
            child: Row(
              children: [
                Icon(
                  _getAccountIcon(
                    account.type,
                  ),
                  size: 22,
                ),
                const SizedBox(
                  width: 12,
                ),
                Expanded(
                  child: Text(
                    account.name,
                    overflow:
                        TextOverflow
                            .ellipsis,
                  ),
                ),
                const SizedBox(
                  width: 8,
                ),
                Text(
                  account
                      .formattedBalance,
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        },
      ).toList(),
      onChanged:
          (account) {
        setState(() {
          _destinationAccount =
              account;
        });
      },
      validator: (value) {
        if (value == null) {
          return destinations.isEmpty
              ? 'Aucun autre compte dans cette devise.'
              : 'Sélectionnez un compte destination.';
        }

        return null;
      },
    );
  }

  Widget _buildSwapButton() {
    return Center(
      child: IconButton.filledTonal(
        tooltip:
            'Inverser les comptes',
        onPressed:
            _sourceAccount == null ||
                    _destinationAccount ==
                        null
                ? null
                : () {
                    setState(() {
                      final temp =
                          _sourceAccount;

                      _sourceAccount =
                          _destinationAccount;

                      _destinationAccount =
                          temp;
                    });
                  },
        icon: const Icon(
          Icons.swap_vert_rounded,
        ),
      ),
    );
  }

  Widget _buildSummary(
    ThemeData theme,
  ) {
    final amount =
        double.tryParse(
              _amountController.text
                  .trim()
                  .replaceAll(
                    ',',
                    '.',
                  ),
            ) ??
            0;

    return Container(
      padding:
          const EdgeInsets.all(16),
      decoration:
          BoxDecoration(
        color: theme
            .colorScheme
            .surfaceContainerHighest,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons
                    .arrow_forward_rounded,
              ),
              const SizedBox(
                width: 12,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      _sourceAccount
                              ?.name ??
                          'Compte source',
                    ),
                    const SizedBox(
                      height: 2,
                    ),
                    Text(
                      _destinationAccount
                              ?.name ??
                          'Compte destination',
                      style: theme
                          .textTheme
                          .bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                formatMoney(amount, _sourceAccount?.currency),
                style: theme
                    .textTheme
                    .titleMedium
                    ?.copyWith(
                  fontWeight:
                      FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
