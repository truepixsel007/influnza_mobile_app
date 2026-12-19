import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../models/user_role.dart';
import 'phone_login_screen.dart';

/// Ends the session and returns to sign-in with the same role selected.
Future<void> signOut(BuildContext context) async {
  final dependencies = AppScope.of(context);
  final role = dependencies.session.role ?? UserRole.creator;
  context.resetTo(PhoneLoginScreen(initialRole: role));
  await dependencies.signOut();
}
