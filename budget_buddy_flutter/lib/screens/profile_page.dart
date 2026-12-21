import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class ProfilePage extends StatelessWidget {
  final String userName;
  final String email;
  final bool isDarkMode;
  final String currency;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<String> onCurrencyChanged;

  const ProfilePage({
    super.key,
    required this.userName,
    required this.email,
    required this.isDarkMode,
    required this.currency,
    required this.onThemeChanged,
    required this.onCurrencyChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('$userName ($email)'),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('Dark Mode'),
            activeColor: AppColors.primary,
            value: isDarkMode,
            onChanged: onThemeChanged,
          ),
          ListTile(
            title: const Text('Currency'),
            trailing: DropdownButton<String>(
              value: currency,
              items: const [
                DropdownMenuItem(value: 'EGP', child: Text('EGP')),
                DropdownMenuItem(value: 'USD', child: Text('USD')),
              ],
              onChanged: (val) {
                if (val != null) onCurrencyChanged(val);
              },
            ),
          ),
        ],
      ),
    );
  }
}
