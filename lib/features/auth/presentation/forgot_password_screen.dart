import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import 'password_field.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, required this.initialEmail});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  String? _requestedEmail;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _requestCode() async {
    if (_requestedEmail == null && !_form.currentState!.validate()) return;
    final email = _requestedEmail ?? _email.text.trim();
    await _run(() async {
      await ref.read(authRepositoryProvider).requestPasswordReset(email);
      if (mounted) setState(() => _requestedEmail = email);
    });
  }

  Future<void> _reset() async {
    if (!_form.currentState!.validate()) return;
    final email = _requestedEmail!;
    await _run(() async {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(
            email: email,
            code: _code.text,
            password: _password.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Mot de passe modifié. Vous pouvez vous connecter.'),
          ),
        );
      if (context.canPop()) {
        context.pop(email);
      } else {
        context.go('/login');
      }
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on DioException catch (error) {
      if (!mounted) return;
      final message = switch (error.response?.statusCode) {
        401 => 'Code incorrect ou expiré. Vérifiez le code ou demandez-en un nouveau.',
        429 => 'Trop de demandes. Patientez avant de réessayer.',
        null => 'Vérifiez votre connexion Internet et réessayez.',
        _ => 'La réinitialisation est indisponible. Réessayez dans un instant.',
      };
      setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = _requestedEmail;
    return Scaffold(
      appBar: AppBar(title: const Text('Mot de passe oublié')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (email == null) ...[
                  const Text('Saisissez l’adresse e-mail de votre compte.'),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Adresse email',
                    ),
                    validator: (value) =>
                        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                            .hasMatch(value?.trim() ?? '')
                        ? null
                        : 'Saisissez une adresse e-mail valide.',
                  ),
                ] else ...[
                  Text(
                    'Si un compte correspond à $email, vous recevrez un code valable 10 minutes.',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _code,
                    enabled: !_busy,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'Code de réinitialisation',
                      counterText: '',
                    ),
                    validator: (value) => value?.length == 6
                        ? null
                        : 'Saisissez le code à six chiffres.',
                  ),
                  const SizedBox(height: 16),
                  PasswordField(
                    controller: _password,
                    enabled: !_busy,
                    label: 'Nouveau mot de passe',
                    validator: (value) {
                      final password = value ?? '';
                      if (password.runes.length < 8) {
                        return 'Minimum 8 caractères.';
                      }
                      if (utf8.encode(password).length > 72) {
                        return 'Choisissez un mot de passe plus court.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  PasswordField(
                    controller: _confirmation,
                    enabled: !_busy,
                    label: 'Confirmer le nouveau mot de passe',
                    validator: (value) => value == _password.text
                        ? null
                        : 'Les mots de passe ne correspondent pas.',
                  ),
                ],
                if (_error case final error?) ...[
                  const SizedBox(height: 12),
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : (email == null ? _requestCode : _reset),
                  child: Text(
                    _busy
                        ? 'Patientez…'
                        : (email == null
                              ? 'Envoyer le code'
                              : 'Réinitialiser le mot de passe'),
                  ),
                ),
                if (email != null) ...[
                  TextButton(
                    onPressed: _busy ? null : _requestCode,
                    child: const Text('Renvoyer le code'),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _requestedEmail = null;
                            _error = null;
                            _code.clear();
                            _password.clear();
                            _confirmation.clear();
                          }),
                    child: const Text('Modifier l’adresse e-mail'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
