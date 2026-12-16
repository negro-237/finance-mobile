import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/password_field.dart';
import '../../auth/providers/auth_provider.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _confirmed = false;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_sending || !_confirmed || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      await ref.read(authProvider.notifier).deleteAccount(_password.text);
      if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Ton compte Ma Kombi a été supprimé.')),
        );
      }
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = switch (error.response?.statusCode) {
          401 => 'Session expirée. Reconnecte-toi avant de réessayer.',
          403 => 'Mot de passe incorrect.',
          429 => 'Trop de tentatives. Réessaie dans une minute.',
          _ => 'Impossible de confirmer la suppression. Réessaie plus tard.',
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = 'Impossible de confirmer la suppression. Réessaie plus tard.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_sending,
      child: Scaffold(
        appBar: AppBar(title: const Text('Supprimer mon compte')),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Ton compte Ma Kombi, tes comptes financiers, tes transactions, '
                  'tes budgets et tes catégories personnelles seront supprimés '
                  'définitivement. Tu seras déconnecté de tous tes appareils.',
                ),
                const SizedBox(height: 20),
                PasswordField(
                  controller: _password,
                  enabled: !_sending,
                  label: 'Mot de passe actuel',
                  validator: (value) => value == null || value.isEmpty
                      ? 'Saisis ton mot de passe.'
                      : null,
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _confirmed,
                  onChanged: _sending
                      ? null
                      : (value) => setState(() => _confirmed = value ?? false),
                  title: const Text('Je confirme la suppression définitive.'),
                ),
                if (_error case final String message)
                  Semantics(
                    liveRegion: true,
                    child: Text(message, style: TextStyle(color: colors.error)),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  ),
                  onPressed: _confirmed && !_sending ? _delete : null,
                  child: Text(
                    _sending ? 'Suppression…' : 'Supprimer définitivement',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
