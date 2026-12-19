import 'package:flutter/widgets.dart';

import '../../models/app_user.dart';
import '../../models/user_role.dart';
import '../buyer/buyer_home_screen.dart';
import '../creator/creator_home_screen.dart';
import '../verification/creator_setup_screen.dart';

/// Where a user lands once signed in. A new creator sets up their profile
/// first; everyone else goes to their home.
Widget homeFor(AppUser user, {bool isNewAccount = false}) => switch (user.role) {
  UserRole.creator when isNewAccount => const CreatorSetupScreen(),
  UserRole.creator => const CreatorHomeScreen(),
  UserRole.buyer => const BuyerHomeScreen(),
};
