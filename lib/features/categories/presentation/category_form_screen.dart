import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/category.dart';
import '../providers/category_provider.dart';

class CategoryFormScreen extends ConsumerStatefulWidget {
  final CategoryModel? category;
  final int? categoryId;
  final String? transactionType;

  const CategoryFormScreen({
    super.key,
    this.category,
    this.categoryId,
    this.transactionType,
  });

  @override
  ConsumerState<CategoryFormScreen> createState() =>
      _CategoryFormScreenState();
}

class _CategoryFormScreenState
    extends ConsumerState<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  String _type = 'EXPENSE';
  String? _icon;
  String? _color;
  bool _isSaving = false;

  bool get isEditing =>
      widget.category != null ||
      widget.categoryId != null;

  @override
  void initState() {
    super.initState();

    _type = widget.transactionType ?? 'EXPENSE';
    final category = widget.category;

    if (category != null) {
      _nameController.text = category.name;
      _type = category.type;
      _icon = category.icon;
      _color = category.color;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      CategoryModel? result;

      if (isEditing) {
        final id = widget.category?.id ??
            widget.categoryId;

        if (id == null) {
          throw Exception(
            'Catégorie invalide.',
          );
        }

        result = await ref
            .read(categoryProvider.notifier)
            .updateCategory(
              id: id,
              name: _nameController.text.trim(),
              type: _type,
              icon: _icon,
              color: _color,
            );
      } else {
        result = await ref
            .read(categoryProvider.notifier)
            .createCategory(
              name: _nameController.text.trim(),
              type: _type,
              icon: _icon,
              color: _color,
            );
      }

      if (!mounted) return;

      if (result == null) {
        final error =
            ref.read(categoryProvider).error;

        _showError(
          error ?? 'Impossible d\'enregistrer la catégorie.',
        );

        return;
      }

      if (widget.transactionType == null) {
        context.pop(true);
      } else {
        Navigator.of(context).pop(result);
      }
    } catch (e) {
      if (!mounted) return;

      _showError(
        e.toString(),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing
              ? 'Modifier la catégorie'
              : 'Nouvelle catégorie',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization:
                  TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nom',
                hintText: 'Ex. Restaurants',
                prefixIcon: Icon(
                  Icons.category_outlined,
                ),
              ),
              validator: (value) {
                final name = value?.trim() ?? '';

                if (name.isEmpty) {
                  return 'Le nom est obligatoire.';
                }

                if (name.length < 2) {
                  return 'Le nom est trop court.';
                }

                return null;
              },
            ),

            const SizedBox(height: 20),

            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(
                labelText: 'Type',
                prefixIcon: Icon(
                  Icons.swap_vert_rounded,
                ),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'EXPENSE',
                  child: Text('Dépense'),
                ),
                DropdownMenuItem(
                  value: 'INCOME',
                  child: Text('Revenu'),
                ),
              ],
              onChanged: isEditing || widget.transactionType != null
                  ? null
                  : (value) {
                      if (value == null) return;

                      setState(() {
                        _type = value;
                      });
                    },
            ),

            const SizedBox(height: 20),

            TextFormField(
              initialValue: _icon,
              decoration: const InputDecoration(
                labelText: 'Icône',
                hintText: 'Ex. restaurant',
                prefixIcon: Icon(
                  Icons.emoji_emotions_outlined,
                ),
              ),
              onChanged: (value) {
                _icon = value.trim().isEmpty
                    ? null
                    : value.trim();
              },
            ),

            const SizedBox(height: 20),

            TextFormField(
              initialValue: _color,
              decoration: const InputDecoration(
                labelText: 'Couleur',
                hintText: 'Ex. #FF9800',
                prefixIcon: Icon(
                  Icons.palette_outlined,
                ),
              ),
              onChanged: (value) {
                _color = value.trim().isEmpty
                    ? null
                    : value.trim();
              },
            ),

            const SizedBox(height: 32),

            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.save_outlined,
                      ),
                label: Text(
                  _isSaving
                      ? 'Enregistrement...'
                      : 'Enregistrer',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
