class AccountModel {
  final int id;
  final String name;
  final String type;
  final double balance;
  final String currency;
  final String? description;
  final bool isActive;

  const AccountModel({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.currency,
    this.description,
    required this.isActive,
  });

  factory AccountModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return AccountModel(
      id: (json['id'] as num).toInt(),

      name: json['name']?.toString() ?? 'Compte',

      type: json['type']?.toString() ?? '',

      // Prisma Decimal arrive sous forme de String
      balance: double.tryParse(
            json['balance']?.toString() ?? '0',
          ) ??
          0,

      currency: json['currency']?.toString() ?? 'CAD',

      description: json['description']?.toString(),

      isActive: json['isActive'] as bool? ?? true,
    );
  }

  String get formattedBalance {
    return '${balance.toStringAsFixed(2)} $currency';
  }

  String get typeLabel {
    switch (type) {
      case 'BANK':
        return 'Compte bancaire';

      case 'CASH':
        return 'Espèces';

      case 'CREDIT_CARD':
        return 'Carte de crédit';

      case 'SAVINGS':
        return 'Épargne';

      default:
        return type;
    }
  }
}