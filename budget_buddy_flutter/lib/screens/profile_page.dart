import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_colors.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  Constants
// ─────────────────────────────────────────────────────────────────────────────

/// غيّر الإيميل ده لإيميل الدعم الحقيقي بتاع التطبيق.
const String kSupportEmail = 'support@budgetbuddy.app';

/// نفس الإصدار الموجود في pubspec.yaml.
const String kAppVersion = '1.0.0';

/// مفتاح اللغة في SharedPreferences ('en' أو 'ar').
/// أي صفحة تانية عايزة تعرف لغة المستخدم تقرأ المفتاح ده.
const String kProfileLanguageKey = 'app_language';

class _Keys {
  static const name = 'profile_name';
  static const email = 'profile_email';
  static const phone = 'profile_phone';
  static const notifExpenses = 'notif_expenses';
  static const notifBudget = 'notif_budget';
  static const notifGroups = 'notif_groups';
}

const Color _danger = Color(0xFFE5532D);

// ─────────────────────────────────────────────────────────────────────────────
//  Digits helpers (Arabic-Indic <-> Latin)
// ─────────────────────────────────────────────────────────────────────────────

const List<String> _arabicDigits = [
  '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
];

/// 0-9  ->  ٠-٩
String toArabicDigits(String input) {
  final b = StringBuffer();
  for (final r in input.runes) {
    if (r >= 0x30 && r <= 0x39) {
      b.write(_arabicDigits[r - 0x30]);
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

/// ٠-٩ (وكمان ۰-۹) -> 0-9
String toLatinDigits(String input) {
  final b = StringBuffer();
  for (final r in input.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      b.writeCharCode(0x30 + (r - 0x0660));
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      b.writeCharCode(0x30 + (r - 0x06F0));
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

/// يخلّي النص يتعرض شمال-لليمين حتى جوه واجهة عربي (إيميل / رقم تليفون).
String _ltr(String v) => v.isEmpty ? v : '\u2066$v\u2069';

String _normalizePhone(String v) =>
    toLatinDigits(v).replaceAll(RegExp(r'[\s\-()]'), '');

final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final RegExp _phoneRegex = RegExp(r'^\+?[0-9]{7,15}$');

// ─────────────────────────────────────────────────────────────────────────────
//  Strings (English / Arabic)
// ─────────────────────────────────────────────────────────────────────────────

const Map<String, String> _en = {
  'profile': 'Profile',
  'name': 'Name',
  'email': 'Email',
  'phone': 'Phone Number',
  'not_set': 'Not set',
  'preferences': 'Preferences',
  'currency': 'Currency',
  'language': 'Language',
  'notifications': 'Notifications',
  'dark_mode': 'Dark Mode',
  'support': 'Support',
  'help': 'Help & FAQs',
  'contact': 'Contact Support',
  'about': 'About App',
  'logout': 'Logout',
  'delete_account': 'Delete Account',
  'save': 'Save',
  'cancel': 'Cancel',
  'delete': 'Delete',
  'copied': 'Copied to clipboard',
  'saved': 'Saved successfully',
  'edit_name': 'Edit Name',
  'edit_email': 'Edit Email',
  'edit_phone': 'Edit Phone Number',
  'name_hint': 'Enter your name',
  'email_hint': 'name@example.com',
  'phone_hint': '01012345678',
  'err_name': 'Name can\'t be empty',
  'err_email': 'Enter a valid email address',
  'err_phone': 'Enter a valid phone number',
  'choose_currency': 'Choose currency',
  'choose_language': 'Choose language',
  'cur_EGP': 'Egyptian Pound (EGP)',
  'cur_USD': 'US Dollar (USD)',
  'cur_short_EGP': 'EGP',
  'cur_short_USD': 'USD',
  'lang_name': 'English',
  'notif_intro': 'Choose what you want to be notified about.',
  'notif_expenses': 'Expense alerts',
  'notif_expenses_sub': 'When an expense is added to your groups',
  'notif_budget': 'Budget reminders',
  'notif_budget_sub': 'Get reminded when you are close to your limit',
  'notif_groups': 'Group activity',
  'notif_groups_sub': 'When members join or settle up',
  'faq1_q': 'How do I add an expense?',
  'faq1_a':
      'Open your group, add a new expense, then enter the amount, the category and who paid.',
  'faq2_q': 'How are shared expenses split?',
  'faq2_a':
      'The amount is split between the group members and each member\'s balance is shown in the group.',
  'faq3_q': 'How do I change the currency?',
  'faq3_a': 'Go to Profile > Preferences > Currency and pick the one you want.',
  'faq4_q': 'How do I change the language or enable dark mode?',
  'faq4_a':
      'Go to Profile > Preferences. Choose Language, or use the Dark Mode switch.',
  'faq5_q': 'Where can I see my spending breakdown?',
  'faq5_a':
      'The Insights page shows your spending by category, and you can filter it by group and by date.',
  'contact_intro':
      'Have a question or a problem? Send us an email and we will get back to you.',
  'contact_email': 'Email us',
  'about_desc':
      'Split expenses with your friends and track your spending in one place.',
  'version': 'Version',
  'logout_title': 'Logout?',
  'logout_msg': 'You will be signed out on this device.',
  'delete_title': 'Delete account?',
  'delete_msg':
      'Your account and its data will be permanently deleted. This can\'t be undone.',
  'logged_out': 'You have been logged out',
  'account_deleted': 'Your account has been deleted',
};

const Map<String, String> _ar = {
  'profile': 'الملف الشخصي',
  'name': 'الاسم',
  'email': 'البريد الإلكتروني',
  'phone': 'رقم الهاتف',
  'not_set': 'غير محدد',
  'preferences': 'التفضيلات',
  'currency': 'العملة',
  'language': 'اللغة',
  'notifications': 'الإشعارات',
  'dark_mode': 'الوضع الداكن',
  'support': 'الدعم',
  'help': 'المساعدة والأسئلة الشائعة',
  'contact': 'تواصل مع الدعم',
  'about': 'عن التطبيق',
  'logout': 'تسجيل الخروج',
  'delete_account': 'حذف الحساب',
  'save': 'حفظ',
  'cancel': 'إلغاء',
  'delete': 'حذف',
  'copied': 'تم النسخ',
  'saved': 'تم الحفظ بنجاح',
  'edit_name': 'تعديل الاسم',
  'edit_email': 'تعديل البريد الإلكتروني',
  'edit_phone': 'تعديل رقم الهاتف',
  'name_hint': 'اكتب اسمك',
  'email_hint': 'name@example.com',
  'phone_hint': '01012345678',
  'err_name': 'الاسم مطلوب',
  'err_email': 'اكتب بريدًا إلكترونيًا صحيحًا',
  'err_phone': 'اكتب رقم هاتف صحيحًا',
  'choose_currency': 'اختر العملة',
  'choose_language': 'اختر اللغة',
  'cur_EGP': 'جنيه مصري (ج.م)',
  'cur_USD': 'دولار أمريكي (USD)',
  'cur_short_EGP': 'ج.م',
  'cur_short_USD': 'دولار',
  'lang_name': 'العربية',
  'notif_intro': 'اختر الإشعارات اللي عايز توصلك.',
  'notif_expenses': 'تنبيهات المصروفات',
  'notif_expenses_sub': 'لما يتضاف مصروف جديد في مجموعاتك',
  'notif_budget': 'تذكيرات الميزانية',
  'notif_budget_sub': 'تنبيه لما تقرّب من الحد اللي حطيته',
  'notif_groups': 'نشاط المجموعات',
  'notif_groups_sub': 'لما حد ينضم أو يسوّي حسابه',
  'faq1_q': 'إزاي أضيف مصروف؟',
  'faq1_a':
      'افتح المجموعة، أضف مصروف جديد، وبعدين اكتب المبلغ والفئة ومين اللي دفع.',
  'faq2_q': 'إزاي بيتقسّم المصروف المشترك؟',
  'faq2_a':
      'المبلغ بيتقسّم بين أعضاء المجموعة، وبيظهر رصيد كل عضو جوه المجموعة.',
  'faq3_q': 'إزاي أغيّر العملة؟',
  'faq3_a': 'اذهب إلى الملف الشخصي > التفضيلات > العملة واختر العملة اللي عايزها.',
  'faq4_q': 'إزاي أغيّر اللغة أو أفعّل الوضع الداكن؟',
  'faq4_a':
      'اذهب إلى الملف الشخصي > التفضيلات. اختر اللغة، أو استخدم مفتاح الوضع الداكن.',
  'faq5_q': 'فين أشوف تفاصيل مصروفاتي؟',
  'faq5_a':
      'صفحة التحليلات بتعرض مصروفاتك حسب الفئة، وتقدر تفلترها حسب المجموعة والتاريخ.',
  'contact_intro': 'عندك سؤال أو مشكلة؟ ابعتلنا إيميل وهنرد عليك.',
  'contact_email': 'راسلنا عبر البريد',
  'about_desc': 'قسّم المصروفات مع أصحابك وتابع إنفاقك في مكان واحد.',
  'version': 'الإصدار',
  'logout_title': 'تسجيل الخروج؟',
  'logout_msg': 'هيتم تسجيل خروجك من الجهاز ده.',
  'delete_title': 'حذف الحساب؟',
  'delete_msg': 'هيتم حذف حسابك وبياناتك نهائيًا، ولا يمكن التراجع عن ده.',
  'logged_out': 'تم تسجيل الخروج',
  'account_deleted': 'تم حذف حسابك',
};

/// Translator: بيرجّع النص بالإنجليزي أو العربي، وفي العربي بيحوّل الأرقام لعربي.
class _T {
  final bool ar;
  const _T(this.ar);

  TextDirection get dir => ar ? TextDirection.rtl : TextDirection.ltr;

  String s(String key) {
    final v = (ar ? _ar[key] : _en[key]) ?? _en[key] ?? key;
    return ar ? toArabicDigits(v) : v;
  }

  /// نفس s() بس لو المفتاح مش موجود بيرجّع [fallback].
  String sOr(String key, String fallback) =>
      _en.containsKey(key) ? s(key) : fallback;

  /// أي رقم بيتعرض للمستخدم يعدّي من هنا.
  String digits(String v) => ar ? toArabicDigits(v) : v;
}

// ─────────────────────────────────────────────────────────────────────────────
//  Palette (light / dark)
// ─────────────────────────────────────────────────────────────────────────────

class _Pal {
  final bool dark;
  final Color bg;
  final Color card;
  final Color divider;
  final Color text;
  final Color muted;

  const _Pal({
    required this.dark,
    required this.bg,
    required this.card,
    required this.divider,
    required this.text,
    required this.muted,
  });

  factory _Pal.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark) {
      return const _Pal(
        dark: true,
        bg: AppColors.bgDark,
        card: AppColors.cardDark,
        divider: AppColors.borderDark,
        text: AppColors.textLight,
        muted: AppColors.textMutedDark,
      );
    }
    return const _Pal(
      dark: false,
      bg: AppColors.surfaceLight,
      card: AppColors.cardLight,
      divider: AppColors.borderLight,
      text: AppColors.textDark,
      muted: AppColors.textMuted,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Controller
// ─────────────────────────────────────────────────────────────────────────────

enum ProfileField { name, email, phone }

/// بيمسك حالة صفحة البروفايل كلها (الاسم، الإيميل، التليفون، اللغة، العملة،
/// الدارك مود، الإشعارات) ويحفظها في SharedPreferences.
/// الدارك مود والعملة بيتبعتوا للـ main.dart عن طريق الـ callbacks زي ما كانوا.
class ProfileController extends ChangeNotifier {
  ProfileController({
    required this.userId,
    required this.name,
    required this.email,
    this.phone = '',
    required this.isDarkMode,
    required this.currency,
    this.language = 'en',
    this.onThemeChanged,
    this.onCurrencyChanged,
    this.onLanguageChanged,
    this.onLogout,
    this.onDeleteAccount,
  });

  final String userId;
  String name;
  String email;
  String phone;
  String language;
  String currency;
  bool isDarkMode;

  bool notifyExpenses = true;
  bool notifyBudget = true;
  bool notifyGroups = true;

  bool loaded = false;
  bool _disposed = false;
  SharedPreferences? _prefs;

  final ValueChanged<bool>? onThemeChanged;
  final ValueChanged<String>? onCurrencyChanged;
  final ValueChanged<String>? onLanguageChanged;
  final VoidCallback? onLogout;
  final VoidCallback? onDeleteAccount;

  String _userKey(String key) => '${key}_$userId';

  bool get isArabic => language == 'ar';

  Future<SharedPreferences> _p() async =>
      _prefs ??= await SharedPreferences.getInstance();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    final p = await _p();
    name = p.getString(_userKey(_Keys.name)) ?? name;
    email = p.getString(_userKey(_Keys.email)) ?? email;
    phone = p.getString(_userKey(_Keys.phone)) ?? phone;
    language = p.getString(kProfileLanguageKey) ?? language;
    notifyExpenses = p.getBool(_Keys.notifExpenses) ?? true;
    notifyBudget = p.getBool(_Keys.notifBudget) ?? true;
    notifyGroups = p.getBool(_Keys.notifGroups) ?? true;
    loaded = true;
    _notify();
  }

  void setDarkMode(bool value) {
    isDarkMode = value;
    _notify();
    onThemeChanged?.call(value);
  }

  void setCurrency(String value) {
    if (value == currency) return;
    currency = value;
    _notify();
    onCurrencyChanged?.call(value);
  }

  Future<void> setLanguage(String value) async {
    if (value == language) return;
    language = value;
    _notify();
    onLanguageChanged?.call(value);
    final p = await _p();
    await p.setString(kProfileLanguageKey, value);
  }

  Future<void> updateField(ProfileField field, String raw) async {
    final p = await _p();
    switch (field) {
      case ProfileField.name:
        name = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
        await p.setString(_userKey(_Keys.name), name);
        break;
      case ProfileField.email:
        email = raw.trim();
        await p.setString(_userKey(_Keys.email), email);
        break;
      case ProfileField.phone:
        phone = _normalizePhone(raw);
        await p.setString(_userKey(_Keys.phone), phone);
        break;
    }
    _notify();
  }

  Future<void> setNotification(String key, bool value) async {
    switch (key) {
      case _Keys.notifExpenses:
        notifyExpenses = value;
        break;
      case _Keys.notifBudget:
        notifyBudget = value;
        break;
      case _Keys.notifGroups:
        notifyGroups = value;
        break;
    }
    _notify();
    final p = await _p();
    await p.setBool(key, value);
  }

  /// تسجيل الخروج: بيمسح بيانات البروفايل المحلية وبينادي onLogout لو اتحدد.
  Future<void> logout() async {
    final p = await _p();
    await p.remove(_userKey(_Keys.name));
    await p.remove(_userKey(_Keys.email));
    await p.remove(_userKey(_Keys.phone));
    onLogout?.call();
  }

  /// حذف الحساب: بيمسح كل بيانات البروفايل والتفضيلات المحلية
  /// (الدارك مود والعملة بتاعين الـ main.dart فمش بنلمسهم).
  Future<void> deleteAccount() async {
    final p = await _p();
    for (final k in [
      _userKey(_Keys.name),
      _userKey(_Keys.email),
      _userKey(_Keys.phone),
      _Keys.notifExpenses,
      _Keys.notifBudget,
      _Keys.notifGroups,
      kProfileLanguageKey,
    ]) {
      await p.remove(k);
    }
    onDeleteAccount?.call();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Profile page
// ─────────────────────────────────────────────────────────────────────────────

class ProfilePage extends StatefulWidget {
  final String userId;
  final String userName;
  final String email;
  final bool isDarkMode;
  final String currency;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<String> onCurrencyChanged;

  // اختياري: مش لازم main.dart يبعتهم.
  final String phone;
  final String initialLanguage;
  final ValueChanged<String>? onLanguageChanged;
  final VoidCallback? onLogout;
  final VoidCallback? onDeleteAccount;
  final String supportEmail;

  const ProfilePage({
    super.key,
    required this.userId,
    required this.userName,
    required this.email,
    required this.isDarkMode,
    required this.currency,
    required this.onThemeChanged,
    required this.onCurrencyChanged,
    this.phone = '',
    this.initialLanguage = 'en',
    this.onLanguageChanged,
    this.onLogout,
    this.onDeleteAccount,
    this.supportEmail = kSupportEmail,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileController _c;

  @override
  void initState() {
    super.initState();
    _c = ProfileController(
      userId: widget.userId,
      name: widget.userName,
      email: widget.email,
      phone: widget.phone,
      isDarkMode: widget.isDarkMode,
      currency: widget.currency,
      language: widget.initialLanguage,
      onThemeChanged: widget.onThemeChanged,
      onCurrencyChanged: widget.onCurrencyChanged,
      onLanguageChanged: widget.onLanguageChanged,
      onLogout: widget.onLogout,
      onDeleteAccount: widget.onDeleteAccount,
    )..load();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _edit(ProfileField field) => _push(_EditFieldPage(c: _c, field: field));

  Future<void> _pickCurrency(_T t, _Pal pal) {
    return _showOptions(
      context,
      t: t,
      pal: pal,
      title: t.s('choose_currency'),
      selected: _c.currency,
      options: [
        _Option('EGP', t.s('cur_EGP')),
        _Option('USD', t.s('cur_USD')),
      ],
      onSelected: _c.setCurrency,
    );
  }

  Future<void> _pickLanguage(_T t, _Pal pal) {
    return _showOptions(
      context,
      t: t,
      pal: pal,
      title: t.s('choose_language'),
      selected: _c.language,
      options: const [
        _Option('en', 'English'),
        _Option('ar', 'العربية'),
      ],
      onSelected: (v) => _c.setLanguage(v),
    );
  }

  Future<void> _onLogout(_T t) async {
    final ok = await _confirm(
      context,
      t: t,
      title: t.s('logout_title'),
      message: t.s('logout_msg'),
      confirmLabel: t.s('logout'),
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    await _c.logout();
    nav.popUntil((route) => route.isFirst);
    messenger.showSnackBar(_snack(t, t.s('logged_out')));
  }

  Future<void> _onDelete(_T t) async {
    final ok = await _confirm(
      context,
      t: t,
      title: t.s('delete_title'),
      message: t.s('delete_msg'),
      confirmLabel: t.s('delete'),
      destructive: true,
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    await _c.deleteAccount();
    nav.popUntil((route) => route.isFirst);
    messenger.showSnackBar(_snack(t, t.s('account_deleted')));
  }

  @override
  Widget build(BuildContext context) {
    return _Localized(
      controller: _c,
      builder: (context, t, pal) {
        if (!_c.loaded) {
          return Scaffold(backgroundColor: pal.bg);
        }
        final notSet = t.s('not_set');
        return Scaffold(
          backgroundColor: pal.bg,
          body: SingleChildScrollView(
            child: Column(
              children: [
                _ProfileHeader(
                  title: t.s('profile'),
                  name: _c.name,
                  isArabic: t.ar,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Card(
                        pal: pal,
                        children: [
                          _InfoRow(
                            pal: pal,
                            icon: Icons.person_outline_rounded,
                            label: t.s('name'),
                            value: _c.name.isEmpty ? notSet : _c.name,
                            onTap: () => _edit(ProfileField.name),
                          ),
                          _InfoRow(
                            pal: pal,
                            icon: Icons.mail_outline_rounded,
                            label: t.s('email'),
                            value:
                                _c.email.isEmpty ? notSet : _ltr(_c.email),
                            onTap: () => _edit(ProfileField.email),
                          ),
                          _InfoRow(
                            pal: pal,
                            icon: Icons.phone_outlined,
                            label: t.s('phone'),
                            value: _c.phone.isEmpty
                                ? notSet
                                : _ltr(t.digits(_c.phone)),
                            onTap: () => _edit(ProfileField.phone),
                          ),
                        ],
                      ),
                      _SectionTitle(text: t.s('preferences'), pal: pal),
                      _Card(
                        pal: pal,
                        children: [
                          _NavRow(
                            pal: pal,
                            icon: Icons.currency_exchange_rounded,
                            title: t.s('currency'),
                            trailing:
                                t.sOr('cur_short_${_c.currency}', _c.currency),
                            onTap: () => _pickCurrency(t, pal),
                          ),
                          _NavRow(
                            pal: pal,
                            icon: Icons.translate_rounded,
                            title: t.s('language'),
                            trailing: t.s('lang_name'),
                            onTap: () => _pickLanguage(t, pal),
                          ),
                          _NavRow(
                            pal: pal,
                            icon: Icons.notifications_none_rounded,
                            title: t.s('notifications'),
                            onTap: () => _push(_NotificationsPage(c: _c)),
                          ),
                          _SwitchRow(
                            pal: pal,
                            icon: Icons.dark_mode_outlined,
                            title: t.s('dark_mode'),
                            value: _c.isDarkMode,
                            onChanged: _c.setDarkMode,
                          ),
                        ],
                      ),
                      _SectionTitle(text: t.s('support'), pal: pal),
                      _Card(
                        pal: pal,
                        children: [
                          _NavRow(
                            pal: pal,
                            icon: Icons.help_outline_rounded,
                            title: t.s('help'),
                            onTap: () => _push(_HelpPage(c: _c)),
                          ),
                          _NavRow(
                            pal: pal,
                            icon: Icons.chat_bubble_outline_rounded,
                            title: t.s('contact'),
                            onTap: () => _push(_ContactPage(
                              c: _c,
                              email: widget.supportEmail,
                            )),
                          ),
                          _NavRow(
                            pal: pal,
                            icon: Icons.info_outline_rounded,
                            title: t.s('about'),
                            onTap: () => _push(_AboutPage(c: _c)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Material(
                        color: pal.card,
                        borderRadius: BorderRadius.circular(12),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _onLogout(t),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            alignment: Alignment.center,
                            child: Text(
                              t.s('logout'),
                              style: const TextStyle(
                                color: _danger,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () => _onDelete(t),
                          child: Text(
                            t.s('delete_account'),
                            style: TextStyle(color: pal.muted, fontSize: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Sub pages
// ─────────────────────────────────────────────────────────────────────────────

class _EditFieldPage extends StatefulWidget {
  final ProfileController c;
  final ProfileField field;

  const _EditFieldPage({required this.c, required this.field});

  @override
  State<_EditFieldPage> createState() => _EditFieldPageState();
}

class _EditFieldPageState extends State<_EditFieldPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _text;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.c;
    String initial;
    switch (widget.field) {
      case ProfileField.name:
        initial = c.name;
        break;
      case ProfileField.email:
        initial = c.email;
        break;
      case ProfileField.phone:
        initial = c.isArabic ? toArabicDigits(c.phone) : c.phone;
        break;
    }
    _text = TextEditingController(text: initial);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String? _validate(_T t, String? raw) {
    final v = (raw ?? '').trim();
    switch (widget.field) {
      case ProfileField.name:
        return v.isEmpty ? t.s('err_name') : null;
      case ProfileField.email:
        if (v.isEmpty) return null;
        return _emailRegex.hasMatch(v) ? null : t.s('err_email');
      case ProfileField.phone:
        if (v.isEmpty) return null;
        return _phoneRegex.hasMatch(_normalizePhone(v))
            ? null
            : t.s('err_phone');
    }
  }

  Future<void> _save(_T t) async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    await widget.c.updateField(widget.field, _text.text);
    messenger.showSnackBar(_snack(t, t.s('saved')));
    if (mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.field;
    final titleKey = field == ProfileField.name
        ? 'edit_name'
        : field == ProfileField.email
            ? 'edit_email'
            : 'edit_phone';
    final labelKey = field == ProfileField.name
        ? 'name'
        : field == ProfileField.email
            ? 'email'
            : 'phone';
    final hintKey = field == ProfileField.name
        ? 'name_hint'
        : field == ProfileField.email
            ? 'email_hint'
            : 'phone_hint';

    return _SubPage(
      c: widget.c,
      titleKey: titleKey,
      builder: (context, t, pal) {
        final isName = field == ProfileField.name;
        return Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                t.s(labelKey),
                style: TextStyle(color: pal.muted, fontSize: 13),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _text,
                autofocus: true,
                style: TextStyle(color: pal.text, fontSize: 15),
                keyboardType: field == ProfileField.email
                    ? TextInputType.emailAddress
                    : field == ProfileField.phone
                        ? TextInputType.phone
                        : TextInputType.name,
                textDirection: isName ? t.dir : TextDirection.ltr,
                textAlign: TextAlign.start,
                inputFormatters: field == ProfileField.phone
                    ? [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[0-9٠-٩۰-۹+\-\s()]'),
                        ),
                      ]
                    : null,
                decoration: InputDecoration(
                  hintText: t.digits(t.s(hintKey)),
                  hintStyle: TextStyle(color: pal.muted),
                  filled: true,
                  fillColor: pal.card,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _danger),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _danger, width: 1.5),
                  ),
                ),
                validator: (v) => _validate(t, v),
                onFieldSubmitted: (_) => _save(t),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _saving ? null : () => _save(t),
                  child: Text(t.s('save')),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NotificationsPage extends StatelessWidget {
  final ProfileController c;

  const _NotificationsPage({required this.c});

  @override
  Widget build(BuildContext context) {
    return _SubPage(
      c: c,
      titleKey: 'notifications',
      builder: (context, t, pal) {
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              t.s('notif_intro'),
              style: TextStyle(color: pal.muted, fontSize: 13),
            ),
            const SizedBox(height: 14),
            _Card(
              pal: pal,
              children: [
                _SwitchRow(
                  pal: pal,
                  title: t.s('notif_expenses'),
                  subtitle: t.s('notif_expenses_sub'),
                  value: c.notifyExpenses,
                  onChanged: (v) => c.setNotification(_Keys.notifExpenses, v),
                ),
                _SwitchRow(
                  pal: pal,
                  title: t.s('notif_budget'),
                  subtitle: t.s('notif_budget_sub'),
                  value: c.notifyBudget,
                  onChanged: (v) => c.setNotification(_Keys.notifBudget, v),
                ),
                _SwitchRow(
                  pal: pal,
                  title: t.s('notif_groups'),
                  subtitle: t.s('notif_groups_sub'),
                  value: c.notifyGroups,
                  onChanged: (v) => c.setNotification(_Keys.notifGroups, v),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _HelpPage extends StatelessWidget {
  final ProfileController c;

  const _HelpPage({required this.c});

  @override
  Widget build(BuildContext context) {
    return _SubPage(
      c: c,
      titleKey: 'help',
      builder: (context, t, pal) {
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _Card(
              pal: pal,
              children: [
                for (var i = 1; i <= 5; i++)
                  Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      shape: const Border(),
                      collapsedShape: const Border(),
                      iconColor: AppColors.primary,
                      collapsedIconColor: pal.muted,
                      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                      childrenPadding:
                          const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      title: Text(
                        t.s('faq${i}_q'),
                        style: TextStyle(
                          color: pal.text,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      children: [
                        Text(
                          t.s('faq${i}_a'),
                          style: TextStyle(
                            color: pal.muted,
                            fontSize: 13.5,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _ContactPage extends StatelessWidget {
  final ProfileController c;
  final String email;

  const _ContactPage({required this.c, required this.email});

  @override
  Widget build(BuildContext context) {
    return _SubPage(
      c: c,
      titleKey: 'contact',
      builder: (context, t, pal) {
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              t.s('contact_intro'),
              style: TextStyle(color: pal.muted, fontSize: 13.5, height: 1.5),
            ),
            const SizedBox(height: 14),
            _Card(
              pal: pal,
              children: [
                _InfoRow(
                  pal: pal,
                  icon: Icons.mail_outline_rounded,
                  label: t.s('contact_email'),
                  value: _ltr(email),
                  trailing: Icon(Icons.copy_rounded, size: 20, color: pal.muted),
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(ClipboardData(text: email));
                    messenger.showSnackBar(_snack(t, t.s('copied')));
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _AboutPage extends StatelessWidget {
  final ProfileController c;

  const _AboutPage({required this.c});

  @override
  Widget build(BuildContext context) {
    return _SubPage(
      c: c,
      titleKey: 'about',
      builder: (context, t, pal) {
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'BudgetBuddy',
                style: TextStyle(
                  color: pal.text,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                '${t.s('version')} ${t.digits(kAppVersion)}',
                style: TextStyle(color: pal.muted, fontSize: 13.5),
              ),
            ),
            const SizedBox(height: 20),
            _Card(
              pal: pal,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    t.s('about_desc'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: pal.text, fontSize: 14, height: 1.6),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Shared widgets
// ─────────────────────────────────────────────────────────────────────────────

/// بيسمع للكنترولر وبيدّي الـ builder المترجم (_T) والألوان (_Pal) وبيظبط الاتجاه
/// (RTL للعربي). أي صفحة جواه بتتغير لغتها فورًا لما اللغة تتغير.
class _Localized extends StatelessWidget {
  final ProfileController controller;
  final Widget Function(BuildContext context, _T t, _Pal pal) builder;

  const _Localized({required this.controller, required this.builder});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final t = _T(controller.isArabic);
        final pal = _Pal.of(context);
        return Directionality(
          textDirection: t.dir,
          child: builder(context, t, pal),
        );
      },
    );
  }
}

class _SubPage extends StatelessWidget {
  final ProfileController c;
  final String titleKey;
  final Widget Function(BuildContext context, _T t, _Pal pal) builder;

  const _SubPage({
    required this.c,
    required this.titleKey,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return _Localized(
      controller: c,
      builder: (context, t, pal) {
        return Scaffold(
          backgroundColor: pal.bg,
          appBar: AppBar(
            backgroundColor: pal.bg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            iconTheme: IconThemeData(color: pal.text),
            title: Text(
              t.s(titleKey),
              style: TextStyle(
                color: pal.text,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          body: SafeArea(child: builder(context, t, pal)),
        );
      },
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final String title;
  final String name;
  final bool isArabic;
  final VoidCallback onBack;

  const _ProfileHeader({
    required this.title,
    required this.name,
    required this.isArabic,
    required this.onBack,
  });

  static String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    final first = String.fromCharCode(parts.first.runes.first);
    if (parts.length == 1) return first.toUpperCase();
    final second = String.fromCharCode(parts[1].runes.first);
    return (first + second).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final pal = _Pal.of(context);
    final top = MediaQuery.of(context).padding.top;
    final curveH = 190.0 + top;
    final bowlBottom = curveH * 0.95;
    const avatar = 96.0;
    final stackH = bowlBottom + avatar / 2;
    final initials = _initials(name);

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: stackH,
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: curveH,
                child: CustomPaint(
                  painter: _HeaderPainter(
                    color: AppColors.primary,
                    shape: Colors.white.withAlpha(26),
                  ),
                ),
              ),
              Positioned(
                top: top + 4,
                left: 4,
                right: 4,
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: IconButton(
                        onPressed: onBack,
                        icon: Icon(
                          isArabic ? Icons.arrow_forward : Icons.arrow_back,
                          color: Colors.white,
                          textDirection: TextDirection.ltr,
                        ),
                      ),
                    ),
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: bowlBottom - avatar / 2,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: avatar,
                    height: avatar,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primarySoft,
                      border: Border.all(color: pal.bg, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: initials.isEmpty
                        ? const Icon(
                            Icons.person_rounded,
                            size: 48,
                            color: AppColors.primary,
                          )
                        : Text(
                            initials,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: pal.text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _HeaderPainter extends CustomPainter {
  final Color color;
  final Color shape;

  const _HeaderPainter({required this.color, required this.shape});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final base = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.78)
      ..quadraticBezierTo(w / 2, h * 1.12, 0, h * 0.78)
      ..close();

    canvas.drawPath(base, Paint()..color = color);

    canvas.save();
    canvas.clipPath(base);
    final p = Paint()..color = shape;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.18, h * 0.05),
        width: w * 0.85,
        height: h * 0.55,
      ),
      p,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.98, h * 0.5),
        width: w * 0.6,
        height: h * 0.8,
      ),
      p,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeaderPainter old) =>
      old.color != color || old.shape != shape;
}

class _SectionTitle extends StatelessWidget {
  final String text;
  final _Pal pal;

  const _SectionTitle({required this.text, required this.pal});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
      child: Text(
        text,
        style: TextStyle(
          color: pal.text,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final _Pal pal;
  final List<Widget> children;

  const _Card({required this.pal, required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: pal.card,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: pal.divider),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Chevron extends StatelessWidget {
  final _Pal pal;

  const _Chevron({required this.pal});

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Icon(
      rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
      size: 24,
      color: pal.text,
      textDirection: TextDirection.ltr,
    );
  }
}

/// صف فيه أيقونة + عنوان صغير + القيمة تحته (الاسم / الإيميل / التليفون).
class _InfoRow extends StatelessWidget {
  final _Pal pal;
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final Widget? trailing;

  const _InfoRow({
    required this.pal,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 16, color: pal.muted),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: TextStyle(color: pal.muted, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    value,
                    style: TextStyle(color: pal.text, fontSize: 15),
                  ),
                ],
              ),
            ),
            trailing ?? _Chevron(pal: pal),
          ],
        ),
      ),
    );
  }
}

/// صف أيقونة + عنوان + قيمة اختيارية + سهم (العملة / اللغة / الدعم).
class _NavRow extends StatelessWidget {
  final _Pal pal;
  final IconData icon;
  final String title;
  final String? trailing;
  final VoidCallback onTap;

  const _NavRow({
    required this.pal,
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: pal.text),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(color: pal.text, fontSize: 15),
              ),
            ),
            if (trailing != null) ...[
              Text(
                trailing!,
                style: TextStyle(color: pal.muted, fontSize: 12),
              ),
              const SizedBox(width: 10),
            ],
            _Chevron(pal: pal),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final _Pal pal;
  final IconData? icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.pal,
    required this.title,
    required this.value,
    required this.onChanged,
    this.icon,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: subtitle == null ? 8 : 12,
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: pal.text),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: pal.text, fontSize: 15),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(color: pal.muted, fontSize: 12.5),
                    ),
                  ],
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: const Color(0xFF8A93A0),
              thumbColor: WidgetStateProperty.all(Colors.white),
              trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Dialogs / sheets / snackbar
// ─────────────────────────────────────────────────────────────────────────────

class _Option {
  final String value;
  final String label;

  const _Option(this.value, this.label);
}

SnackBar _snack(_T t, String message) {
  return SnackBar(
    behavior: SnackBarBehavior.floating,
    content: Directionality(textDirection: t.dir, child: Text(message)),
  );
}

Future<bool> _confirm(
  BuildContext context, {
  required _T t,
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: t.dir,
      child: AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(t.s('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              confirmLabel,
              style: TextStyle(color: destructive ? _danger : null),
            ),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

Future<void> _showOptions(
  BuildContext context, {
  required _T t,
  required _Pal pal,
  required String title,
  required String selected,
  required List<_Option> options,
  required ValueChanged<String> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: pal.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Directionality(
      textDirection: t.dir,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(
                title,
                style: TextStyle(
                  color: pal.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final o in options)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: Text(o.label, style: TextStyle(color: pal.text)),
                trailing: o.value == selected
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () {
                  Navigator.of(ctx).pop();
                  onSelected(o.value);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}
