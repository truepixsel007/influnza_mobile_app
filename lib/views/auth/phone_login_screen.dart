import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_assets.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_role.dart';
import '../../viewmodels/login_view_model.dart';
import '../../widgets/app_art.dart';
import '../../widgets/app_background.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/gradient_button.dart';
import '../buyer/buyer_home_screen.dart';
import 'otp_verification_screen.dart';
import '../../widgets/glass_panel.dart';

class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key, this.initialRole = UserRole.creator});

  final UserRole initialRole;

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  late final _viewModel = LoginViewModel(
    AppScope.of(context).auth,
    role: widget.initialRole,
  );
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    FocusScope.of(context).unfocus();
    final sent = await _viewModel.sendOtp(_phoneController.text);
    if (sent == null || !mounted) return;
    context.push<void>(OtpVerificationScreen(sent: sent));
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
                    'Enter your mobile number to sign in or create an account.',
                    style: context.text.bodyLarge.muted(context),
                  ),
                  const SizedBox(height: 22),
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
                    label: 'Send OTP',
                    isLoading: _viewModel.isSending,
                    onPressed: _sendOtp,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: TextButton(
                      onPressed: _browseAsGuest,
                      child: const Text('Browse creators without signing in'),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_rounded,
                        size: 15,
                        color: context.colors.success,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'We text you a one-time code. No passwords.',
                          style: context.text.bodySmall.muted(context),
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
          GlassPanel(
            borderRadius: BorderRadius.circular(AppRadii.hero),
            gradient: context.colors.heroGradient,
            child: SizedBox(width: double.infinity, height: height * 0.78),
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
        Container(width: 1, height: 22, color: context.colors.outline),
      ],
    ),
  );
}
