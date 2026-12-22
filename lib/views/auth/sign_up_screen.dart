import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_role.dart';
import '../../viewmodels/sign_up_view_model.dart';
import '../../widgets/app_background.dart';
import '../../widgets/glossy_icon.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';
import 'after_sign_in.dart';

/// Asks a new, verified number for a role and a name, then creates the
/// account.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({
    super.key,
    required this.phone,
    required this.signupToken,
    this.initialRole = UserRole.creator,
  });

  /// The verified number, as ten digits.
  final String phone;
  final String signupToken;
  final UserRole initialRole;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  late final _viewModel = SignUpViewModel(
    AppScope.of(context).auth,
    widget.signupToken,
    role: widget.initialRole,
  );
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final user = await _viewModel.submit(_nameController.text);
    if (!mounted) return;
    if (user == null) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.mediumImpact();
    AppScope.of(context).session.signIn(user);
    context.resetTo(homeFor(user, isNewAccount: true));
  }

  @override
  Widget build(BuildContext context) {
    final phone = widget.phone;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Create your account')),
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
                    NoticeBanner(
                      '+91 ${phone.substring(0, 5)} ${phone.substring(5)} is verified',
                      icon: Icons.verified_rounded,
                      tone: PillTone.green,
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'How will you use INFLUNZA?',
                      style: context.text.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    for (final option in UserRole.values) ...[
                      _RoleCard(
                        option,
                        selected: option == role,
                        onTap: () => _viewModel.selectRole(option),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 10),
                    Text('What’s your name?', style: context.text.titleLarge),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nameController,
                      textInputAction: TextInputAction.done,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      onChanged: (_) => _viewModel.clearError(),
                      onSubmitted: (_) => _submit(),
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
                    const SizedBox(height: 18),
                    if (_viewModel.error case final error?) ...[
                      NoticeBanner(
                        error,
                        icon: Icons.error_outline_rounded,
                        tone: PillTone.red,
                      ),
                      const SizedBox(height: 14),
                    ],
                    // The phone number is on the screen below, still filled in.
                    if (_viewModel.hasExpired)
                      GradientButton(
                        label: 'Get a new code',
                        onPressed: () => Navigator.pop(context),
                      )
                    else ...[
                      GradientButton(
                        label: 'Create account',
                        isLoading: _viewModel.isSubmitting,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: _viewModel.isSubmitting
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Use a different number'),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard(this.role, {required this.selected, required this.onTap});

  final UserRole role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, tone, description) = switch (role) {
      UserRole.creator => (
        Icons.auto_awesome_rounded,
        IconTone.purple,
        'Get booked by brands and earn from your content.',
      ),
      UserRole.buyer => (
        Icons.storefront_rounded,
        IconTone.blue,
        'Find creators and book them for your business.',
      ),
    };
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: SoftCard(
        onTap: onTap,
        borderColor: selected ? AppColors.primary : null,
        child: Row(
          children: [
            GlossyIcon(icon, tone: tone),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(role.label, style: context.text.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: context.text.bodyMedium.muted(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? AppColors.primary : context.colors.outline,
            ),
          ],
        ),
      ),
    );
  }
}
