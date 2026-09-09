import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/account.dart';
import '../providers/account_provider.dart';

class AccountFormScreen extends ConsumerStatefulWidget {
  final AccountModel? account;
  final int? accountId;

  const AccountFormScreen({
    super.key,
    this.account,
    this.accountId,
  });

  bool get isEditing => account != null || accountId != null;

  @override
  ConsumerState<AccountFormScreen> createState() =>
      _AccountFormScreenState();
}

class _AccountFormScreenState
    extends ConsumerState<AccountFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descriptionController =
      TextEditingController();
  final _currencyController =
      TextEditingController(text: 'CAD');

  String _type = 'BANK';

  bool _isSaving = false;
  bool _isLoadingAccount = false;

  final List<String> _accountTypes = [
    'BANK',
    'SAVINGS',
    'CASH',
    'CREDIT_CARD',
  ];

  @override
  void initState() {
    super.initState();

    if (widget.account != null) {
      _fillForm(widget.account!);
    } else if (widget.accountId != null) {
      _loadAccount();
    }
  }

  void _fillForm(AccountModel account) {
    _nameController.text = account.name;
    _descriptionController.text =
        account.description ?? '';
    _currencyController.text = account.currency;

    _type = account.type;

    if (!_accountTypes.contains(account.type)) {
      _accountTypes.add(account.type);
    }
  }

  Future<void> _loadAccount() async {
    setState(() {
      _isLoadingAccount = true;
    });

    try {
      final account = await ref
          .read(accountRepositoryProvider)
          .getAccount(widget.accountId!);

      if (!mounted) return;

      setState(() {
        _fillForm(account);
        _isLoadingAccount = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingAccount = false;
      });

      _showError(_getErrorMessage(e));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _currencyController.dispose();

    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final name = _nameController.text.trim();
      final description =
          _descriptionController.text.trim();
      final currency =
          _currencyController.text.trim().toUpperCase();

      if (widget.isEditing) {
        final id = widget.account?.id ??
            widget.accountId!;

        await ref
            .read(accountProvider.notifier)
            .updateAccount(
              id: id,
              name: name,
              type: _type,
              description:
                  description.isEmpty ? null : description,
              currency: currency,
            );
      } else {
        await ref
            .read(accountProvider.notifier)
            .createAccount(
              name: name,
              type: _type,
              description:
                  description.isEmpty ? null : description,
              currency: currency,
            );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Compte modifié avec succès.'
                : 'Compte créé avec succès.',
          ),
        ),
      );

      context.pop(true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showError(_getErrorMessage(e));
    }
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

      return 'Impossible d\'enregistrer le compte.';
    }

    return 'Une erreur est survenue.';
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  String _typeLabel(String type) {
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

  IconData _typeIcon(String type) {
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoadingAccount) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Modifier le compte'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing
              ? 'Modifier le compte'
              : 'Nouveau compte',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildHeader(theme),

            const SizedBox(height: 24),

            TextFormField(
              controller: _nameController,
              textCapitalization:
                  TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nom du compte',
                hintText: 'Ex. Compte courant',
                prefixIcon: const Icon(
                  Icons.account_balance_wallet_outlined,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Le nom est obligatoire.';
                }

                if (value.trim().length < 2) {
                  return 'Le nom doit contenir au moins 2 caractères.';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _type,
              decoration: InputDecoration(
                labelText: 'Type de compte',
                prefixIcon: Icon(
                  _typeIcon(_type),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              items: _accountTypes.map((type) {
                return DropdownMenuItem<String>(
                  value: type,
                  child: Row(
                    children: [
                      Icon(
                        _typeIcon(type),
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Text(_typeLabel(type)),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _type = value;
                });
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _currencyController,
              textCapitalization:
                  TextCapitalization.characters,
              maxLength: 5,
              decoration: InputDecoration(
                labelText: 'Devise',
                hintText: 'CAD',
                prefixIcon: const Icon(
                  Icons.currency_exchange_rounded,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'La devise est obligatoire.';
                }

                if (value.trim().length != 5) {
                  return 'Utilisez un code de devise à 5 lettres.';
                }

                return null;
              },
            ),

            const SizedBox(height: 8),

            TextFormField(
              controller: _descriptionController,
              maxLines: 4,
              textCapitalization:
                  TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Description',
                hintText:
                    'Ex. Mon compte bancaire principal',
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 60),
                  child: Icon(Icons.notes_rounded),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),

            const SizedBox(height: 24),

            _buildInformationCard(theme),

            const SizedBox(height: 120),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            16,
            8,
            16,
            16,
          ),
          child: FilledButton(
            onPressed: _isSaving ? null : _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    widget.isEditing
                        ? 'Enregistrer les modifications'
                        : 'Créer le compte',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor:
                theme.colorScheme.primary,
            foregroundColor:
                theme.colorScheme.onPrimary,
            child: Icon(
              _typeIcon(_type),
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isEditing
                      ? 'Modifier votre compte'
                      : 'Ajouter un compte',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.isEditing
                      ? 'Mettez à jour les informations du compte.'
                      : 'Ajoutez un compte bancaire, une carte ou des espèces.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInformationCard(
    ThemeData theme,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Le solde du compte est automatiquement '
              'mis à jour lorsque vous ajoutez, modifiez '
              'ou supprimez des transactions.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}