import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'screens/insights_page.dart';
import 'screens/no_user_page.dart';
import 'screens/profile_page.dart';
import 'services/fire_repository.dart';
import 'services/session_service.dart';
import 'theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final prefs = await SharedPreferences.getInstance();
  final savedDarkMode = prefs.getBool('isDarkMode') ?? false;
  final savedCurrency = prefs.getString('currency') ?? 'EGP';
  final userId = await SessionService.getUserId();

  runApp(
    BudgetBuddyFlutterApp(
      prefs: prefs,
      userId: userId,
      initialDarkMode: savedDarkMode,
      initialCurrency: savedCurrency,
    ),
  );
}

class BudgetBuddyFlutterApp extends StatefulWidget {
  final SharedPreferences prefs;
  final String? userId;
  final bool initialDarkMode;
  final String initialCurrency;

  const BudgetBuddyFlutterApp({
    super.key,
    required this.prefs,
    required this.userId,
    required this.initialDarkMode,
    required this.initialCurrency,
  });

  @override
  State<BudgetBuddyFlutterApp> createState() => _BudgetBuddyFlutterAppState();
}

class _BudgetBuddyFlutterAppState extends State<BudgetBuddyFlutterApp> {
  late bool _isDarkMode;
  late String? _userId;
  late String _currency;
  late final FirestoreInsightsRepository _repository;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.initialDarkMode;
    _userId = widget.userId;
    _currency = widget.initialCurrency;
    _repository = FirestoreInsightsRepository();
  }

  Future<void> _updateTheme(bool value) async {
    setState(() => _isDarkMode = value);
    await widget.prefs.setBool('isDarkMode', value);
  }

  Future<void> _updateCurrency(String value) async {
    setState(() => _currency = value);
    await widget.prefs.setString('currency', value);
  }

  void _clearUser() => setState(() => _userId = null);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BudgetBuddy Insights',
      debugShowCheckedModeBanner: false,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.bgLight,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: AppColors.bgDark,
      ),
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    final userId = _userId;
    if (userId == null) return const NoUserPage();

    return Builder(
      builder: (navContext) => InsightsPage(
        repository: _repository,
        userId: userId,
        currency: _currency,
        onBack: () => SystemNavigator.pop(),
        onOpenProfile: (user) {
          Navigator.of(navContext).push(
            MaterialPageRoute(
              builder: (_) => ProfilePage(
                userId: user.id,
                userName: user.fullName,
                email: '',
                phone: user.phone,
                isDarkMode: _isDarkMode,
                currency: _currency,
                onThemeChanged: _updateTheme,
                onCurrencyChanged: _updateCurrency,
                onLogout: _clearUser,
                onDeleteAccount: _clearUser,
              ),
            ),
          );
        },
      ),
    );
  }
}
