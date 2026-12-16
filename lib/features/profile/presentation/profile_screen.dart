import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navigation/privacy_policy.dart';
import '../../auth/providers/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 20),

          CircleAvatar(
            radius: 45,
            child: Text(
              _getInitials(
                user?.firstName,
                user?.lastName,
              ),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            _getFullName(
              user?.firstName,
              user?.lastName,
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            user?.email ?? '',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context)
                  .colorScheme
                  .onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 35),

          Card(
            elevation: 0,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.person_outline_rounded,
                  ),
                  title: const Text(
                    'Informations personnelles',
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                  ),
                  onTap: () {
                    context.push('/profile/info');
                  },
                ),

                const Divider(
                  height: 1,
                ),

                ListTile(
                  leading: const Icon(
                    Icons.category_outlined,
                  ),
                  title: const Text(
                    'Catégories',
                  ),
                  subtitle: const Text(
                    'Gérer vos catégories de revenus et dépenses',
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                  ),
                  onTap: () {
                    context.push('/profile/categories');
                  },
                ),

                const Divider(
                  height: 1,
                ),

                ListTile(
                  leading: const Icon(
                    Icons.settings_outlined,
                  ),
                  title: const Text(
                    'Paramètres',
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                  ),
                  onTap: () {
                    context.push('/profile/settings');
                  },
                ),

                const Divider(
                  height: 1,
                ),

                ListTile(
                  leading: const Icon(
                    Icons.notifications_none_rounded,
                  ),
                  title: const Text(
                    'Notifications',
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                  ),
                  onTap: () {
                    context.push('/profile/settings');
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Politique de confidentialité'),
                  trailing: const Icon(Icons.open_in_new_rounded),
                  onTap: () => openPrivacyPolicy(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded),
                  title: const Text('Supprimer mon compte'),
                  iconColor: Theme.of(context).colorScheme.error,
                  textColor: Theme.of(context).colorScheme.error,
                  onTap: () => context.push('/profile/delete-account'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Card(
            elevation: 0,
            child: ListTile(
              leading: Icon(
                Icons.logout_rounded,
                color: Theme.of(context)
                    .colorScheme
                    .error,
              ),
              title: Text(
                'Se déconnecter',
                style: TextStyle(
                  color: Theme.of(context)
                      .colorScheme
                      .error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                _showLogoutDialog(
                  context,
                  ref,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _getInitials(
    String? firstName,
    String? lastName,
  ) {
    final first =
        firstName?.trim() ?? '';

    final last =
        lastName?.trim() ?? '';

    if (first.isEmpty && last.isEmpty) {
      return '?';
    }

    final firstInitial =
        first.isNotEmpty
            ? first[0].toUpperCase()
            : '';

    final lastInitial =
        last.isNotEmpty
            ? last[0].toUpperCase()
            : '';

    return '$firstInitial$lastInitial';
  }

  String _getFullName(
    String? firstName,
    String? lastName,
  ) {
    final name = [
      firstName,
      lastName,
    ]
        .where(
          (value) =>
              value != null &&
              value.trim().isNotEmpty,
        )
        .join(' ');

    return name.isEmpty
        ? 'Utilisateur'
        : name;
  }

  void _showLogoutDialog(
    BuildContext context,
    WidgetRef ref,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Déconnexion',
          ),
          content: const Text(
            'Voulez-vous vraiment vous déconnecter ?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Annuler',
              ),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(dialogContext);

                await ref
                    .read(
                      authProvider.notifier,
                    )
                    .logout();
              },
              child: const Text(
                'Se déconnecter',
              ),
            ),
          ],
        );
      },
    );
  }
}
