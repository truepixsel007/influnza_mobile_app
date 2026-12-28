import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../models/app_user.dart';
import '../../models/creator_listing.dart';
import '../../models/user_role.dart';
import '../../viewmodels/base_view_model.dart';
import '../../widgets/app_version_label.dart';
import '../../widgets/form_sheet.dart';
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

  Future<void> _editProfile(BuildContext context, AppUser user) async {
    final AppDependencies(:auth, :session) = AppScope.of(context);
    final saved = await showFormSheet(
      context,
      title: 'Your profile',
      message: 'This is the name on your brand account.',
      submitLabel: 'Save profile',
      fields: [
        FormFieldSpec(
          key: 'name',
          label: 'Name',
          hint: 'Your name or brand name',
          initial: user.name,
          capitalization: TextCapitalization.words,
          maxLength: 80,
          validator: Validators.name,
        ),
      ],
      onSubmit: (values) async {
        final name = values['name']!.trim();
        if (name == user.name.trim()) return null;
        return attempt(
          () async => session.updateUser(await auth.updateName(name)),
        );
      },
    );
    if (saved && context.mounted) context.showMessage('Profile saved.');
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).session.user;
    return TabPage(
      title: 'Profile',
      children: [
        ProfileCard(
          onEdit: user == null ? null : () => _editProfile(context, user),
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
