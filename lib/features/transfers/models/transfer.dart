import '../../../core/formatting/money_format.dart';

class TransferModel {
  final int id;
  final double amount;
  final String? description;
  final DateTime date;
  final String? currency;
  final String? destinationCurrency;

  final int sourceAccountId;
  final String sourceAccountName;

  final int destinationAccountId;
  final String destinationAccountName;

  const TransferModel({
    required this.id,
    required this.amount,
    this.description,
    required this.date,
    this.currency,
    this.destinationCurrency,
    required this.sourceAccountId,
    required this.sourceAccountName,
    required this.destinationAccountId,
    required this.destinationAccountName,
  });

  factory TransferModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final sourceAccount =
        json['sourceAccount'] as Map<String, dynamic>?;

    final destinationAccount =
        json['destinationAccount'] as Map<String, dynamic>?;

    return TransferModel(
      id: (json['id'] as num).toInt(),

      // Prisma Decimal arrive généralement comme String.
      amount: double.tryParse(
            json['amount']?.toString() ?? '0',
          ) ??
          0,

      description:
          json['description']?.toString(),

      date: DateTime.parse(
        json['date'].toString(),
      ),
      currency: sourceAccount?['currency'] as String?,
      destinationCurrency: destinationAccount?['currency'] as String?,

      sourceAccountId:
          (json['sourceAccountId'] as num).toInt(),

      sourceAccountName:
          sourceAccount?['name']?.toString() ??
              'Compte source',

      destinationAccountId:
          (json['destinationAccountId'] as num).toInt(),

      destinationAccountName:
          destinationAccount?['name']?.toString() ??
              'Compte destination',
    );
  }

  bool get hasMixedCurrencies =>
      currency != null && destinationCurrency != null && currency != destinationCurrency;

  String get formattedAmount {
    final sourceAmount = formatMoney(amount, currency);
    return hasMixedCurrencies
        ? '$sourceAmount → ${formatMoney(amount, destinationCurrency)}'
        : sourceAmount;
  }

  /// Date formatée pour l'affichage
  String get formattedDate {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year à $hour:$minute';
  }
}
