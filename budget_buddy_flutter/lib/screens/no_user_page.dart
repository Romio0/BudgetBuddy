import 'package:flutter/material.dart';
import '../l10n/app_text.dart';
import '../theme/app_colors.dart';

class NoUserPage extends StatelessWidget {
  final AppText text;

  const NoUserPage({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded,
                    size: 56, color: AppColors.primary),
                const SizedBox(height: 16),
                Text(
                  text('No user signed in'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  text('Log in to BudgetBuddy and open Insights from there.'),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
