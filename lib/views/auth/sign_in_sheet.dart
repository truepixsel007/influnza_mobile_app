import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_role.dart';
import '../../widgets/gradient_button.dart';
import 'phone_login_screen.dart';

/// Asks a guest buyer to sign in before an action that needs an account.
Future<void> showBuyerSignInSheet(
  BuildContext context, {
  required String title,
  required String message,
}) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (sheetContext) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: sheetContext.text.headlineSmall),
        const SizedBox(height: 6),
        Text(message, style: sheetContext.text.bodyMedium.muted),
        const SizedBox(height: 20),
        GradientButton(
          label: 'Sign in with phone',
          onPressed: () {
            Navigator.pop(sheetContext);
            context.push<void>(
              const PhoneLoginScreen(initialRole: UserRole.buyer),
            );
          },
        ),
      ],
    ),
  ),
);
