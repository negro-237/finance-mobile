import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/money_format.dart';
import '../../accounts/providers/account_provider.dart';
import '../../categories/models/category.dart';
import '../../categories/providers/category_provider.dart';
import '../models/budget.dart';
import '../providers/budget_provider.dart';

class BudgetFormScreen extends ConsumerStatefulWidget {
  final BudgetModel? budget;
  final int? budgetId;

  const BudgetFormScreen({
    super.key,
    this.budget,
    this.budgetId,
  });

  bool get isEditing => budget != null;

  @override
  ConsumerState<BudgetFormScreen> createState() =>
      _BudgetFormScreenState();
}

class _BudgetFormScreenState
    extends ConsumerState<BudgetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  List<CategoryModel> _categories = [];
  CategoryModel? _selectedCategory;

  late int _selectedMonth;
  late int _selectedYear;

  bool _isLoadingCategories = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();

    _selectedMonth =
        widget.budget?.month ?? now.month;

    _selectedYear =
        widget.budget?.year ?? now.year;

    _amountController.text =
        widget.budget != null
            ? widget.budget!.budget
                .toStringAsFixed(2)
            : '';

    WidgetsBinding.instance
        .addPostFrameCallback((_) {
      _loadCategories();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isLoadingCategories = true;
      _error = null;
    });

    try {
      final repository =
          ref.read(categoryRepositoryProvider);

      final categories =
          await repository.getCategories();

      final expenseCategories =
          categories
              .where(
                (category) =>
                    category.type == 'EXPENSE',
              )
              .toList();

      CategoryModel? selected;

      if (widget.budget != null) {
        for (final category
            in expenseCategories) {
          if (category.id ==
              widget.budget!.categoryId) {
            selected = category;
            break;
          }
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _categories = expenseCategories;
        _selectedCategory = selected;
        _isLoadingCategories = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoadingCategories = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCategory == null) {
      _showError(
        'Veuillez sélectionner une catégorie.',
      );
      return;
    }

    final amount =
        double.tryParse(
      _amountController.text
          .trim()
          .replaceAll(',', '.'),
    );

    if (amount == null || amount <= 0) {
      _showError(
        'Le montant doit être supérieur à 0.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final notifier =
          ref.read(budgetProvider.notifier);

      if (widget.isEditing) {
        final result =
            await notifier.updateBudget(
          id: widget.budget!.id,
          amount: amount,
          month: _selectedMonth,
          year: _selectedYear,
        );

        if (!mounted) {
          return;
        }

        if (result == null) {
          _showErrorFromProvider();
          return;
        }

        ScaffoldMessenger.of(context)
            .showSnackBar(
          const SnackBar(
            content: Text(
              'Budget modifié avec succès.',
            ),
          ),
        );

        context.pop(true);
      } else {
        final result =
            await notifier.createBudget(
          categoryId:
              _selectedCategory!.id,
          amount: amount,
          month: _selectedMonth,
          year: _selectedYear,
        );

        if (!mounted) {
          return;
        }

        if (result == null) {
          _showErrorFromProvider();
          return;
        }

        ScaffoldMessenger.of(context)
            .showSnackBar(
          const SnackBar(
            content: Text(
              'Budget créé avec succès.',
            ),
          ),
        );

        context.pop(true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showErrorFromProvider() {
    final error =
        ref.read(budgetProvider).error;

    _showError(
      error ??
          'Une erreur est survenue.',
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  String _monthName(int month) {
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

    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.isEditing;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing
              ? 'Modifier le budget'
              : 'Nouveau budget',
        ),
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final currency = ref.watch(accountProvider.select((state) => state.budgetCurrency));
    if (_isLoadingCategories) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                'Impossible de charger les catégories.',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _loadCategories,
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

    if (_categories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.category_outlined,
                size: 52,
              ),
              const SizedBox(height: 16),
              Text(
                'Aucune catégorie de dépense',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Créez d’abord une catégorie de type dépense avant de créer un budget.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildCategoryField(),

            const SizedBox(height: 20),

            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: currency == null
                    ? 'Montant du budget'
                    : 'Montant du budget (${currencyLabel(currency)})',
                hintText: 'Ex. 500.00',
                prefixIcon: const Icon(Icons.payments_outlined),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Le montant est obligatoire.';
                }

                final amount =
                    double.tryParse(
                  value
                      .trim()
                      .replaceAll(',', '.'),
                );

                if (amount == null) {
                  return 'Montant invalide.';
                }

                if (amount <= 0) {
                  return 'Le montant doit être supérieur à 0.';
                }

                return null;
              },
            ),

            const SizedBox(height: 20),

            _buildMonthField(),

            const SizedBox(height: 20),

            _buildYearField(),

            const SizedBox(height: 32),

            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed:
                    _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child:
                            CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.save_outlined,
                      ),
                label: Text(
                  _isSaving
                      ? 'Enregistrement...'
                      : widget.isEditing
                          ? 'Modifier le budget'
                          : 'Créer le budget',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryField() {
    return DropdownButtonFormField<CategoryModel>(
      value: _selectedCategory,
      decoration: const InputDecoration(
        labelText: 'Catégorie',
        prefixIcon: Icon(
          Icons.category_outlined,
        ),
        border: OutlineInputBorder(),
      ),
      items: _categories.map((category) {
        return DropdownMenuItem<CategoryModel>(
          value: category,
          child: Text(category.name),
        );
      }).toList(),
      onChanged: _isSaving
          ? null
          : (category) {
              setState(() {
                _selectedCategory =
                    category;
              });
            },
      validator: (value) {
        if (value == null) {
          return 'La catégorie est obligatoire.';
        }

        return null;
      },
    );
  }

  Widget _buildMonthField() {
    return DropdownButtonFormField<int>(
      value: _selectedMonth,
      decoration: const InputDecoration(
        labelText: 'Mois',
        prefixIcon: Icon(
          Icons.calendar_month_outlined,
        ),
        border: OutlineInputBorder(),
      ),
      items: List.generate(
        12,
        (index) {
          final month = index + 1;

          return DropdownMenuItem<int>(
            value: month,
            child: Text(
              _monthName(month),
            ),
          );
        },
      ),
      onChanged: _isSaving
          ? null
          : (month) {
              if (month == null) {
                return;
              }

              setState(() {
                _selectedMonth = month;
              });
            },
    );
  }

  Widget _buildYearField() {
    final currentYear =
        DateTime.now().year;

    final years = List.generate(
      5,
      (index) => currentYear - 2 + index,
    );

    if (!years.contains(_selectedYear)) {
      years.add(_selectedYear);
      years.sort();
    }

    return DropdownButtonFormField<int>(
      value: _selectedYear,
      decoration: const InputDecoration(
        labelText: 'Année',
        prefixIcon: Icon(
          Icons.event_outlined,
        ),
        border: OutlineInputBorder(),
      ),
      items: years.map((year) {
        return DropdownMenuItem<int>(
          value: year,
          child: Text(year.toString()),
        );
      }).toList(),
      onChanged: _isSaving
          ? null
          : (year) {
              if (year == null) {
                return;
              }

              setState(() {
                _selectedYear = year;
              });
            },
    );
  }
}
