class CategoryModel {
  final int id;
  final String name;
  final String type;
  final String? icon;
  final String? color;
  final bool isActive;
  final int? userId;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    this.icon,
    this.color,
    required this.isActive,
    this.userId,
  });

  bool get isIncome => type == 'INCOME';

  bool get isExpense => type == 'EXPENSE';

  factory CategoryModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return CategoryModel(
      id: (json['id'] as num).toInt(),

      name: json['name']?.toString() ?? 'Catégorie',

      type: json['type']?.toString() ?? 'EXPENSE',

      icon: json['icon']?.toString(),

      color: json['color']?.toString(),

      isActive: json['isActive'] as bool? ?? true,

      userId: json['userId'] == null
          ? null
          : (json['userId'] as num).toInt(),
    );
  }
}