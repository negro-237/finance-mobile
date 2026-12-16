import 'package:flutter/material.dart';

import '../models/budget.dart';
import '../widgets/budget_home_widget.dart';

Future<void> pinBudget(
  BuildContext context,
  BudgetHomeWidget widgets,
  BudgetModel budget,
) async {
  final started = await widgets.pin(budget);
  if (!context.mounted || started) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(
        'Épinglage indisponible. Vous pouvez ajouter le widget Ma Kombi · Budget '
        'depuis l’écran d’accueil, puis choisir ce budget dans Ma Kombi.',
      ),
    ),
  );
}
