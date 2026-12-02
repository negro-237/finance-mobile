import '../../accounts/models/account.dart';

class TransactionModel {
  final int id;
  final double amount;
  final String type;
  final String? description;
  final DateTime date;

  final int accountId;
  final String accountName;
  final String? currency;

  final int categoryId;
  final String categoryName;
  final String? categoryIcon;
  final String? categoryColor;

  const TransactionModel({
    required this.id,
    required this.amount,
    required this.type,
    this.description,
    required this.date,
    required this.accountId,
    required this.accountName,
    this.currency,
    required this.categoryId,
    required this.categoryName,
    this.categoryIcon,
    this.categoryColor,
  });

  bool get isIncome => type == 'INCOME';

  bool get isExpense => type == 'EXPENSE';

  factory TransactionModel.fromJson(
    Map<String, dynamic> json, {
    AccountModel? selectedAccount,
  }) {
    final account =
        json['account'] as Map<String, dynamic>?;

    final category =
        json['category'] as Map<String, dynamic>?;

    return TransactionModel(
      id: (json['id'] as num).toInt(),

      // L'API NestJS/Prisma renvoie Decimal sous forme de String
      amount: double.tryParse(
            json['amount']?.toString() ?? '0',
          ) ??
          0,

      type: json['type']?.toString() ?? 'EXPENSE',

      description: json['description']?.toString(),

      date: DateTime.parse(
        json['date'].toString(),
      ),

      accountId: (json['accountId'] as num).toInt(),

      accountName:
          account?['name']?.toString() ?? selectedAccount?.name ?? 'Compte',
      currency: account?['currency'] as String? ?? selectedAccount?.currency,

      categoryId:
          (json['categoryId'] as num).toInt(),

      categoryName:
          category?['name']?.toString() ?? 'Catégorie',

      categoryIcon:
          category?['icon']?.toString(),

      categoryColor:
          category?['color']?.toString(),
    );
  }
}
