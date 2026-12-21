import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class GroupModel {
  final String id;
  final String groupName;
  final String groupCode;

  const GroupModel({
    required this.id,
    required this.groupName,
    required this.groupCode,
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
