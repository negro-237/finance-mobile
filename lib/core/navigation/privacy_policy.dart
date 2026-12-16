import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/api_config.dart';

Future<void> openPrivacyPolicy(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    if (await launchUrl(
      ApiConfig.privacyPolicy,
      mode: LaunchMode.externalApplication,
    )) {
      return;
    }
  } on PlatformException {
    // Some devices have no available browser.
  }
  if (messenger.mounted) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Impossible d’ouvrir la politique de confidentialité.'),
      ),
    );
  }
}
