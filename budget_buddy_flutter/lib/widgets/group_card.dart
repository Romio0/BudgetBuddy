import 'package:flutter/material.dart';
import '../l10n/app_text.dart';
import '../models/expense_models.dart';
import '../theme/app_colors.dart';

class GroupCard extends StatelessWidget {
  final GroupModel group;
  final List<ExpenseModel> expenses;
  final String userName;
  final String Function(double) formatMoney;
  final AppText text;

  const GroupCard({
    super.key,
    required this.group,
    required this.expenses,
    required this.userName,
    required this.formatMoney,
    required this.text,
  });

  bool _isUser(String name) => name.toLowerCase() == userName.toLowerCase();

  Color _balanceColor(double value, Color neutral) {
    if (value > 0.01) return AppColors.catTransport;
    if (value < -0.01) return AppColors.catGroceries;
    return neutral;
  }

  String _balanceLabel(double value) {
    if (value > 0.01) return '${text('You are owed')} ${formatMoney(value)}';
    if (value < -0.01) return '${text('You owe')} ${formatMoney(value.abs())}';
    return text('Settled up');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final primary = isDark ? AppColors.textLight : AppColors.textDark;
    final muted = isDark ? AppColors.textMutedDark : AppColors.textMuted;

    final balances = calculateBalances(group.members, expenses);
    var userBalance = 0.0;
    balances.forEach((name, value) {
      if (_isUser(name)) userBalance = value;
    });

    final sorted = [...expenses]..sort((a, b) =>
        (b.date ?? DateTime(0)).compareTo(a.date ?? DateTime(0)));

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border),
      ),
      child: ExpansionTile(
        shape: const Border(),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Text(
          group.groupName,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: primary,
          ),
        ),
        subtitle: Text(
          '${_balanceLabel(userBalance)}  •  ${group.groupCode}',
          style: TextStyle(
            fontSize: 12,
            color: _balanceColor(userBalance, muted),
          ),
        ),
        children: [
          _sectionTitle(text('Members'), muted),
          if (balances.isEmpty) _emptyText(text('No members yet'), muted),
          ...balances.entries.map(
            (entry) => _row(
              title: _isUser(entry.key) ? '${entry.key} (${text('You')})' : entry.key,
              value: formatMoney(entry.value),
              titleColor: primary,
              valueColor: _balanceColor(entry.value, muted),
            ),
          ),
          const SizedBox(height: 10),
          _sectionTitle(text('Expenses'), muted),
          if (sorted.isEmpty) _emptyText(text('No expenses yet'), muted),
          ...sorted.map(
            (expense) => _row(
              title: expense.title,
              subtitle: '${text('Paid by')} ${expense.paidBy}  •  ${text.digits(expense.rawDate)}',
              value: formatMoney(expense.amount),
              titleColor: primary,
              valueColor: primary,
              subtitleColor: muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text, Color color) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _emptyText(String text, Color color) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(text, style: TextStyle(fontSize: 13, color: color)),
    );
  }

  Widget _row({
    required String title,
    required String value,
    required Color titleColor,
    required Color valueColor,
    String? subtitle,
    Color? subtitleColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 14, color: titleColor)),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11, color: subtitleColor),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
