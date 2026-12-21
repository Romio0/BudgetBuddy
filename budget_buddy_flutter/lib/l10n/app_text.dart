import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import '../screens/profile_page.dart' show toArabicDigits;

const Map<String, String> _arabic = {
  'User': 'مستخدم',
  'Insights': 'التحليلات',
  'Good Morning': 'صباح الخير',
  'Good Afternoon': 'مساء الخير',
  'Good Evening': 'مساء الخير',
  'Profile & Settings': 'الملف الشخصي والإعدادات',
  'All': 'الكل',
  'Month': 'شهر',
  'Day': 'يوم',
  'All Time': 'كل الوقت',
  'All Groups': 'كل المجموعات',
  'For This Group': 'هذه المجموعة',
  'Total Expenses': 'إجمالي المصروفات',
  'No expenses for': 'لا توجد مصروفات في',
  'Add an expense in BudgetBuddy or switch the filter above.':
      'أضف مصروفًا في BudgetBuddy أو غيّر الفلتر بالأعلى.',
  'of total': 'من الإجمالي',
  'Your Groups': 'مجموعاتك',
  'You are not in any group yet.': 'أنت لست في أي مجموعة بعد.',
  'You are owed': 'لك',
  'You owe': 'عليك',
  'Settled up': 'تمت التسوية',
  'Members': 'الأعضاء',
  'No members yet': 'لا يوجد أعضاء بعد',
  'You': 'أنت',
  'Expenses': 'المصروفات',
  'No expenses yet': 'لا توجد مصروفات بعد',
  'Paid by': 'دفعها',
  'Retry': 'إعادة المحاولة',
  'This account was not found.': 'لم يتم العثور على هذا الحساب.',
  'Failed to load your data.': 'تعذر تحميل بياناتك.',
  'No user signed in': 'لا يوجد مستخدم مسجل',
  'Log in to BudgetBuddy and open Insights from there.':
      'سجّل الدخول في BudgetBuddy وافتح التحليلات من هناك.',
  'Rent & Bills': 'الإيجار والفواتير',
  'Food & Drinks': 'الطعام والمشروبات',
  'Food': 'الطعام',
  'Shopping': 'التسوق',
  'Transport': 'المواصلات',
  'Groceries': 'البقالة',
  'Utilities': 'المرافق',
  'Entertainment': 'الترفيه',
  'Other': 'أخرى',
  'EGP': 'ج.م',
  'USD': 'دولار',
};

class AppText {
  final String language;

  const AppText(this.language);

  bool get isArabic => language == 'ar';

  TextDirection get direction =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  String call(String text) => isArabic ? _arabic[text] ?? text : text;

  String digits(String text) => isArabic ? toArabicDigits(text) : text;

  String date(String pattern, DateTime date) =>
      digits(DateFormat(pattern, language).format(date));

  String money(double value, String currency) {
    final amount = NumberFormat('#,##0.##', 'en').format(value);
    if (!isArabic) return '$amount $currency';
    return '\u2066${toArabicDigits(amount)}\u2069 ${call(currency)}';
  }
}
