import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../models/user_role.dart';
import '../../widgets/confirm_dialog.dart';
import 'phone_login_screen.dart';

/// Asks first, then ends the session and returns to sign-in with the same
/// role selected.
Future<void> signOut(BuildContext context) async {
  final confirmed = await showConfirmDialog(
    context,
    icon: Icons.logout_rounded,
    title: 'Sign out?',
    message: 'You’ll need your phone number and a new code to sign in again.',
    confirmLabel: 'Sign Out',
    destructive: true,
    featured: true,
  );
  if (!confirmed || !context.mounted) return;
  final dependencies = AppScope.of(context);
  final role = dependencies.session.role ?? UserRole.creator;
  context.resetTo(PhoneLoginScreen(initialRole: role));
  await dependencies.signOut();
}
