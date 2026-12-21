import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_colors.dart';

// صفحة الـ Profile
// ملحوظة: الـ constructor زي ما هو (نفس الـ parameters) علشان main.dart يفضل شغال
// الاسم والإيميل والرقم واللغة والإشعارات بتتحفظ في SharedPreferences جوه الصفحة نفسها
class ProfilePage extends StatefulWidget {
  final String userName;
  final String email;
  final String phone;
  final bool isDarkMode;
  final String currency;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<String> onCurrencyChanged;

  // اختيارية: لو حد عايز يعرف لما المستخدم يعدّل (مش لازم تتبعت)
  final ValueChanged<String>? onNameChanged;
  final ValueChanged<String>? onEmailChanged;
  final ValueChanged<String>? onPhoneChanged;

  const ProfilePage({
    super.key,
    required this.userName,
    required this.email,
    this.phone = '',
    required this.isDarkMode,
    required this.currency,
    required this.onThemeChanged,
    required this.onCurrencyChanged,
    this.onNameChanged,
    this.onEmailChanged,
    this.onPhoneChanged,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

// لون زرار الـ Logout
const Color _orange = Color(0xFFE8531E);

// مفاتيح التخزين
const String _kName = 'profile_name';
const String _kEmail = 'profile_email';
const String _kPhone = 'profile_phone';
const String _kLanguage = 'profile_language';
const String _kNotifDaily = 'profile_notif_daily';
const String _kNotifBudget = 'profile_notif_budget';
const String _kNotifGroup = 'profile_notif_group';

class _ProfilePageState extends State<ProfilePage> {
  // نسخ محلية علشان الشاشة تتحدث فورًا لما المستخدم يغيّر
  late bool _isDark;
  late String _currency;
  late String _name;
  late String _email;
  late String _phone;
  String _language = 'English';

  // الإشعارات
  bool _notifDaily = true;
  bool _notifBudget = true;
  bool _notifGroup = true;

  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    _isDark = widget.isDarkMode;
    _currency = widget.currency;
    _name = widget.userName;
    _email = widget.email;
    _phone = widget.phone;
    _loadSaved();
  }

  // قراءة اللي اتحفظ قبل كده
  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    if (!mounted) return;
    setState(() {
      _name = prefs.getString(_kName) ?? _name;
      _email = prefs.getString(_kEmail) ?? _email;
      _phone = prefs.getString(_kPhone) ?? _phone;
      _language = prefs.getString(_kLanguage) ?? _language;
      _notifDaily = prefs.getBool(_kNotifDaily) ?? true;
      _notifBudget = prefs.getBool(_kNotifBudget) ?? true;
      _notifGroup = prefs.getBool(_kNotifGroup) ?? true;
    });
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------------------------------------------------------------
  // تعديل الاسم / الإيميل / الرقم
  // ---------------------------------------------------------------
  void _editField({
    required String title,
    required String oldValue,
    required TextInputType keyboard,
    required String? Function(String) validator,
    required ValueChanged<String> onSave,
  }) {
    final controller = TextEditingController(text: oldValue);
    String? error;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text('Edit $title'),
              content: TextField(
                controller: controller,
                keyboardType: keyboard,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: title,
                  errorText: error,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    final value = controller.text.trim();
                    final problem = validator(value);
                    if (problem != null) {
                      setDialogState(() => error = problem);
                      return;
                    }
                    onSave(value);
                    Navigator.pop(ctx);
                    _showMessage('$title updated');
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _editName() {
    _editField(
      title: 'Name',
      oldValue: _name,
      keyboard: TextInputType.name,
      validator: (v) => v.isEmpty ? 'Name can not be empty' : null,
      onSave: (v) {
        setState(() => _name = v);
        _prefs?.setString(_kName, v);
        widget.onNameChanged?.call(v);
      },
    );
  }

  void _editEmail() {
    _editField(
      title: 'Email',
      oldValue: _email,
      keyboard: TextInputType.emailAddress,
      validator: (v) {
        if (v.isEmpty) return 'Email can not be empty';
        if (!v.contains('@') || !v.contains('.')) return 'Enter a valid email';
        return null;
      },
      onSave: (v) {
        setState(() => _email = v);
        _prefs?.setString(_kEmail, v);
        widget.onEmailChanged?.call(v);
      },
    );
  }

  void _editPhone() {
    _editField(
      title: 'Phone Number',
      oldValue: _phone,
      keyboard: TextInputType.phone,
      validator: (v) {
        if (v.isEmpty) return 'Phone number can not be empty';
        if (v.length < 8) return 'Phone number is too short';
        return null;
      },
      onSave: (v) {
        setState(() => _phone = v);
        _prefs?.setString(_kPhone, v);
        widget.onPhoneChanged?.call(v);
      },
    );
  }

  // ---------------------------------------------------------------
  // اختيار من قايمة (العملة / اللغة)
  // ---------------------------------------------------------------
  void _pickOption({
    required String title,
    required List<String> options,
    required String selected,
    required ValueChanged<String> onPick,
  }) {
    showDialog(
      context: context,
      builder: (ctx) {
        return SimpleDialog(
          title: Text(title),
          children: [
            for (final option in options)
              SimpleDialogOption(
                onPressed: () {
                  onPick(option);
                  Navigator.pop(ctx);
                },
                child: Row(
                  children: [
                    Expanded(child: Text(option)),
                    if (option == selected)
                      const Icon(Icons.check, color: AppColors.primary),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  void _pickCurrency() {
    _pickOption(
      title: 'Currency',
      options: ['EGP', 'USD'],
      selected: _currency,
      onPick: (c) {
        setState(() => _currency = c);
        widget.onCurrencyChanged(c);
      },
    );
  }

  void _pickLanguage() {
    _pickOption(
      title: 'Language',
      options: ['English', 'العربية'],
      selected: _language,
      onPick: (l) {
        setState(() => _language = l);
        _prefs?.setString(_kLanguage, l);
        _showMessage('Language saved: $l');
      },
    );
  }

  // ---------------------------------------------------------------
  // الإشعارات
  // ---------------------------------------------------------------
  void _openNotifications() {
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Notifications'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Daily reminder'),
                    value: _notifDaily,
                    activeColor: AppColors.primary,
                    onChanged: (v) {
                      setDialogState(() => _notifDaily = v);
                      setState(() {});
                      _prefs?.setBool(_kNotifDaily, v);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Budget alerts'),
                    value: _notifBudget,
                    activeColor: AppColors.primary,
                    onChanged: (v) {
                      setDialogState(() => _notifBudget = v);
                      setState(() {});
                      _prefs?.setBool(_kNotifBudget, v);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Group expense updates'),
                    value: _notifGroup,
                    activeColor: AppColors.primary,
                    onChanged: (v) {
                      setDialogState(() => _notifGroup = v);
                      setState(() {});
                      _prefs?.setBool(_kNotifGroup, v);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------
  // Support
  // ---------------------------------------------------------------
  void _openFaqs() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _FaqPage()),
    );
  }

  void _openContactSupport() {
    final subjectController = TextEditingController();
    final messageController = TextEditingController();
    String? error;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              // علشان الكيبورد ما يغطيش الخانات
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Contact Support',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: subjectController,
                    decoration: const InputDecoration(
                      labelText: 'Subject',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: messageController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: 'Message',
                      border: const OutlineInputBorder(),
                      errorText: error,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        if (subjectController.text.trim().isEmpty ||
                            messageController.text.trim().isEmpty) {
                          setSheetState(
                              () => error = 'Please fill the subject and message');
                          return;
                        }
                        // TODO: هنا الربط مع الـ backend لو اتعمل
                        Navigator.pop(ctx);
                        _showMessage('Your message was sent');
                      },
                      child: const Text('Send'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'BudgetBuddy',
      applicationVersion: '1.0.0',
      applicationIcon: const Icon(
        Icons.account_balance_wallet_outlined,
        color: AppColors.primary,
        size: 36,
      ),
      children: const [
        SizedBox(height: 8),
        Text('Track shared expenses and keep group spending transparent.'),
      ],
    );
  }

  // ---------------------------------------------------------------
  // Logout / Delete Account
  // ---------------------------------------------------------------
  Future<void> _clearSavedProfile() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    for (final key in [
      _kName,
      _kEmail,
      _kPhone,
      _kLanguage,
      _kNotifDaily,
      _kNotifBudget,
      _kNotifGroup,
    ]) {
      await prefs.remove(key);
    }
  }

  void _confirm({
    required String title,
    required String message,
    required String doneMessage,
  }) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _clearSavedProfile();
                if (!mounted) return;
                // نرجع للصفحة اللي قبلها ونظهر رسالة
                final messenger = ScaffoldMessenger.of(context);
                Navigator.of(context).maybePop();
                messenger.showSnackBar(SnackBar(content: Text(doneMessage)));
              },
              child: Text(title, style: const TextStyle(color: _orange)),
            ),
          ],
        );
      },
    );
  }

  void _logout() {
    _confirm(
      title: 'Logout',
      message: 'Are you sure you want to logout?',
      doneMessage: 'You have been logged out',
    );
  }

  void _deleteAccount() {
    _confirm(
      title: 'Delete Account',
      message: 'This will delete your saved profile data. Are you sure?',
      doneMessage: 'Account data deleted',
    );
  }

  // ---------------------------------------------------------------
  // الشاشة
  // ---------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    final bg = dark ? AppColors.bgDark : AppColors.surfaceLight;
    final cardColor = dark ? AppColors.cardDark : AppColors.cardLight;
    final dividerColor = dark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = dark ? AppColors.textLight : AppColors.textDark;
    final mutedColor = dark ? AppColors.textMutedDark : AppColors.textMuted;

    return Scaffold(
      backgroundColor: bg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ===== الهيدر الأخضر + الصورة =====
            _buildHeader(context, textColor),

            const SizedBox(height: 12),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ===== بيانات المستخدم =====
                  _SectionCard(
                    color: cardColor,
                    dividerColor: dividerColor,
                    children: [
                      _InfoTile(
                        icon: Icons.person_outline,
                        label: 'Name',
                        value: _name.isEmpty ? '-' : _name,
                        textColor: textColor,
                        mutedColor: mutedColor,
                        onTap: _editName,
                      ),
                      _InfoTile(
                        icon: Icons.mail_outline,
                        label: 'Email',
                        value: _email.isEmpty ? '-' : _email,
                        textColor: textColor,
                        mutedColor: mutedColor,
                        onTap: _editEmail,
                      ),
                      _InfoTile(
                        icon: Icons.phone_outlined,
                        label: 'Phone Number',
                        value: _phone.isEmpty ? '-' : _phone,
                        textColor: textColor,
                        mutedColor: mutedColor,
                        onTap: _editPhone,
                      ),
                    ],
                  ),

                  // ===== Preferences =====
                  _SectionTitle(title: 'Preferences', color: textColor),
                  _SectionCard(
                    color: cardColor,
                    dividerColor: dividerColor,
                    children: [
                      _SettingTile(
                        icon: Icons.currency_exchange,
                        title: 'Currency',
                        trailingText: _currency,
                        textColor: textColor,
                        mutedColor: mutedColor,
                        onTap: _pickCurrency,
                      ),
                      _SettingTile(
                        icon: Icons.translate,
                        title: 'Language',
                        trailingText: _language,
                        textColor: textColor,
                        mutedColor: mutedColor,
                        onTap: _pickLanguage,
                      ),
                      _SettingTile(
                        icon: Icons.notifications_none,
                        title: 'Notifications',
                        textColor: textColor,
                        mutedColor: mutedColor,
                        onTap: _openNotifications,
                      ),
                      // Dark mode فيه Switch بدل السهم
                      ListTile(
                        leading: Icon(Icons.dark_mode_outlined,
                            size: 22, color: textColor),
                        title: Text('Dark Mode',
                            style: TextStyle(fontSize: 15, color: textColor)),
                        trailing: Switch(
                          value: _isDark,
                          activeColor: AppColors.primary,
                          onChanged: (value) {
                            setState(() => _isDark = value);
                            widget.onThemeChanged(value);
                          },
                        ),
                      ),
                    ],
                  ),

                  // ===== Support =====
                  _SectionTitle(title: 'Support', color: textColor),
                  _SectionCard(
                    color: cardColor,
                    dividerColor: dividerColor,
                    children: [
                      _SettingTile(
                        icon: Icons.help_outline,
                        title: 'Help & FAQs',
                        textColor: textColor,
                        mutedColor: mutedColor,
                        onTap: _openFaqs,
                      ),
                      _SettingTile(
                        icon: Icons.chat_bubble_outline,
                        title: 'Contact Support',
                        textColor: textColor,
                        mutedColor: mutedColor,
                        onTap: _openContactSupport,
                      ),
                      _SettingTile(
                        icon: Icons.info_outline,
                        title: 'About App',
                        textColor: textColor,
                        mutedColor: mutedColor,
                        onTap: _openAbout,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ===== Logout =====
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: cardColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _logout,
                      child: const Text(
                        'Logout',
                        style: TextStyle(color: _orange, fontSize: 15),
                      ),
                    ),
                  ),

                  // ===== Delete Account =====
                  Center(
                    child: TextButton(
                      onPressed: _deleteAccount,
                      child: Text(
                        'Delete Account',
                        style: TextStyle(color: mutedColor, fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // الهيدر: خلفية خضراء منحنية + سهم رجوع + عنوان + صورة واسم
  Widget _buildHeader(BuildContext context, Color textColor) {
    return SizedBox(
      height: 270,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          // الخلفية الخضراء المنحنية
          ClipPath(
            clipper: _CurveClipper(),
            child: Container(
              height: 200,
              width: double.infinity,
              color: AppColors.primary,
            ),
          ),

          // سهم الرجوع + العنوان
          SafeArea(
            child: SizedBox(
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                  ),
                  const Text(
                    'Profile',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // الصورة + الاسم
          Positioned(
            top: 95,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 8),
                    ],
                  ),
                  child: const CircleAvatar(
                    radius: 50,
                    backgroundColor: AppColors.primarySoft,
                    // مفيش صورة في الـ assets دلوقتي فبستخدم أيقونة
                    child: Icon(Icons.person,
                        size: 56, color: AppColors.primary),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// صفحة الأسئلة الشائعة
class _FaqPage extends StatelessWidget {
  const _FaqPage();

  @override
  Widget build(BuildContext context) {
    const faqs = [
      [
        'How do I add an expense?',
        'Open your group and tap the add button, then enter the amount and who paid.',
      ],
      [
        'How is the bill split between members?',
        'The expense is split between the selected members, and each one sees what he owes.',
      ],
      [
        'How do I change the currency?',
        'Go to Profile > Preferences > Currency and choose EGP or USD.',
      ],
      [
        'Can I use the app in dark mode?',
        'Yes, turn on Dark Mode from Profile > Preferences.',
      ],
      [
        'How can I contact support?',
        'Go to Profile > Support > Contact Support and send us a message.',
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & FAQs'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final item in faqs)
            ExpansionTile(
              title: Text(item[0]),
              childrenPadding:
                  const EdgeInsets.only(left: 16, right: 16, bottom: 12),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(item[1])],
            ),
        ],
      ),
    );
  }
}

// بيعمل القوس اللي تحت الهيدر الأخضر
class _CurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 40);
    path.quadraticBezierTo(
      size.width / 2,
      size.height + 40,
      size.width,
      size.height - 40,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// عنوان القسم (Preferences / Support)
class _SectionTitle extends StatelessWidget {
  final String title;
  final Color color;

  const _SectionTitle({required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(title, style: TextStyle(fontSize: 15, color: color)),
    );
  }
}

// كارت رمادي فيه مجموعة عناصر بينهم خط فاصل
class _SectionCard extends StatelessWidget {
  final Color color;
  final Color dividerColor;
  final List<Widget> children;

  const _SectionCard({
    required this.color,
    required this.dividerColor,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (int i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (i != children.length - 1) {
        items.add(Divider(height: 1, thickness: 1, color: dividerColor));
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: items),
    );
  }
}

// عنصر بيانات: أيقونة + عنوان صغير + القيمة + سهم
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color textColor;
  final Color mutedColor;
  final VoidCallback onTap;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.textColor,
    required this.mutedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 16, color: mutedColor),
                      const SizedBox(width: 6),
                      Text(label,
                          style: TextStyle(fontSize: 12, color: mutedColor)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(value,
                      style: TextStyle(fontSize: 15, color: textColor)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: textColor),
          ],
        ),
      ),
    );
  }
}

// عنصر إعدادات: أيقونة + عنوان + (نص على اليمين اختياري) + سهم
class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailingText;
  final Color textColor;
  final Color mutedColor;
  final VoidCallback onTap;

  const _SettingTile({
    required this.icon,
    required this.title,
    this.trailingText,
    required this.textColor,
    required this.mutedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, size: 22, color: textColor),
      title: Text(title, style: TextStyle(fontSize: 15, color: textColor)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            Text(trailingText!,
                style: TextStyle(fontSize: 12, color: mutedColor)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, color: textColor),
        ],
      ),
    );
  }
}
