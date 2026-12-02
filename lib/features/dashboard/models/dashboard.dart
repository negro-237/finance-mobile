import '../../transfers/models/transfer.dart';
import '../../accounts/models/account.dart';

class Dashboard {
  final String? currency;
  final List<String> currencies;
  final DashboardSummary summary;
  final List<DashboardAccount> accounts;
  final List<ExpenseByCategory> expensesByCategory;
  final List<DashboardBudget> budgets;
  final List<MonthlyOverview> monthlyOverview;
  final List<RecentTransaction> recentTransactions;
  final List<TransferModel> recentTransfers;

  const Dashboard({
    this.currency,
    this.currencies = const [],
    required this.summary,
    required this.accounts,
    required this.expensesByCategory,
    required this.budgets,
    required this.monthlyOverview,
    required this.recentTransactions,
    required this.recentTransfers,
  });

  factory Dashboard.fromJson(
    Map<String, dynamic> json,
  ) {
    return Dashboard(
      currency: json['currency'] as String?,
      currencies: (json['currencies'] as List<dynamic>? ?? [])
          .cast<String>()
          .toList(),
      summary: DashboardSummary.fromJson(
        json['summary'] as Map<String, dynamic>? ??
            {},
      ),

      accounts:
          (json['accounts'] as List<dynamic>? ?? [])
              .map(
                (item) => DashboardAccount.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),

      expensesByCategory:
          (json['expensesByCategory'] as List<dynamic>? ??
                  [])
              .map(
                (item) =>
                    ExpenseByCategory.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),

      budgets:
          (json['budgets'] as List<dynamic>? ?? [])
              .map(
                (item) =>
                    DashboardBudget.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),

      monthlyOverview:
          (json['monthlyOverview'] as List<dynamic>? ??
                  [])
              .map(
                (item) =>
                    MonthlyOverview.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),

      recentTransactions:
          (json['recentTransactions'] as List<dynamic>? ??
                  [])
              .map(
                (item) =>
                    RecentTransaction.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),

      // ========================================================
      // VIREMENTS RÉCENTS
      // ========================================================

      recentTransfers:
          (json['recentTransfers'] as List<dynamic>? ??
                  [])
              .map(
                (item) => TransferModel.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),
    );
  }
}

// ============================================================
// DASHBOARD SUMMARY
// ============================================================

class DashboardSummary {
  final double totalBalance;
  final double monthlyIncome;
  final double monthlyExpense;
  final double monthlySavings;
  final double monthlySavingsPercentage;

  const DashboardSummary({
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.monthlySavings,
    required this.monthlySavingsPercentage,
  });

