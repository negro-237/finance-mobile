import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/category.dart';
import '../providers/category_provider.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() =>
      _CategoriesScreenState();
}

class _CategoriesScreenState
    extends ConsumerState<CategoriesScreen> {
  String _filter = 'ALL';

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref.read(categoryProvider.notifier).loadCategories();
    });
  }

  Future<void> _refresh() async {
    await ref.read(categoryProvider.notifier).refresh();
  }

  List<CategoryModel> _filteredCategories(
    List<CategoryModel> categories,
  ) {
    if (_filter == 'ALL') {
      return categories;
    }

    return categories
        .where((category) => category.type == _filter)
        .toList();
  }

  Future<void> _deleteCategory(
    CategoryModel category,
  ) async {
    if (category.isGlobal) {
      _showMessage(
        'Cette catégorie système ne peut pas être supprimée.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Désactiver la catégorie'),
          content: Text(
            'Voulez-vous désactiver « ${category.name} » ?',
          ),
          actions: [
            TextButton(
              onPressed: () => context.pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: const Text('Désactiver'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    final success =
        await ref.read(categoryProvider.notifier).updateCategory(
              id: category.id,
              isActive: false,
            );

    if (!mounted) return;

    if (success != null) {
      _showMessage('Catégorie désactivée.');
    } else {
      final error = ref.read(categoryProvider).error;
      _showMessage(
        error ?? 'Impossible de désactiver la catégorie.',
      );
    }
  }

  Future<void> _reactivateCategory(
    CategoryModel category,
  ) async {
    final result =
        await ref.read(categoryProvider.notifier).updateCategory(
              id: category.id,
              isActive: true,
            );

    if (!mounted) return;

    if (result != null) {
      _showMessage('Catégorie réactivée.');
    } else {
      final error = ref.read(categoryProvider).error;
      _showMessage(
        error ?? 'Impossible de réactiver la catégorie.',
      );
    }
  }

  void _showMessage(String message) {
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
    final state = ref.watch(categoryProvider);
    final categories = _filteredCategories(
      state.categories,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catégories'),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result =
              await context.push('profile/categories/add');

          if (result == true && mounted) {
            await _refresh();
          }
        },
        icon: const Icon(
          Icons.add_rounded,
        ),
        label: const Text('Ajouter'),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: Column(
          children: [
            _buildFilterBar(),
            Expanded(
              child: _buildBody(
                state,
                categories,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        8,
      ),
      child: SegmentedButton<String>(
        segments: const [
          ButtonSegment<String>(
            value: 'ALL',
            label: Text('Toutes'),
            icon: Icon(
              Icons.category_outlined,
            ),
          ),
          ButtonSegment<String>(
            value: 'EXPENSE',
            label: Text('Dépenses'),
            icon: Icon(
              Icons.arrow_downward_rounded,
            ),
          ),
          ButtonSegment<String>(
            value: 'INCOME',
            label: Text('Revenus'),
            icon: Icon(
              Icons.arrow_upward_rounded,
            ),
          ),
        ],
        selected: {_filter},
        onSelectionChanged: (selection) {
          setState(() {
            _filter = selection.first;
          });
        },
      ),
    );
  }

  Widget _buildBody(
    CategoryState state,
    List<CategoryModel> categories,
  ) {
    if (state.isLoading && state.categories.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state.error != null &&
        state.categories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                state.error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _refresh,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    if (categories.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 100),
          Center(
            child: Text(
              'Aucune catégorie trouvée.',
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        16,
        8,
        16,
        100,
      ),
      itemCount: categories.length,
      separatorBuilder: (_, __) =>
          const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final category = categories[index];

        return _CategoryCard(
          category: category,
          onEdit: category.isGlobal
              ? null
              : () async {
                  final result =
                      await context.push(
                    '/profile/categories/${category.id}/edit',
                    extra: category,
                  );

                  if (result == true && mounted) {
                    await _refresh();
                  }
                },
          onToggle: category.isGlobal
              ? null
              : category.isActive
                  ? () => _deleteCategory(category)
                  : () => _reactivateCategory(category),
        );
      },
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final CategoryModel category;
  final VoidCallback? onEdit;
  final VoidCallback? onToggle;

  const _CategoryCard({
    required this.category,
    this.onEdit,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = category.isIncome;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            isIncome
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
          ),
        ),
        title: Text(
          category.name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: category.isActive
                ? null
                : TextDecoration.lineThrough,
          ),
        ),
        subtitle: Text(
          '${category.typeLabel}'
          '${category.isGlobal ? ' • Système' : ' • Personnelle'}'
          '${category.isActive ? '' : ' • Inactive'}',
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit' && onEdit != null) {
              onEdit!();
            }

            if (value == 'toggle' && onToggle != null) {
              onToggle!();
            }
          },
          itemBuilder: (context) {
            final items = <PopupMenuEntry<String>>[];

            if (onEdit != null) {
              items.add(
                const PopupMenuItem(
                  value: 'edit',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.edit_outlined,
                    ),
                    title: Text('Modifier'),
                  ),
                ),
              );
            }

            if (onToggle != null) {
              items.add(
                PopupMenuItem(
                  value: 'toggle',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      category.isActive
                          ? Icons.block_outlined
                          : Icons.check_circle_outline,
                    ),
                    title: Text(
                      category.isActive
                          ? 'Désactiver'
                          : 'Réactiver',
                    ),
                  ),
                ),
              );
            }

            return items;
          },
        ),
      ),
    );
  }
}