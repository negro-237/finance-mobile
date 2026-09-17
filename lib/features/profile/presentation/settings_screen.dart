import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres'),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 10),

          const Padding(
            padding: EdgeInsets.fromLTRB(20, 15, 20, 8),
            child: Text(
              'Application',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          SwitchListTile(
            secondary: const Icon(
              Icons.notifications_outlined,
            ),
            title: const Text(
              'Notifications',
            ),
            subtitle: const Text(
              'Recevoir les notifications de l’application',
            ),
            value: notificationsEnabled,
            onChanged: (value) {
              setState(() {
                notificationsEnabled = value;
              });
            },
          ),

          const Divider(),

          const Padding(
            padding: EdgeInsets.fromLTRB(20, 15, 20, 8),
            child: Text(
              'À propos',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const ListTile(
            leading: Icon(
              Icons.info_outline_rounded,
            ),
            title: Text(
              'À propos de l\'application',
            ),
            subtitle: Text(
              'Gestion financière personnelle',
            ),
          ),
        ],
      ),
    );
  }
}