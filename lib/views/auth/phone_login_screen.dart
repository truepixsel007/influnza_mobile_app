import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_assets.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../models/social_platform.dart';
import '../../models/user_role.dart';
import '../../viewmodels/login_view_model.dart';
import '../../widgets/app_art.dart';
import '../../widgets/app_background.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/segmented_tabs.dart';
import '../../widgets/social_icon.dart';
import '../buyer/buyer_home_screen.dart';
import 'otp_verification_screen.dart';

class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key, this.initialRole = UserRole.creator});

  final UserRole initialRole;

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  late final _viewModel = LoginViewModel(
    AppScope.of(context).auth,
    initialRole: widget.initialRole,
  );
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _nameController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    FocusScope.of(context).unfocus();
    final sent = await _viewModel.sendOtp(
      _phoneController.text,
      name: _nameController.text,
    );
    if (sent == null || !mounted) return;
    await context.push<void>(OtpVerificationScreen(sent: sent));
  }

  void _browseAsGuest() {
    AppScope.of(context).session.browseAsGuest();
    context.resetTo(const BuyerHomeScreen());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AppBackground(
      child: SafeArea(
        child: ResponsiveBody(
          maxWidth: 480,
          child: ListenableBuilder(
            listenable: _viewModel,
            builder: (context, _) {
              final role = _viewModel.role;
              final creating = _viewModel.isCreatingAccount;
              return ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  if (Navigator.of(context).canPop())
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: BackButton(),
                    ),
                  _RoleArt(role),
                  const SizedBox(height: 20),
                  Text(
                    'Welcome to INFLUNZA',
                    style: context.text.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    creating
                        ? 'Create your account. Choose how you’ll use INFLUNZA.'
                        : role == UserRole.creator
                        ? 'Sign in to manage bookings and campaigns.'
                        : 'Sign in to book creators for your brand.',
                    style: context.text.bodyLarge.muted,
                  ),
                  const SizedBox(height: 22),
                  SegmentedTabs<UserRole>(
                    values: UserRole.values,
                    selected: role,
                    labelOf: (role) => role.label,
                    onSelected: _viewModel.selectRole,
                  ),
                  const SizedBox(height: 18),
                  if (creating) ...[
                    TextField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      onChanged: (_) => _viewModel.clearError(),
                      decoration: InputDecoration(
                        hintText: role == UserRole.creator
                            ? 'Your name'
                            : 'Your name or brand name',
                        errorText: _viewModel.nameError,
                        prefixIcon: const Icon(
                          Icons.person_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [
                      AutofillHints.telephoneNumberNational,
                    ],
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d+\s-]')),
                      LengthLimitingTextInputFormatter(16),
                    ],
                    onChanged: (_) => _viewModel.clearError(),
                    onSubmitted: (_) => _sendOtp(),
                    style: context.text.titleMedium?.copyWith(fontSize: 17),
                    decoration: InputDecoration(
                      hintText: 'Phone number',
                      errorText: _viewModel.error,
                      prefixIcon: const _DialCode(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GradientButton(
                    label: creating ? 'Create account' : 'Send OTP',
                    isLoading: _viewModel.isSending,
                    onPressed: _sendOtp,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: TextButton(
                      onPressed: () =>
                          _viewModel.setCreatingAccount(!creating),
                      child: Text(
                        creating
                            ? 'I already have an account'
                            : 'New to INFLUNZA? Create an account',
                      ),
                    ),
                  ),
                  if (role == UserRole.buyer)
                    Padding(
                      padding: EdgeInsets.zero,
                      child: TextButton(
                        onPressed: _browseAsGuest,
                        child: const Text('Browse creators without signing in'),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.lock_rounded,
                        size: 15,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'We text you a one-time code. No passwords.',
                          style: context.text.bodySmall.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _RoleArt extends StatelessWidget {
  const _RoleArt(this.role);

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final height = (MediaQuery.sizeOf(context).height * 0.23).clamp(
      130.0,
      210.0,
    );
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: height * 0.78,
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(AppRadii.hero),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: AppShadows.soft,
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            child: ArtImage(
              role == UserRole.creator
                  ? AppAssets.creatorSelfie
                  : AppAssets.creatorLaptop,
              key: ValueKey(role),
              height: height,
            ),
          ),
          const Positioned(
            left: 22,
            bottom: 24,
            child: GlossyIcon(
              Icons.auto_awesome_rounded,
              tone: IconTone.orange,
              size: 38,
            ),
          ),
          const Positioned(
            right: 22,
            bottom: 24,
            child: GlossyIcon(
              Icons.handshake_rounded,
              tone: IconTone.blue,
              size: 38,
            ),
          ),
        ],
      ),
    );
  }
}

class _DialCode extends StatelessWidget {
  const _DialCode();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 18, right: 12),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.phone_iphone_rounded,
          color: AppColors.primary,
          size: 22,
        ),
        const SizedBox(width: 8),
        Text('+91', style: context.text.titleMedium?.copyWith(fontSize: 17)),
        const SizedBox(width: 12),
        Container(width: 1, height: 22, color: AppColors.outline),
      ],
    ),
  );
}