  factory DashboardSummary.fromJson(
    Map<String, dynamic> json,
  ) {
    return DashboardSummary(
      totalBalance:
          double.tryParse(
                json['totalBalance']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      monthlyIncome:
          double.tryParse(
                json['monthlyIncome']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      monthlyExpense:
          double.tryParse(
                json['monthlyExpense']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      monthlySavings:
          double.tryParse(
                json['monthlySavings']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      monthlySavingsPercentage:
          double.tryParse(
                json['monthlySavingsPercentage']
                        ?.toString() ??
                    '0',
              ) ??
              0,
    );
  }
}

// ============================================================
// DASHBOARD ACCOUNT
// ============================================================

class DashboardAccount {
  final int id;
  final String name;
  final String type;
  final double balance;
  final String currency;
  final String? description;
  final bool isActive;

  const DashboardAccount({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.currency,
    this.description,
    required this.isActive,
  });

  factory DashboardAccount.fromJson(
    Map<String, dynamic> json,
  ) {
    return DashboardAccount(
      id: (json['id'] as num).toInt(),

      name:
          json['name']?.toString() ??
              'Compte',

      type:
          json['type']?.toString() ??
              '',

      balance:
          double.tryParse(
                json['balance']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      currency:
          json['currency']?.toString() ??
              AccountModel.defaultCurrency,

      description:
          json['description']?.toString(),

      isActive:
          json['isActive'] as bool? ??
              true,
    );
  }
}

// ============================================================
// EXPENSE BY CATEGORY
// ============================================================

class ExpenseByCategory {
  final int? categoryId;
  final String categoryName;
  final String? icon;
  final String? color;
  final double amount;

  const ExpenseByCategory({
    this.categoryId,
    required this.categoryName,
    this.icon,
    this.color,
    required this.amount,
  });

  factory ExpenseByCategory.fromJson(
    Map<String, dynamic> json,
  ) {
    return ExpenseByCategory(
      categoryId:
          (json['categoryId'] as num?)?.toInt(),

      categoryName:
          json['categoryName']?.toString() ??
              'Inconnue',

      icon:
          json['icon']?.toString(),

      color:
          json['color']?.toString(),

      amount:
          double.tryParse(
                json['amount']
                        ?.toString() ??
                    '0',
              ) ??
              0,
    );
  }
}

// ============================================================
// DASHBOARD BUDGET
// ============================================================

class DashboardBudget {
  final int id;
  final int categoryId;
  final String categoryName;
  final String? icon;
  final String? color;
  final double budget;
  final double spent;
  final double remaining;
  final double percentage;
  final String status;

  const DashboardBudget({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    this.icon,
    this.color,
    required this.budget,
    required this.spent,
    required this.remaining,
    required this.percentage,
    required this.status,
  });

  factory DashboardBudget.fromJson(
    Map<String, dynamic> json,
  ) {
    return DashboardBudget(
      id: (json['id'] as num).toInt(),

      categoryId:
          (json['categoryId'] as num).toInt(),

      categoryName:
          json['categoryName']?.toString() ??
              'Catégorie',

      icon:
          json['icon']?.toString(),

      color:
          json['color']?.toString(),

      budget:
          double.tryParse(
                json['budget']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      spent:
          double.tryParse(
                json['spent']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      remaining:
          double.tryParse(
                json['remaining']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      percentage:
          double.tryParse(
                json['percentage']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      status:
          json['status']?.toString() ??
              'ON_TRACK',
    );
  }
}

// ============================================================
// MONTHLY OVERVIEW
// ============================================================

class MonthlyOverview {
  final int year;
  final int month;
  final double income;
  final double expense;
  final double savings;

  const MonthlyOverview({
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
    required this.savings,
  });

  factory MonthlyOverview.fromJson(
    Map<String, dynamic> json,
  ) {
    return MonthlyOverview(
      year:
          (json['year'] as num).toInt(),

      month:
          (json['month'] as num).toInt(),

      income:
          double.tryParse(
                json['income']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      expense:
          double.tryParse(
                json['expense']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      savings:
          double.tryParse(
                json['savings']
                        ?.toString() ??
                    '0',
              ) ??
              0,
    );
  }
}

// ============================================================
// RECENT TRANSACTION
// ============================================================

class RecentTransaction {
  final int id;
  final double amount;
  final String type;
  final String? description;
  final DateTime date;
  final String accountName;
  final String? categoryName;
  final String? currency;

  const RecentTransaction({
    required this.id,
    required this.amount,
    required this.type,
    this.description,
    required this.date,
    required this.accountName,
    this.categoryName,
    this.currency,
  });

  factory RecentTransaction.fromJson(
    Map<String, dynamic> json,
  ) {
    final account =
        json['account']
            as Map<String, dynamic>?;

    final category =
        json['category']
            as Map<String, dynamic>?;

    return RecentTransaction(
      id:
          (json['id'] as num).toInt(),

      amount:
          double.tryParse(
                json['amount']
                        ?.toString() ??
                    '0',
              ) ??
              0,

      type:
          json['type']?.toString() ??
              '',

      description:
          json['description']?.toString(),

      date:
          DateTime.parse(
        json['date'].toString(),
      ),

      accountName:
          account?['name']?.toString() ??
              'Compte',

      categoryName:
          category?['name']?.toString(),
      currency: account?['currency'] as String?,
    );
  }
}
