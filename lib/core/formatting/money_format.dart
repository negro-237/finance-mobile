import 'package:intl/intl.dart';

String currencyLabel(String currency) {
  final code = currency.trim().toUpperCase();
  return code == 'XAF' ? 'FCFA' : code;
}

String formatMoney(num amount, String? currency) {
  final code = currency?.trim().toUpperCase();
  if (code == null || code.isEmpty) {
    return NumberFormat.decimalPattern('fr_FR').format(amount);
  }
  return NumberFormat.currency(
    locale: 'fr_FR',
    name: code,
    symbol: currencyLabel(code),
    decimalDigits: amount % 1 == 0 ? null : 2,
  ).format(amount);
}
