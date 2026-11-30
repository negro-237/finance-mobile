import 'package:flutter/material.dart';

class FinanceMark extends StatelessWidget {
  const FinanceMark({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/branding/finance_mark.png',
    width: size,
    height: size,
    excludeFromSemantics: true,
    filterQuality: FilterQuality.medium,
  );
}
