import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../l10n/app_text.dart';
import '../models/expense_models.dart';
import '../services/fire_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/group_card.dart';

enum DateFilterMode { all, month, day }

class _CategorySummary {
  final CategoryStyle style;
  final double amount;

  const _CategorySummary({required this.style, required this.amount});
}

class InsightsPage extends StatefulWidget {
  final FirestoreInsightsRepository repository;
  final String userId;
  final String currency;
  final AppText text;
  final String? initialGroupCode;
  final ValueChanged<UserModel> onOpenProfile;
  final VoidCallback? onBack;

  const InsightsPage({
    super.key,
    required this.repository,
    required this.userId,
    required this.currency,
    required this.text,
    required this.onOpenProfile,
    this.initialGroupCode,
    this.onBack,
  });

  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> {
  bool _isLoading = true;
  String? _error;
  String _errorDetails = '';

  UserModel? _user;
  List<GroupModel> _groups = [];
  List<ExpenseModel> _expenses = [];

  String _selectedGroupCode = 'all';
  DateFilterMode _dateMode = DateFilterMode.all;
  DateTime _selectedDate = DateTime.now();
  int _touchedIndex = -1;

  @override
  void initState() {
    super.initState();
    _selectedGroupCode = widget.initialGroupCode?.trim().isNotEmpty == true
        ? widget.initialGroupCode!.trim().toUpperCase()
        : 'all';
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = await widget.repository.fetchUser(widget.userId);
      if (user == null) {
        if (!mounted) return;
        setState(() {
          _error = 'This account was not found.';
          _errorDetails = '';
          _isLoading = false;
        });
        return;
      }

      final loadedGroups =
          await widget.repository.fetchGroups(user.groupCodes);
      final loadedExpenses =
      await widget.repository.fetchExpensesForGroups(loadedGroups);

      if (!mounted) return;

      final validCodes = {'all', ...loadedGroups.map((g) => g.groupCode)};
      if (!validCodes.contains(_selectedGroupCode)) {
        _selectedGroupCode = 'all';
      }

      setState(() {
        _user = user;
        _groups = loadedGroups;
        _expenses = loadedExpenses;
        _touchedIndex = -1;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load your data.';
        _errorDetails = '\n$e';
        _isLoading = false;
      });
    }
  }

  List<ExpenseModel> get _filteredExpenses {
    return _expenses.where((expense) {
      final matchesGroup = _selectedGroupCode == 'all' ||
          expense.groupCode == _selectedGroupCode;
      if (!matchesGroup) return false;

      if (_dateMode == DateFilterMode.all) return true;
      final d = expense.date;
      if (d == null) return false;

      if (_dateMode == DateFilterMode.month) {
        return d.year == _selectedDate.year && d.month == _selectedDate.month;
      }
      return d.year == _selectedDate.year &&
          d.month == _selectedDate.month &&
          d.day == _selectedDate.day;
    }).toList();
  }

  List<_CategorySummary> _buildCategorySummaries(List<ExpenseModel> list) {
    final totals = <String, _CategorySummary>{};
    for (final expense in list) {
      if (expense.amount <= 0 || expense.category == 'Settlement') continue;
      final style = resolveCategoryStyle(expense.category);
      final existing = totals[style.label];
      totals[style.label] = _CategorySummary(
        style: style,
        amount: (existing?.amount ?? 0) + expense.amount,
      );
    }
    return totals.values.toList()..sort((a, b) => b.amount.compareTo(a.amount));
  }

