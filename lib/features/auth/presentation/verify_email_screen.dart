import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.email,
    this.created = false,
    this.emailSent,
  });

  final String email;
  final bool created;
  final bool? emailSent;

  static String location(
    String email, {
    bool created = false,
    bool? emailSent,
  }) => Uri(
    path: '/verify-email',
    queryParameters: {
      'email': email,
      if (created) 'created': '1',
      if (emailSent != null) 'sent': emailSent ? '1' : '0',
    },
  ).toString();

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  bool _resending = false;
  String? _deliveryMessage;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await ref
          .read(authProvider.notifier)
          .verifyEmail(email: widget.email, code: _codeController.text);
      if (!mounted) return;
      _showMessage('Adresse e-mail confirmée. Vous pouvez vous connecter.');
      context.go('/login');
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        ref.read(authProvider).error ?? 'Code de vérification invalide.',
      );
    }
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    try {
      await ref.read(authProvider.notifier).resendVerification(widget.email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      setState(() {
        _deliveryMessage = 'Si votre adresse reste à confirmer, un nouveau code vous a été envoyé.';
      });
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        error is DioException && error.response?.statusCode == 429
            ? 'Patientez un instant avant de demander un nouveau code.'
            : 'Impossible de renvoyer le code. Réessayez dans un instant.',
      );
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isVerifying = ref.watch(
      authProvider.select((state) => state.isLoading),
    );
    final busy = isVerifying || _resending;
    final hasEmail = widget.email.isNotEmpty;
    final message =
        _deliveryMessage ??
        switch (widget.emailSent) {
          true => 'Nous avons envoyé un code à ${widget.email}.',
          false =>
            'L’envoi du code à ${widget.email} a échoué. Demandez un nouveau code.',
          null => 'Saisissez le code de confirmation pour ${widget.email}.',
        };

    return Scaffold(
      appBar: AppBar(title: const Text('Vérification email')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),
                Icon(
                  Icons.mark_email_read_outlined,
                  color: Theme.of(context).colorScheme.primary,
                  size: 64,
                ),
                const SizedBox(height: 20),
                Text(
                  widget.created
                      ? 'Compte créé'
                      : 'Confirmez votre adresse e-mail',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  hasEmail
                      ? message
                      : 'Connectez-vous pour retrouver votre compte.',
                  textAlign: TextAlign.center,
                ),
                if (hasEmail) ...[
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _codeController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                      labelText: 'Code de vérification',
                      counterText: '',
                    ),
                    validator: (value) => value?.length == 6
                        ? null
                        : 'Saisissez le code à six chiffres.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : _verify,
                    child: Text(
                      isVerifying ? 'Vérification…' : 'Vérifier mon email',
                    ),
                  ),
                  TextButton(
                    onPressed: busy ? null : _resend,
                    child: Text(_resending ? 'Envoi…' : 'Renvoyer le code'),
                  ),
                ] else
                  TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('Se connecter'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
