import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_assets.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/network/api_logger.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/validators.dart';
import '../../models/creator_profile.dart';
import '../../models/verification_step.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/creator_setup_view_model.dart';
import '../../widgets/app_art.dart';
import '../../widgets/app_background.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_widgets.dart';
import '../creator/creator_home_screen.dart';
import '../creator/profile_sheet.dart';
import '../creator/service_sheet.dart';
import '../../widgets/glass_sheet.dart';

/// What a creator finishes before brands can find them: Instagram, profile
/// details, a service and a bank account, then admin review. Can be left and
/// finished later.
class CreatorSetupScreen extends StatefulWidget {
  const CreatorSetupScreen({super.key});

  @override
  State<CreatorSetupScreen> createState() => _CreatorSetupScreenState();
}

class _CreatorSetupScreenState extends State<CreatorSetupScreen>
    with WidgetsBindingObserver {
  /// Owned by the session, so it is not disposed here.
  late final CreatorSetupViewModel _viewModel = AppScope.of(
    context,
  ).creatorSetup()..load();
  bool _awaitingInstagram = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from the browser after connecting Instagram.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _awaitingInstagram) {
      _awaitingInstagram = false;
      _viewModel.refreshInstagram();
    }
  }

  /// Goes back to the home that opened this screen, or opens it fresh when
  /// this screen is part of sign-up.
  void _openHome() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) return navigator.pop();
    context.resetTo(const CreatorHomeScreen());
  }

  Future<void> _submit() async {
    final error = await _viewModel.submit();
    if (!mounted) return;
    if (error != null) context.showMessage(error);
  }

  Future<void> _openStep(VerificationStep step) async {
    switch (step) {
      case VerificationStep.instagram:
        await _instagramOptions();
      case VerificationStep.profile:
        final saved = await showProfileSheet(
          context,
          catalog: _viewModel.catalog,
          profile: _viewModel.profile,
          onSave: _viewModel.saveProfile,
        );
        if (saved && mounted) context.showMessage('Profile saved.');
      case VerificationStep.service:
        final saved = await showServiceSheet(
          context,
          categories: _viewModel.catalog.categories,
          onSave: _viewModel.addService,
        );
        if (saved && mounted) context.showMessage('Service added.');
      case VerificationStep.bank:
        await showFormSheet(
          context,
          title: 'Add your bank account',
          message:
              'Payments for your bookings go to this account. '
              'UPI isn’t supported yet.',
          submitLabel: 'Save account',
          fields: [
            const FormFieldSpec(
              key: 'name',
              label: 'Account holder name',
              validator: Validators.name,
              capitalization: TextCapitalization.words,
            ),
            FormFieldSpec(
              key: 'account',
              label: 'Account number',
              validator: Validators.account,
              keyboardType: TextInputType.number,
              formatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 18,
            ),
            const FormFieldSpec(
              key: 'ifsc',
              label: 'IFSC code',
              hint: 'HDFC0001234',
              validator: Validators.ifsc,
              capitalization: TextCapitalization.characters,
              maxLength: 11,
            ),
          ],
          onSubmit: (values) => _viewModel.savePayout(
            holderName: values['name']!.trim(),
            accountNumber: values['account']!.trim(),
            ifsc: values['ifsc']!.trim().toUpperCase(),
          ),
        );
    }
  }

  Future<void> _instagramOptions() => showGlassSheet<void>(
    context,
    builder: (sheetContext) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Verify Instagram', style: sheetContext.text.headlineSmall),
          const SizedBox(height: 6),
          Text(
            _viewModel.instagram.summary,
            style: sheetContext.text.bodyMedium.muted(sheetContext),
          ),
          const SizedBox(height: 14),
          MenuCard([
            MenuItem(
              Icons.photo_camera_rounded,
              IconTone.pink,
              'Connect with Instagram',
              () {
                Navigator.pop(sheetContext);
                _connectInstagram();
              },
              detail: 'Needs a professional account',
            ),
            MenuItem(
              Icons.fact_check_rounded,
              IconTone.blue,
              'Ask for a manual check',
              () {
                Navigator.pop(sheetContext);
                _manualCheck();
              },
              detail: 'If Instagram won’t connect',
            ),
            MenuItem(
              Icons.refresh_rounded,
              IconTone.purple,
              'Check status again',
              () {
                Navigator.pop(sheetContext);
                _viewModel.refreshInstagram();
              },
            ),
          ]),
        ],
      ),
    ),
  );

  Future<void> _connectInstagram() async {
    final url = await _viewModel.instagramConnectUrl();
    if (url == null || !mounted) return;
    _awaitingInstagram = true;
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _awaitingInstagram = false;
      context.showMessage(
        'Couldn’t open Instagram. Try a manual check instead.',
      );
    }
  }

  Future<void> _manualCheck() => showFormSheet(
    context,
    title: 'Manual check',
    message:
        'Our team checks your account by hand. This can take a day or two.',
    submitLabel: 'Send for checking',
    fields: [
      const FormFieldSpec(
        key: 'handle',
        label: 'Instagram handle',
        hint: '@your.handle',
        validator: Validators.instagramHandle,
      ),
      FormFieldSpec(
        key: 'followers',
        label: 'Followers',
        hint: '12000',
        validator: Validators.count,
        keyboardType: TextInputType.number,
        formatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 9,
      ),
      const FormFieldSpec(
        key: 'note',
        label: 'Note for our team (optional)',
        hint: 'Insights screenshots available on request',
        validator: _optional,
        capitalization: TextCapitalization.sentences,
        maxLines: 2,
        maxLength: 300,
      ),
    ],
    onSubmit: (values) => _viewModel.requestManualVerification(
      handle: values['handle']!.trim(),
      followers: int.parse(values['followers']!.trim()),
      note: values['note'],
    ),
  );

  static String? _optional(String? _) => null;

  @override
  Widget build(BuildContext context) => PopScope(
    // During sign-up nothing is under this screen. Back then does what "Do
    // this later" does, instead of closing the app.
    canPop: Navigator.of(context).canPop(),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _openHome();
    },
    child: Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ResponsiveBody(
            maxWidth: 520,
            child: ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 420),
                child: switch (_viewModel.status) {
                  LoadStatus.loading => const SkeletonPage(
                    padding: EdgeInsets.fromLTRB(24, 56, 24, 0),
                    children: [
                      Bone(share: 0.7, height: 24),
                      SizedBox(height: 12),
                      Bone(share: 0.9),
                      SizedBox(height: 28),
                      BoneRowsCard(count: 5, trailing: 0),
                    ],
                  ),
                  LoadStatus.failed => LoadFailedView(
                    message: _viewModel.error,
                    onRetry: _viewModel.load,
                  ),
                  LoadStatus.ready =>
                    _viewModel.isSubmitted
                        ? _buildSubmitted(context)
                        : _buildSteps(context),
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildSteps(BuildContext context) {
    final total = _viewModel.steps.length;
    final profile = _viewModel.profile;
    return Column(
      key: const ValueKey('steps'),
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: ApiLogger.screens.onRefresh(_viewModel.load),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _openHome,
                    child: const Text('Do this later'),
                  ),
                ),
                Text('Set up your profile', style: context.text.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'Finish these steps, then send your profile for review to '
                  'appear in search and get paid.',
                  style: context.text.bodyLarge.muted(context),
                ),
                if (profile != null &&
                    (profile.status == ProfileStatus.changesRequested ||
                        profile.status == ProfileStatus.rejected)) ...[
                  const SizedBox(height: 14),
                  NoticeBanner(
                    profile.reviewNote ??
                        '${profile.status.label}. Update your details and submit again.',
                    icon: Icons.info_outline_rounded,
                    tone: PillTone.amber,
                  ),
                ],
                const SizedBox(height: 20),
                SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_viewModel.completed} of $total complete',
                        style: context.text.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      _ProgressBar(_viewModel.progress),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (final step in _viewModel.steps)
                  _StepCard(
                    step: step,
                    state: _viewModel.stateOf(step),
                    onTap: () => _openStep(step),
                  ),
                if (profile != null &&
                    profile.checklist.any((i) => !i.done)) ...[
                  Text('Still needed', style: context.text.titleMedium),
                  const SizedBox(height: 6),
                  for (final item in profile.checklist.where((i) => !i.done))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Icon(
                            Icons.radio_button_unchecked_rounded,
                            size: 16,
                            color: context.colors.muted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.label,
                              style: context.text.bodyMedium.muted(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
          child: GradientButton(
            label: 'Submit for review',
            isLoading: _viewModel.isSubmitting,
            onPressed: _viewModel.isComplete ? _submit : null,
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitted(BuildContext context) {
    final status = _viewModel.profile!.status;
    final approved = status == ProfileStatus.approved;
    return Center(
      key: const ValueKey('submitted'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const ArtImage(AppAssets.creatorCelebration, height: 260),
            const SizedBox(height: 18),
            StatusPill(
              status.label,
              tone: approved ? PillTone.green : PillTone.amber,
              icon: approved
                  ? Icons.check_circle_rounded
                  : Icons.hourglass_top_rounded,
            ),
            const SizedBox(height: 14),
            Text(
              approved ? 'You’re live' : 'Details submitted',
              textAlign: TextAlign.center,
              style: context.text.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              approved
                  ? 'Brands can find and book you. Keep your services up to date.'
                  : 'Our team checks every creator. Your profile goes live in '
                        'search once it’s approved.',
              textAlign: TextAlign.center,
              style: context.text.bodyLarge.muted(context),
            ),
            const SizedBox(height: 26),
            GradientButton(
              label: 'Go to my dashboard',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: _openHome,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar(this.value);

  final double value;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: Container(
      height: 9,
      color: context.colors.lavender,
      alignment: Alignment.centerLeft,
      child: AnimatedFractionallySizedBox(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        widthFactor: value,
        heightFactor: 1,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.pink],
            ),
          ),
        ),
      ),
    ),
  );
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.step,
    required this.state,
    required this.onTap,
  });

  final VerificationStep step;
  final VerificationStepState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, tone, title, hint) = switch (step) {
      VerificationStep.instagram => (
        Icons.photo_camera_rounded,
        IconTone.pink,
        'Verify Instagram',
        'Connect a professional account, or ask for a manual check.',
      ),
      VerificationStep.profile => (
        Icons.person_rounded,
        IconTone.blue,
        'Profile details',
        'Bio, niches, city and languages.',
      ),
      VerificationStep.service => (
        Icons.sell_rounded,
        IconTone.purple,
        'Add a service',
        'What brands can book, and your price.',
      ),
      VerificationStep.bank => (
        Icons.account_balance_rounded,
        IconTone.orange,
        'Bank account',
        'Where your booking payments go.',
      ),
    };
    final status = state.status;
    final done = status == StepStatus.done;
    final failed = status == StepStatus.failed;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SoftCard(
        onTap: status == StepStatus.submitting ? null : onTap,
        borderColor: done
            ? context.colors.success.withValues(alpha: 0.35)
            : failed
            ? context.colors.error.withValues(alpha: 0.5)
            : null,
        child: Row(
          children: [
            GlossyIcon(icon, tone: tone),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.text.titleMedium),
                  const SizedBox(height: 3),
                  Text(
                    state.error ?? state.detail ?? hint,
                    style: context.text.bodySmall
                        ?.copyWith(
                          color: done
                              ? context.colors.success
                              : failed
                              ? context.colors.error
                              : context.colors.muted,
                        )
                        .weight(
                          done || failed ? FontWeight.w600 : FontWeight.w500,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox.square(
              dimension: 28,
              child: switch (status) {
                StepStatus.submitting => const Padding(
                  padding: EdgeInsets.all(4),
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
                StepStatus.done => Icon(
                  Icons.check_circle_rounded,
                  color: context.colors.success,
                  semanticLabel: 'Done',
                ),
                StepStatus.failed => Icon(
                  Icons.refresh_rounded,
                  color: context.colors.error,
                  semanticLabel: 'Try again',
                ),
                StepStatus.todo => Icon(
                  Icons.chevron_right_rounded,
                  color: context.colors.muted,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
