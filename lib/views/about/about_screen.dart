import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_role.dart';
import '../../widgets/app_art.dart';
import '../../widgets/app_background.dart';
import '../../widgets/app_version_label.dart';
import '../../widgets/brand.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/section_header.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/soft_card.dart';
import '../support/contact_sheet.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/motion.dart';

typedef _Point = ({IconData icon, IconTone tone, String title, String detail});

const Map<UserRole, List<_Point>> _steps = {
  UserRole.creator: [
    (
      icon: Icons.sell_rounded,
      tone: IconTone.pink,
      title: 'Set your price',
      detail: 'List Reels, Stories and posts at your own rate.',
    ),
    (
      icon: Icons.campaign_rounded,
      tone: IconTone.purple,
      title: 'Get booked',
      detail: 'Accept bookings or apply to brand campaigns.',
    ),
    (
      icon: Icons.account_balance_wallet_rounded,
      tone: IconTone.green,
      title: 'Get paid',
      detail: 'Deliver the post and your money is released.',
    ),
  ],
  UserRole.buyer: [
    (
      icon: Icons.person_search_rounded,
      tone: IconTone.blue,
      title: 'Find a creator',
      detail: 'Search by niche or city, or post what you need.',
    ),
    (
      icon: Icons.lock_rounded,
      tone: IconTone.purple,
      title: 'Book safely',
      detail: 'Pay in the app at a price you see upfront.',
    ),
    (
      icon: Icons.task_alt_rounded,
      tone: IconTone.green,
      title: 'Approve the post',
      detail: 'Check the draft first, then it goes live.',
    ),
  ],
};

const List<_Point> _promises = [
  (
    icon: Icons.verified_rounded,
    tone: IconTone.purple,
    title: 'Verified creators',
    detail: 'We check every profile.',
  ),
  (
    icon: Icons.currency_rupee_rounded,
    tone: IconTone.orange,
    title: 'Clear prices',
    detail: 'Know the cost before you book.',
  ),
  (
    icon: Icons.shield_rounded,
    tone: IconTone.green,
    title: 'Safe payments',
    detail: 'Money is held until delivery.',
  ),
  (
    icon: Icons.visibility_off_rounded,
    tone: IconTone.blue,
    title: 'Private details',
    detail: 'Contacts stay hidden until payment.',
  ),
];

/// What INFLUNZA is, how it works for each side, and how to reach us.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key, required this.role});

  /// The side whose steps show first.
  final UserRole role;

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late UserRole _role = widget.role;

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBodyBehindAppBar: true,
    appBar: AppBar(title: const Text('About us')),
    body: AppBackground(
      child: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: EntranceList(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              12 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              const _Hero(),
              const SectionHeader('How it works'),
              SegmentedTabs<UserRole>(
                values: UserRole.values,
                selected: _role,
                labelOf: (role) =>
                    role == UserRole.creator ? 'For creators' : 'For brands',
                onSelected: (role) => setState(() => _role = role),
              ),
              const SizedBox(height: 10),
              SoftCard(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: _Steps(_steps[_role]!, key: ValueKey(_role)),
                ),
              ),
              const SectionHeader('Why you can trust us'),
              for (var i = 0; i < _promises.length; i += 2) ...[
                if (i > 0) const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _PromiseCard(_promises[i])),
                      const SizedBox(width: 10),
                      Expanded(child: _PromiseCard(_promises[i + 1])),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              MenuCard([
                MenuItem(
                  Icons.support_agent_rounded,
                  IconTone.pink,
                  'Contact us',
                  () => showContactSheet(context),
                  detail: 'Questions or feedback? Send us a message.',
                ),
              ]),
              const AppVersionLabel(),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The brand and what it is in one sentence, beside the 3D artwork.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) => GlassPanel(
    borderRadius: BorderRadius.circular(AppRadii.hero),
    gradient: context.colors.heroGradient,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.hero),
      child: Stack(
        children: [
          const Positioned(
            right: 4,
            top: 10,
            bottom: 0,
            width: 138,
            child: ArtImage(
              AppAssets.creatorCelebration,
              alignment: Alignment.bottomRight,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 142, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: BrandLockup(tagline: 'Connect. Collaborate.'),
                ),
                const SizedBox(height: 10),
                Text(
                  'The simple way for brands and Instagram creators to work '
                  'together.',
                  style: context.text.bodyMedium?.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Numbered steps, one under the other, joined by a line.
class _Steps extends StatelessWidget {
  const _Steps(this.steps, {super.key});

  final List<_Point> steps;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, step) in steps.indexed)
        MergeSemantics(
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    GlossyIcon(step.icon, tone: step.tone, size: 36),
                    if (i < steps.length - 1)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: context.colors.outline,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: i < steps.length - 1 ? 14 : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}. ${step.title}',
                          style: context.text.titleMedium,
                        ),
                        Text(
                          step.detail,
                          style: context.text.bodySmall.muted(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _PromiseCard extends StatelessWidget {
  const _PromiseCard(this.promise);

  final _Point promise;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: SoftCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlossyIcon(promise.icon, tone: promise.tone, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(promise.title, style: context.text.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(promise.detail, style: context.text.bodySmall.muted(context)),
        ],
      ),
    ),
  );
}
