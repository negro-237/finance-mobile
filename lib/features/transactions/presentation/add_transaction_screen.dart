import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatting/money_format.dart';
import '../../accounts/data/account_repository.dart';
import '../../accounts/models/account.dart';
import '../../auth/providers/auth_provider.dart';
import '../../categories/data/category_repository.dart';
import '../../categories/models/category.dart';
import '../../categories/presentation/category_form_screen.dart';
import '../providers/transaction_provider.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({
    super.key,
    this.initialType = 'EXPENSE',
  });

  final String initialType;

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState
    extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();

  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  late final AccountRepository _accountRepository;
  late final CategoryRepository _categoryRepository;

  List<AccountModel> _accounts = [];
  List<CategoryModel> _categories = [];

  AccountModel? _selectedAccount;
  CategoryModel? _selectedCategory;

  late String _transactionType;

  DateTime _selectedDate = DateTime.now();

  bool _isLoadingData = true;
  bool _isSaving = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _transactionType = widget.initialType;

    final apiClient =
        ref.read(apiClientProvider);

    _accountRepository =
        AccountRepository(
      apiClient: apiClient,
    );

    _categoryRepository =
        CategoryRepository(
      apiClient: apiClient,
    );

    _amountController.addListener(_onAmountChanged);

    _loadFormData();
  }

  void _onAmountChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _amountController.removeListener(
      _onAmountChanged,
    );

    _amountController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  Future<void> _loadFormData() async {
    setState(() {
      _isLoadingData = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _accountRepository.getAccounts(),
        _categoryRepository.getCategories(),
      ]);

      final accounts =
          results[0] as List<AccountModel>;

      final categories =
          results[1] as List<CategoryModel>;

      final activeAccounts = accounts
          .where(
            (account) => account.isActive,
          )
          .toList();

      final activeCategories = categories
          .where(
            (category) => category.isActive,
          )
          .toList();

      if (!mounted) return;
      setState(() {
        _accounts = activeAccounts;
        _categories = activeCategories;

        _selectedAccount = activeAccounts.firstOrNull;

        _updateCategorySelection(activeCategories, _transactionType);

        _isLoadingData = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingData = false;
        _error = _getErrorMessage(e);
      });
    }
  }

  void _updateCategorySelection(
    List<CategoryModel> categories,
    String type,
  ) {
    final filteredCategories = categories
        .where(
          (category) => category.type == type,
        )
        .toList();

    if (filteredCategories.isEmpty) {
      _selectedCategory = null;
      return;
    }

    // Si la catégorie actuellement sélectionnée
    // correspond toujours au type, on la conserve.
    final current = _selectedCategory;

    if (current != null &&
        current.type == type &&
        filteredCategories.any(
          (category) =>
              category.id == current.id,
        )) {
      return;
    }

    _selectedCategory =
        filteredCategories.first;
  }

  List<CategoryModel> get _filteredCategories {
    return _categories
        .where(
          (category) =>
              category.type == _transactionType &&
              category.isActive,
        )
        .toList();
  }

  Future<void> _createCategory() async {
    FocusScope.of(context).unfocus();
    final category = await Navigator.of(context).push<CategoryModel>(
      MaterialPageRoute<CategoryModel>(
        builder: (_) => CategoryFormScreen(transactionType: _transactionType),
      ),
    );
    if (!mounted || category == null) return;

    setState(() {
      _categories = [
        ..._categories.where((item) => item.id != category.id),
        category,
      ];
      _selectedCategory = category;
    });
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date == null || !mounted) {
      return;
    }

    setState(() {
      _selectedDate = DateTime(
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

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedAccount == null) {
      _showError(
        'Veuillez sélectionner un compte.',
      );
      return;
    }

    if (_selectedCategory == null) {
      _showError(
        'Veuillez sélectionner une catégorie.',
      );
      return;
    }

    final amount = double.tryParse(
      _amountController.text
          .trim()
          .replaceAll(',', '.'),
    );

    if (amount == null || amount <= 0) {
      _showError(
        'Veuillez saisir un montant valide.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ref
          .read(transactionProvider.notifier)
          .createTransaction(
            amount: amount,
            type: _transactionType,
            description:
                _descriptionController.text
                        .trim()
                        .isEmpty
                    ? null
                    : _descriptionController.text
                        .trim(),
            date: _selectedDate,
            account: _selectedAccount!,
            categoryId:
                _selectedCategory!.id,
          );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Transaction ajoutée avec succès.',
          ),
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isSaving = false;
      });

      _showError(
        _getErrorMessage(e),
      );
    }
  }

  void _showError(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  String _getErrorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map<String, dynamic> &&
          data['message'] != null) {
        final message = data['message'];

        if (message is List) {
          return message.join('\n');
        }

        return message.toString();
      }

      if (error.response?.statusCode == 401) {
        return 'Session expirée.';
      }

      if (error.response?.statusCode == 400) {
        return 'Les données envoyées sont invalides.';
      }

      return 'Impossible d\'ajouter la transaction.';
    }

    return 'Une erreur est survenue.';
  }

  String _formatDate(DateTime date) {
    final day =
        date.day.toString().padLeft(2, '0');

    final month =
        date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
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

  IconData _getCategoryIcon(String? icon) {
    switch (icon) {
      case 'ShoppingBag':
        return Icons.shopping_bag_outlined;

      case 'Gamepad2':
        return Icons.sports_esports_outlined;

      case 'House':
        return Icons.home_outlined;

      case 'Car':
        return Icons.directions_car_outlined;

      case 'Utensils':
        return Icons.restaurant_outlined;

      case 'Wallet':
        return Icons.account_balance_wallet_outlined;

      default:
        return Icons.category_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ajouter une transaction',
        ),
      ),

      body: _isLoadingData
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _error != null
              ? _buildErrorState()
              : _buildForm(theme),

      bottomNavigationBar:
          _isLoadingData || _error != null
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      16,
                    ),
                    child: FilledButton(
                      onPressed:
                          _isSaving ? null : _submit,
                      style: FilledButton.styleFrom(
                        minimumSize:
                            const Size.fromHeight(54),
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
                              'Enregistrer',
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
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 52,
            ),

            const SizedBox(height: 16),

            Text(
              _error!,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: _loadFormData,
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

  Widget _buildForm(ThemeData theme) {
    final currency = _selectedAccount?.currency;
    final amountLabel = currency == null
        ? 'Montant'
        : 'Montant (${currencyLabel(currency)})';
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildTypeSelector(theme),

          const SizedBox(height: 24),

          _buildAccountDropdown(),

          const SizedBox(height: 16),

          TextFormField(
            controller: _amountController,
            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: InputDecoration(
              labelText: amountLabel,
              hintText: '0,00',
              prefixIcon: const Icon(
                Icons.payments_outlined,
              ),
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(14),
              ),
            ),
            validator: (value) {
              if (value == null ||
                  value.trim().isEmpty) {
                return 'Le montant est obligatoire.';
              }

              final amount = double.tryParse(
                value
                    .trim()
                    .replaceAll(',', '.'),
              );

              if (amount == null ||
                  amount <= 0) {
                return 'Saisissez un montant valide.';
              }

              return null;
            },
          ),

          const SizedBox(height: 16),

          _buildCategoryDropdown(),

          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _isSaving ? null : _createCategory,
              icon: const Icon(Icons.add),
              label: const Text('Créer une catégorie'),
            ),
          ),

          const SizedBox(height: 16),

          InkWell(
            onTap: _selectDate,
            borderRadius:
                BorderRadius.circular(14),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Date',
                prefixIcon: const Icon(
                  Icons.calendar_today_outlined,
                ),
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _formatDate(_selectedDate),
              ),
            ),
          ),

          const SizedBox(height: 16),

          TextFormField(
            controller:
                _descriptionController,
            maxLines: 3,
            textCapitalization:
                TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Description',
              hintText:
                  'Ex. Courses alimentaires',
              prefixIcon: const Padding(
                padding: EdgeInsets.only(
                  bottom: 45,
                ),
                child: Icon(
                  Icons.notes_rounded,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(14),
              ),
            ),
          ),

          const SizedBox(height: 24),

          _buildSummary(theme),

          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildTypeSelector(
    ThemeData theme,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          'Type de transaction',
          style: theme.textTheme.titleMedium
              ?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 12),

        SegmentedButton<String>(
          segments: const [
            ButtonSegment<String>(
              value: 'EXPENSE',
              icon: Icon(
                Icons.arrow_upward_rounded,
              ),
              label: Text('Dépense'),
            ),
            ButtonSegment<String>(
              value: 'INCOME',
              icon: Icon(
                Icons.arrow_downward_rounded,
              ),
              label: Text('Revenu'),
            ),
          ],
          selected: {
            _transactionType,
          },
          onSelectionChanged:
              (Set<String> selection) {
            final type = selection.first;

            setState(() {
              _transactionType = type;

              _updateCategorySelection(
                _categories,
                type,
              );
            });
          },
        ),
      ],
    );
  }

  Widget _buildAccountDropdown() {
    return DropdownButtonFormField<
        AccountModel>(
      initialValue: _selectedAccount,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Compte',
        prefixIcon: Icon(
          _selectedAccount == null
              ? Icons.account_balance_outlined
              : _getAccountIcon(
                  _selectedAccount!.type,
                ),
        ),
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
        ),
      ),
      items: _accounts.map((account) {
        return DropdownMenuItem<AccountModel>(
          value: account,
          child: Row(
            children: [
              Icon(
                _getAccountIcon(account.type),
                size: 22,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  account.name,
                  overflow:
                      TextOverflow.ellipsis,
                ),
              ),

              const SizedBox(width: 8),

              Text(
                account.formattedBalance,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: (account) {
        setState(() {
          _selectedAccount = account;
        });
      },
      validator: (value) {
        if (value == null) {
          return 'Sélectionnez un compte.';
        }

        return null;
      },
    );
  }

  Widget _buildCategoryDropdown() {
    final categories =
        _filteredCategories;

    return DropdownButtonFormField<
        CategoryModel>(
      initialValue: _selectedCategory,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Catégorie',
        prefixIcon: Icon(
          _selectedCategory == null
              ? Icons.category_outlined
              : _getCategoryIcon(
                  _selectedCategory!.icon,
                ),
        ),
        border: OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(14),
        ),
      ),
      items: categories.map((category) {
        return DropdownMenuItem<
            CategoryModel>(
          value: category,
          child: Row(
            children: [
              Icon(
                _getCategoryIcon(
                  category.icon,
                ),
                size: 22,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  category.name,
                  overflow:
                      TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: categories.isEmpty
          ? null
          : (category) {
              setState(() {
                _selectedCategory =
                    category;
              });
            },
      validator: (value) {
        if (value == null) {
          return 'Sélectionnez une catégorie.';
        }

        return null;
      },
    );
  }

  Widget _buildSummary(
    ThemeData theme,
  ) {
    final amount = double.tryParse(
          _amountController.text
              .trim()
              .replaceAll(',', '.'),
        ) ??
        0;

    final isIncome =
        _transactionType == 'INCOME';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme
            .surfaceContainerHighest,
        borderRadius:
            BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            isIncome
                ? Icons.arrow_downward_rounded
                : Icons.arrow_upward_rounded,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  isIncome
                      ? 'Revenu'
                      : 'Dépense',
                  style: theme
                      .textTheme
                      .bodyMedium,
                ),

                const SizedBox(height: 4),

                Text(
                  formatMoney(amount, _selectedAccount?.currency),
                  style: theme
                      .textTheme
                      .titleLarge
                      ?.copyWith(
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
