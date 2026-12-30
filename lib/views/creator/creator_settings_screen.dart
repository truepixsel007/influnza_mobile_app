import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../models/user_role.dart';
import '../../widgets/app_background.dart';
import '../../widgets/app_version_label.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/motion.dart';
import '../../widgets/theme_switch.dart';
import '../about/about_screen.dart';
import '../auth/sign_out.dart';
import '../support/contact_sheet.dart';

/// What concerns the app rather than the creator's work: its look, help and
/// signing out. Opened from the gear on the profile.
class CreatorSettingsScreen extends StatelessWidget {
  const CreatorSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBodyBehindAppBar: true,
    appBar: AppBar(title: const Text('Settings')),
    body: AppBackground(
      child: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: EntranceList(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              MediaQuery.paddingOf(context).bottom + 24,
            ),
            children: [
              MenuCard(
                header: const DarkModeRow(),
                [
                  MenuItem(
                    Icons.support_agent_rounded,
                    IconTone.blue,
                    'Contact support',
                    () => showContactSheet(context),
                  ),
                  MenuItem(
                    Icons.info_rounded,
                    IconTone.green,
                    'About us',
                    () => context.push<void>(
                      const AboutScreen(role: UserRole.creator),
                    ),
                  ),
                  MenuItem(
                    Icons.logout_rounded,
                    IconTone.pink,
                    'Sign out',
                    () => signOut(context),
                  ),
                ],
              ),
              const AppVersionLabel(),
            ],
          ),
        ),
      ),
    ),
  );
}
