import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';

class ProfileInfoScreen extends ConsumerWidget {
  const ProfileInfoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Informations personnelles'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 20),

          Center(
            child: CircleAvatar(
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
          ),

          const SizedBox(height: 30),

          _InfoTile(
            icon: Icons.person_outline_rounded,
            label: 'Prénom',
            value: user?.firstName ?? 'Non renseigné',
          ),

          _InfoTile(
            icon: Icons.person_outline_rounded,
            label: 'Nom',
            value: user?.lastName ?? 'Non renseigné',
          ),

          _InfoTile(
            icon: Icons.email_outlined,
            label: 'Adresse email',
            value: user?.email ?? 'Non renseigné',
          ),
        ],
      ),
    );
  }

  String _getInitials(
    String? firstName,
    String? lastName,
  ) {
    final first = firstName?.trim() ?? '';
    final last = lastName?.trim() ?? '';

    final firstInitial =
        first.isNotEmpty ? first[0].toUpperCase() : '';

    final lastInitial =
        last.isNotEmpty ? last[0].toUpperCase() : '';

    if (firstInitial.isEmpty && lastInitial.isEmpty) {
      return '?';
    }

    return '$firstInitial$lastInitial';
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context)
                .colorScheme
                .onSurfaceVariant,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}