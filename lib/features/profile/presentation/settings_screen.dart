import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../budgets/notifications/budget_notifications.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _enabled = false;
  bool _busy = false;
  bool _needsAndroidSettings = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _load);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final enabled = await ref.read(budgetNotificationsProvider).enabled();
    if (mounted && !_busy) {
      setState(() {
        _enabled = enabled;
        if (enabled) _needsAndroidSettings = false;
      });
    }
  }

  Future<void> _toggle(bool enabled) async {
    setState(() => _busy = true);
    try {
      final active = await ref
          .read(budgetNotificationsProvider)
          .setEnabled(enabled);
      if (!mounted) return;
      setState(() {
        _enabled = active;
        _needsAndroidSettings = enabled && !active;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de modifier les notifications.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openAndroidSettings() async {
    try {
      await ref.read(budgetNotificationsProvider).openSettings();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d’ouvrir les réglages Android.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        children: [
          const SizedBox(height: 10),

          const Padding(
            padding: EdgeInsets.fromLTRB(20, 15, 20, 8),
            child: Text(
              'Application',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),

          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Alertes de budget'),
            subtitle: const Text('À 80 % et 100 % du budget'),
            value: _enabled,
            onChanged: _busy || !BudgetNotifications.isAndroid ? null : _toggle,
          ),
          if (_needsAndroidSettings)
            ListTile(
              subtitle: const Text(
                'Autorisez les notifications de Ma Kombi dans Android.',
              ),
              trailing: TextButton(
                onPressed: _openAndroidSettings,
                child: const Text('Réglages Android'),
              ),
            ),

          const Divider(),

          const Padding(
            padding: EdgeInsets.fromLTRB(20, 15, 20, 8),
            child: Text(
              'À propos',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),

          const ListTile(
            leading: Icon(Icons.info_outline_rounded),
            title: Text('À propos de l\'application'),
            subtitle: Text('Gestion financière personnelle'),
          ),
        ],
      ),
    );
  }
}
