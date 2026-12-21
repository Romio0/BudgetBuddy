import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class UserModel {
  final String id;
  final String fullName;
  final String phone;
  final List<String> groupCodes;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.groupCodes,
  });
}

class GroupModel {
  final String id;
  final String groupName;
  final String groupCode;
  final List<String> members;

  const GroupModel({
    required this.id,
    required this.groupName,
    required this.groupCode,
    required this.members,
  });
}

class ExpenseModel {
  final String id;
  final String groupId;
  final String groupCode;
  final String title;
  final String category;
  final double amount;
  final String paidBy;
  final List<String> splitAmong;
  final DateTime? date;
  final String rawDate;

  const ExpenseModel({
    required this.id,
    required this.groupId,
    required this.groupCode,
    required this.title,
    required this.category,
    required this.amount,
    required this.paidBy,
    required this.splitAmong,
    required this.date,
    required this.rawDate,
  });
}

Map<String, double> calculateBalances(
    List<String> members, List<ExpenseModel> expenses) {
  final balances = {for (final member in members) member: 0.0};

  String resolve(String name) => balances.keys.firstWhere(
        (key) => key.toLowerCase() == name.toLowerCase(),
        orElse: () => name,
      );

  for (final expense in expenses) {
    if (expense.splitAmong.isEmpty) continue;
    final share = expense.amount / expense.splitAmong.length;
    final payer = resolve(expense.paidBy);
    balances[payer] = (balances[payer] ?? 0) + expense.amount;
    for (final name in expense.splitAmong) {
      final member = resolve(name);
      balances[member] = (balances[member] ?? 0) - share;
    }
  }
  return balances;
}

class CategoryStyle {
  final String label;
  final Color color;
  final IconData icon;

  const CategoryStyle({
    required this.label,
    required this.color,
    required this.icon,
  });
}

CategoryStyle resolveCategoryStyle(String rawCategory) {
  final key = rawCategory.trim().toLowerCase();

  if (key.contains('rent') || key.contains('house') || key.contains('bill') || key.contains('سكن')) {
    return const CategoryStyle(
      label: 'Rent & Bills',
      color: AppColors.catRent,
      icon: Icons.home_rounded,
    );
  }
  if (key.contains('drink') || key.contains('cafe') || key.contains('coffee')) {
    return const CategoryStyle(
      label: 'Food & Drinks',
      color: AppColors.catFoodDrinks,
      icon: Icons.restaurant_rounded,
    );
  }
  if (key.contains('food') || key.contains('meal') || key.contains('أكل')) {
    return const CategoryStyle(
      label: 'Food',
      color: AppColors.catFood,
      icon: Icons.fastfood_rounded,
    );
  }
  if (key.contains('shop') || key.contains('تسوق')) {
    return const CategoryStyle(
      label: 'Shopping',
      color: AppColors.catShopping,
      icon: Icons.shopping_bag_rounded,
    );
  }
  if (key.contains('transport') || key.contains('uber') || key.contains('مواصلات')) {
    return const CategoryStyle(
      label: 'Transport',
      color: AppColors.catTransport,
      icon: Icons.directions_car_rounded,
    );
  }
  if (key.contains('grocer') || key.contains('market') || key.contains('بقالة')) {
    return const CategoryStyle(
      label: 'Groceries',
      color: AppColors.catGroceries,
      icon: Icons.shopping_cart_rounded,
    );
  }

  final cleaned = rawCategory.trim().isEmpty ? 'Other' : rawCategory.trim();
  return CategoryStyle(
    label: cleaned,
    color: AppColors.catOther,
    icon: Icons.receipt_long_rounded,
  );
}
