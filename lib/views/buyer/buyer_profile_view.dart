import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../models/creator_listing.dart';
import '../../models/user_role.dart';
import '../../widgets/app_version_label.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/status_widgets.dart';
import '../../widgets/theme_switch.dart';
import '../about/about_screen.dart';
import '../auth/phone_login_screen.dart';
import '../auth/sign_out.dart';
import '../support/contact_sheet.dart';
import 'buyer_campaigns_view.dart';

class BuyerProfileView extends StatelessWidget {
  const BuyerProfileView({super.key, required this.onOpenCampaigns});

  final ValueChanged<CampaignSection> onOpenCampaigns;

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).session.user;
    return TabPage(
      title: 'Profile',
      children: [
        ProfileCard(
          avatar: user == null ? CreatorAvatar.curls : CreatorAvatar.forId(user.id),
          name: user == null
              ? 'Browsing as a guest'
              : (user.name.isNotEmpty ? user.name : 'Brand account'),
          detail: user == null
              ? 'Sign in to book creators and track orders.'
              : user.contact,
          extra: user != null
              ? const StatusPill(
                  'Verified',
                  tone: PillTone.green,
                  icon: Icons.check_circle_rounded,
                )
              : GradientButton(
                  label: 'Sign in',
                  compact: true,
                  onPressed: () => context.push<void>(
                    const PhoneLoginScreen(initialRole: UserRole.buyer),
                  ),
                ),
        ),
        const SizedBox(height: 12),
        const DarkModeCard(),
        const SizedBox(height: 12),
        MenuCard([
          if (user != null) ...[
            MenuItem(
              Icons.campaign_rounded,
              IconTone.orange,
              'My campaigns',
              () => onOpenCampaigns(CampaignSection.requirements),
            ),
            MenuItem(
              Icons.shopping_bag_rounded,
              IconTone.blue,
              'My orders',
              () => onOpenCampaigns(CampaignSection.orders),
            ),
          ],
          MenuItem(
            Icons.support_agent_rounded,
            IconTone.purple,
            'Contact support',
            () => showContactSheet(context),
          ),
          MenuItem(
            Icons.info_rounded,
            IconTone.green,
            'About us',
            () => context.push<void>(const AboutScreen(role: UserRole.buyer)),
          ),
          if (user != null)
            MenuItem(
              Icons.logout_rounded,
              IconTone.pink,
              'Sign out',
              () => signOut(context),
            ),
        ]),
        const AppVersionLabel(),
      ],
    );
  }
}
