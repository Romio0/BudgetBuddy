import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'screens/insights_page.dart';
import 'screens/profile_page.dart';
import 'services/fire_repository.dart';
import 'theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final prefs = await SharedPreferences.getInstance();
  final savedDarkMode = prefs.getBool('isDarkMode') ?? false;
  final savedCurrency = prefs.getString('currency') ?? 'EGP';

  runApp(
    BudgetBuddyFlutterApp(
      prefs: prefs,
      initialDarkMode: savedDarkMode,
      initialCurrency: savedCurrency,
    ),
  );
}

class BudgetBuddyFlutterApp extends StatefulWidget {
  final SharedPreferences prefs;
  final bool initialDarkMode;
  final String initialCurrency;

  const BudgetBuddyFlutterApp({
    super.key,
    required this.prefs,
    required this.initialDarkMode,
    required this.initialCurrency,
  });

  @override
  State<BudgetBuddyFlutterApp> createState() => _BudgetBuddyFlutterAppState();
}

class _BudgetBuddyFlutterAppState extends State<BudgetBuddyFlutterApp> {
  late bool _isDarkMode;
  late String _currency;
  late final FirestoreInsightsRepository _repository;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.initialDarkMode;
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
      home: Builder(
        builder: (navContext) => InsightsPage(
          repository: _repository,
          userName: 'User', // TODO: هييجي من الـ Deep Link / Intent
          currency: _currency,
          onOpenProfile: () {
            Navigator.of(navContext).push(
              MaterialPageRoute(
                builder: (_) => ProfilePage(
                  userName: 'User',
                  email: '',
                  isDarkMode: _isDarkMode,
                  currency: _currency,
                  onThemeChanged: _updateTheme,
                  onCurrencyChanged: _updateCurrency,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
