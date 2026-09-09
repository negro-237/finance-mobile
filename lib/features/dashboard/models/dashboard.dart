class Dashboard {
  final DashboardSummary summary;
  final List<DashboardAccount> accounts;
  final List<ExpenseByCategory> expensesByCategory;
  final List<DashboardBudget> budgets;
  final List<MonthlyOverview> monthlyOverview;
  final List<RecentTransaction> recentTransactions;

  const Dashboard({
    required this.summary,
    required this.accounts,
    required this.expensesByCategory,
    required this.budgets,
    required this.monthlyOverview,
    required this.recentTransactions,
  });

  factory Dashboard.fromJson(Map<String, dynamic> json) {
    return Dashboard(
      summary: DashboardSummary.fromJson(
        json['summary'] as Map<String, dynamic>,
      ),
      accounts: (json['accounts'] as List<dynamic>? ?? [])
          .map(
            (item) => DashboardAccount.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList(),
      expensesByCategory:
          (json['expensesByCategory'] as List<dynamic>? ?? [])
              .map(
                (item) => ExpenseByCategory.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),
      budgets: (json['budgets'] as List<dynamic>? ?? [])
          .map(
            (item) => DashboardBudget.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList(),
      monthlyOverview:
          (json['monthlyOverview'] as List<dynamic>? ?? [])
              .map(
                (item) => MonthlyOverview.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),
      recentTransactions:
          (json['recentTransactions'] as List<dynamic>? ?? [])
              .map(
                (item) => RecentTransaction.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),
    );
  }
}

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
          (json['totalBalance'] as num?)?.toDouble() ?? 0,
      monthlyIncome:
          (json['monthlyIncome'] as num?)?.toDouble() ?? 0,
      monthlyExpense:
          (json['monthlyExpense'] as num?)?.toDouble() ?? 0,
      monthlySavings:
          (json['monthlySavings'] as num?)?.toDouble() ?? 0,
      monthlySavingsPercentage:
          (json['monthlySavingsPercentage'] as num?)
                  ?.toDouble() ??
              0,
    );
  }
}

class DashboardAccount {
  final int id;
  final String name;
  final double balance;
  final bool isActive;

  const DashboardAccount({
    required this.id,
    required this.name,
    required this.balance,
    required this.isActive,
  });

  factory DashboardAccount.fromJson(
    Map<String, dynamic> json,
  ) {
    return DashboardAccount(
      id: json['id'] as int,
      name: json['name'] as String,
      balance:
          (json['balance'] as num?)?.toDouble() ?? 0,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class ExpenseByCategory {
  final int categoryId;
  final String categoryName;
  final String? icon;
  final String? color;
  final double amount;

  const ExpenseByCategory({
    required this.categoryId,
    required this.categoryName,
    this.icon,
    this.color,
    required this.amount,
  });

  factory ExpenseByCategory.fromJson(
    Map<String, dynamic> json,
  ) {
    return ExpenseByCategory(
      categoryId: json['categoryId'] as int,
      categoryName:
          json['categoryName'] as String? ?? 'Inconnue',
      icon: json['icon'] as String?,
      color: json['color'] as String?,
      amount:
          (json['amount'] as num?)?.toDouble() ?? 0,
    );
  }
}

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
      id: json['id'] as int,
      categoryId: json['categoryId'] as int,
      categoryName:
          json['categoryName'] as String? ?? 'Inconnue',
      icon: json['icon'] as String?,
      color: json['color'] as String?,
      budget:
          (json['budget'] as num?)?.toDouble() ?? 0,
      spent:
          (json['spent'] as num?)?.toDouble() ?? 0,
      remaining:
          (json['remaining'] as num?)?.toDouble() ?? 0,
      percentage:
          (json['percentage'] as num?)?.toDouble() ?? 0,
      status:
          json['status'] as String? ?? 'ON_TRACK',
    );
  }
}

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
      year: json['year'] as int,
      month: json['month'] as int,
      income:
          (json['income'] as num?)?.toDouble() ?? 0,
      expense:
          (json['expense'] as num?)?.toDouble() ?? 0,
      savings:
          (json['savings'] as num?)?.toDouble() ?? 0,
    );
  }
}

class RecentTransaction {
  final int id;
  final double amount;
  final String type;
  final String? description;
  final DateTime date;
  final String accountName;
  final String? categoryName;
  final String? categoryIcon;
  final String? categoryColor;

  const RecentTransaction({
    required this.id,
    required this.amount,
    required this.type,
    this.description,
    required this.date,
    required this.accountName,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
  });

  factory RecentTransaction.fromJson(
    Map<String, dynamic> json,
  ) {
    final account =
        json['account'] as Map<String, dynamic>?;

    final category =
        json['category'] as Map<String, dynamic>?;

    return RecentTransaction(
      id: json['id'] as int,
      amount:
          (json['amount'] as num?)?.toDouble() ?? 0,
      type: json['type'] as String,
      description:
          json['description'] as String?,
      date: DateTime.parse(
        json['date'] as String,
      ),
      accountName:
          account?['name'] as String? ?? 'Compte',
      categoryName:
          category?['name'] as String?,
      categoryIcon:
          category?['icon'] as String?,
      categoryColor:
          category?['color'] as String?,
    );
  }
}