  void _stepDate(int delta) {
    if (_dateMode == DateFilterMode.all) return;
    setState(() {
      _touchedIndex = -1;
      if (_dateMode == DateFilterMode.day) {
        _selectedDate = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day + delta,
        );
      } else {
        _selectedDate = DateTime(
          _selectedDate.year,
          _selectedDate.month + delta,
          1,
        );
      }
    });
  }

  String get _dateLabel {
    switch (_dateMode) {
      case DateFilterMode.all:
        return widget.text('All Time');
      case DateFilterMode.month:
        return widget.text.date('MMMM, yyyy', _selectedDate);
      case DateFilterMode.day:
        return widget.text.date('dd MMMM, yyyy', _selectedDate);
    }
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return widget.text('Good Morning');
    if (hour < 18) return widget.text('Good Afternoon');
    return widget.text('Good Evening');
  }

  String _formatMoney(double value) =>
      widget.text.money(value, widget.currency);

  String _groupLabel(String code) {
    if (code == 'all') return widget.text('All Groups');
    for (final g in _groups) {
      if (g.groupCode == code) return g.groupName;
    }
    return widget.text('For This Group');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.bgDark : AppColors.bgLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textPrimary = isDark ? AppColors.textLight : AppColors.textDark;
    final textSecondary =
    isDark ? AppColors.textMutedDark : AppColors.textMuted;

    final text = widget.text;
    final user = _user;
    final userName =
        user == null || user.fullName.isEmpty ? text('User') : user.fullName;
    final visibleGroups = _groups
        .where((g) =>
            _selectedGroupCode == 'all' || g.groupCode == _selectedGroupCode)
        .toList();

    final filtered = _filteredExpenses;
    final summaries = _buildCategorySummaries(filtered);
    final total = summaries.fold<double>(0, (sum, item) => sum + item.amount);
    final activeSummary =
    (_touchedIndex >= 0 && _touchedIndex < summaries.length)
        ? summaries[_touchedIndex]
        : null;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: widget.onBack ??
                              () => Navigator.of(context).maybePop(),
                      icon: Icon(Icons.arrow_back_ios_new_rounded,
                          size: 20, color: textPrimary),
                    ),
                    IconButton(
                      tooltip: text('Profile & Settings'),
                      onPressed:
                          user == null ? null : () => widget.onOpenProfile(user),
                      icon: Icon(Icons.settings_outlined,
                          size: 24, color: textPrimary),
                    ),
                  ],
                ),

                // Greeting Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          userName.characters.first.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              text.isArabic
                                  ? '$_greeting، $userName'
                                  : '$_greeting, $userName',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              text.date(
                                text.isArabic ? 'd MMMM yyyy' : 'MMMM d, yyyy',
                                DateTime.now(),
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Tab indicator
                Column(
                  children: [
                    Text(
                      text('Insights'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 68,
                      height: 3,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Divider(height: 1, color: borderColor),
                  ],
                ),

                const SizedBox(height: 16),

                // Date Filter Bar
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      DropdownButtonHideUnderline(
                        child: DropdownButton<DateFilterMode>(
                          value: _dateMode,
                          dropdownColor: surfaceColor,
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          icon: Icon(Icons.keyboard_arrow_down_rounded,
                              size: 18, color: textSecondary),
                          items: [
                            DropdownMenuItem(
                              value: DateFilterMode.all,
                              child: Text(text('All')),
                            ),
                            DropdownMenuItem(
                              value: DateFilterMode.month,
                              child: Text(text('Month')),
                            ),
                            DropdownMenuItem(
                              value: DateFilterMode.day,
                              child: Text(text('Day')),
                            ),
                          ],
                          onChanged: (mode) {
                            if (mode == null) return;
                            setState(() {
                              _dateMode = mode;
                              _touchedIndex = -1;
                            });
                          },
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 22,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: borderColor,
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: _dateMode == DateFilterMode.all
                                  ? null
                                  : () => _stepDate(-1),
                              icon: Icon(
                                Icons.chevron_left_rounded,
                                color: _dateMode == DateFilterMode.all
                                    ? textSecondary.withAlpha(100)
                                    : textPrimary,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                _dateLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: _dateMode == DateFilterMode.all
                                  ? null
                                  : () => _stepDate(1),
                              icon: Icon(
                                Icons.chevron_right_rounded,
                                color: _dateMode == DateFilterMode.all
                                    ? textSecondary.withAlpha(100)
                                    : textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 80),
                    child: Center(
                      child:
                      CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                else if (_error != null)
                  _ErrorCard(
                    message: '${text(_error!)}$_errorDetails',
                    retryLabel: text('Retry'),
                    onRetry: _loadData,
                    surfaceColor: surfaceColor,
                    borderColor: borderColor,
                    textPrimary: textPrimary,
                  )
                else ...[
                    // Donut Chart Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderColor),
                        boxShadow: isDark
                            ? null
                            : const [
                          BoxShadow(
                            color: Color(0x0A000000),
                            blurRadius: 14,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      text('Total Expenses'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _formatMoney(total),
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.cardDark
                                      : AppColors.cardLight,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: borderColor),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _selectedGroupCode,
                                    isDense: true,
                                    dropdownColor: surfaceColor,
                                    style: TextStyle(
                                      color: textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    icon: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 16,
                                      color: textSecondary,
                                    ),
                                    items: [
                                      DropdownMenuItem(
                                        value: 'all',
                                        child: Text(text('All Groups')),
                                      ),
                                      ..._groups.map(
                                            (g) => DropdownMenuItem(
                                          value: g.groupCode,
                                          child: Text(g.groupName),
                                        ),
                                      ),
                                    ],
                                    onChanged: (val) {
                                      if (val == null) return;
                                      setState(() {
                                        _selectedGroupCode = val;
                                        _touchedIndex = -1;
                                      });
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          if (summaries.isEmpty || total <= 0)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 42),
                              child: Column(
                                children: [
                                  Icon(Icons.pie_chart_outline_rounded,
                                      size: 48, color: textSecondary),
                                  const SizedBox(height: 10),
                                  Text(
                                    '${text('No expenses for')} ${_groupLabel(_selectedGroupCode)}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    text(
                                        'Add an expense in BudgetBuddy or switch the filter above.'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else ...[
                            SizedBox(
                              height: 220,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  PieChart(
                                    PieChartData(
                                      pieTouchData: PieTouchData(
                                        touchCallback:
                                            (FlTouchEvent event, response) {
                                          setState(() {
                                            if (!event
                                                .isInterestedForInteractions ||
                                                response == null ||
                                                response.touchedSection == null) {
                                              _touchedIndex = -1;
                                              return;
                                            }
                                            _touchedIndex = response
                                                .touchedSection!
                                                .touchedSectionIndex;
                                          });
                                        },
                                      ),
                                      sectionsSpace: 2,
                                      centerSpaceRadius: 58,
                                      startDegreeOffset: -90,
                                      sections: List.generate(
                                        summaries.length,
                                            (index) {
                                          final item = summaries[index];
                                          final isTouched =
                                              index == _touchedIndex;
                                          return PieChartSectionData(
                                            color: item.style.color,
                                            value: item.amount,
                                            radius: isTouched ? 44 : 36,
                                            showTitle: false,
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        text(activeSummary?.style.label ?? 'All'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _formatMoney(
                                            activeSummary?.amount ?? total),
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final itemWidth = (constraints.maxWidth - 12) / 2;
                                return Wrap(
                                  spacing: 12,
                                  runSpacing: 10,
                                  children: summaries.map((item) {
                                    return SizedBox(
                                      width: itemWidth,
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 10,
                                            height: 10,
                                            decoration: BoxDecoration(
                                              color: item.style.color,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              text(item.style.label),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: textPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Category Rows
                    ...summaries.map((item) {
                      final pct = total > 0 ? (item.amount / total * 100) : 0;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: item.style.color.withAlpha(32),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                item.style.icon,
                                color: item.style.color,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    text(item.style.label),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${text.digits(pct.toStringAsFixed(1))}% ${text('of total')}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              _formatMoney(item.amount),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                    const SizedBox(height: 14),
                    Text(
                      text('Your Groups'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (visibleGroups.isEmpty)
                      Text(
                        text('You are not in any group yet.'),
                        style: TextStyle(fontSize: 13, color: textSecondary),
                      ),
                    ...visibleGroups.map(
                      (group) => GroupCard(
                        key: ValueKey(group.groupCode),
                        group: group,
                        expenses: _expenses
                            .where((e) => e.groupCode == group.groupCode)
                            .toList(),
                        userName: userName,
                        formatMoney: _formatMoney,
                        text: text,
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;
  final Color surfaceColor;
  final Color borderColor;
  final Color textPrimary;

  const _ErrorCard({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
    required this.surfaceColor,
    required this.borderColor,
    required this.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.catGroceries, size: 36),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: textPrimary),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: onRetry,
            child: Text(retryLabel),
          ),
        ],
      ),
    );
  }
}
