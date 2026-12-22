import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_scope.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../viewmodels/login_view_model.dart';
import '../../viewmodels/otp_view_model.dart';
import '../../widgets/app_background.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/status_widgets.dart';
import 'after_sign_in.dart';
import 'sign_up_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key, required this.sent});

  /// The code the API sent, and to which number.
  final SentCode sent;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  late final _viewModel = OtpViewModel(AppScope.of(context).auth, widget.sent);
  final _codeController = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _codeController.dispose();
    _focusNode.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _onCodeChanged(String code) {
    _viewModel.updateCode(code);
    if (code.length == OtpViewModel.codeLength) _verify();
  }

  Future<void> _verify() async {
    final verified = await _viewModel.verify();
    if (!mounted) return;
    if (!verified) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.mediumImpact();
    _focusNode.unfocus();
    final result = _viewModel.result!;
    if (result is SignedIn) AppScope.of(context).session.signIn(result.user);
    // Leaves the success state on screen long enough to be read.
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    switch (result) {
      case SignedIn(:final user):
        if (user.role != widget.sent.role) {
          context.showMessage(
            'Signed in to your ${user.role.label.toLowerCase()} account.',
          );
        }
        context.resetTo(homeFor(user));
      case SignUpNeeded(:final signupToken):
        // Takes this screen's place, so back leads to the phone number.
        context.replaceWith(
          SignUpScreen(
            phone: widget.sent.phone,
            signupToken: signupToken,
            initialRole: widget.sent.role,
          ),
        );
    }
  }

  Future<void> _resend() async {
    _codeController.clear();
    final sent = await _viewModel.resend();
    if (sent && mounted) context.showMessage('A new code is on its way.');
  }

  @override
  Widget build(BuildContext context) {
    final phone = widget.sent.phone;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Verify your number')),
      body: AppBackground(
        child: SafeArea(
          child: ResponsiveBody(
            maxWidth: 480,
            child: ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) {
                final status = _viewModel.status;
                final succeeded = status == OtpStatus.success;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                  children: [
                    Center(child: _StatusEmblem(status)),
                    const SizedBox(height: 16),
                    Text(
                      succeeded ? 'Number verified' : 'Enter your code',
                      textAlign: TextAlign.center,
                      style: context.text.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      succeeded
                          ? _viewModel.result is SignUpNeeded
                                ? 'One more step to create your account…'
                                : 'You’re signed in. Opening your account…'
                          : 'We sent a 6-digit code to\n'
                                '+91 ${phone.substring(0, 5)} ${phone.substring(5)}',
                      textAlign: TextAlign.center,
                      style: context.text.bodyLarge.muted(context).copyWith(
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SoftCard(
                      padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
                      child: Column(
                        children: [
                          _Shake(
                            trigger: _viewModel.failures,
                            child: _CodeField(
                              controller: _codeController,
                              focusNode: _focusNode,
                              status: status,
                              onChanged: _onCodeChanged,
                            ),
                          ),
                          if (_viewModel.demoCode case final code?
                              when !succeeded && _viewModel.error == null) ...[
                            const SizedBox(height: 16),
                            NoticeBanner(
                              'Development server: no SMS sent. Use $code.',
                              icon: Icons.science_outlined,
                            ),
                          ],
                          if (_viewModel.error case final error?) ...[
                            const SizedBox(height: 16),
                            NoticeBanner(
                              error,
                              icon: Icons.error_outline_rounded,
                              tone: PillTone.red,
                            ),
                          ],
                          if (succeeded) ...[
                            const SizedBox(height: 16),
                            const NoticeBanner(
                              'Code accepted.',
                              icon: Icons.check_circle_rounded,
                              tone: PillTone.green,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (!succeeded)
                      GradientButton(
                        label: 'Verify OTP',
                        isLoading: status == OtpStatus.verifying,
                        onPressed: _viewModel.canVerify ? _verify : null,
                      ),
                    if (!succeeded) ...[
                      const SizedBox(height: 10),
                      _buildResend(context),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Change phone number'),
                        ),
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

  Widget _buildResend(BuildContext context) {
    final seconds = _viewModel.secondsLeft;
    return SizedBox(
      height: 48,
      child: Center(
        child: seconds > 0
            ? Text(
                'Resend code in 0:${seconds.toString().padLeft(2, '0')}',
                style: context.text.bodyMedium.muted(context),
              )
            : TextButton(
                onPressed: _viewModel.canResend ? _resend : null,
                child: const Text('Resend code'),
              ),
      ),
    );
  }
}

/// Large status icon that changes with the verification result.
class _StatusEmblem extends StatelessWidget {
  const _StatusEmblem(this.status);

  final OtpStatus status;

  @override
  Widget build(BuildContext context) {
    final (icon, colors) = switch (status) {
      OtpStatus.success => (Icons.check_rounded, IconTone.green.colors),
      OtpStatus.error => (
        Icons.priority_high_rounded,
        const [Color(0xFFFF9BB3), AppColors.errorDeep],
      ),
      _ => (Icons.sms_rounded, IconTone.purple.colors),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, animation) =>
          ScaleTransition(scale: animation, child: child),
      child: Container(
        key: ValueKey(icon),
        width: 88,
        height: 88,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.last.withValues(alpha: 0.12),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            boxShadow: [
              BoxShadow(
                color: colors.last.withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 34),
        ),
      ),
    );
  }
}

/// Six boxes drawn under one transparent text field, so paste, SMS autofill
/// and screen readers work as they do for any other input.
class _CodeField extends StatelessWidget {
  const _CodeField({
    required this.controller,
    required this.focusNode,
    required this.status,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final OtpStatus status;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 58,
    child: Stack(
      children: [
        ExcludeSemantics(
          child: ListenableBuilder(
            listenable: Listenable.merge([controller, focusNode]),
            builder: (context, _) => Row(
              children: [
                for (var i = 0; i < OtpViewModel.codeLength; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _buildBox(context, i)),
                ],
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            autofocus: true,
            readOnly: status == OtpStatus.success,
            showCursor: false,
            enableInteractiveSelection: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(OtpViewModel.codeLength),
              // Read-only would close the keyboard before a retry.
              if (status == OtpStatus.verifying)
                TextInputFormatter.withFunction((oldValue, _) => oldValue),
            ],
            onChanged: onChanged,
            expands: true,
            maxLines: null,
            style: const TextStyle(color: Colors.transparent),
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              label: Semantics(
                label: '6-digit code',
                child: const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildBox(BuildContext context, int index) {
    final text = controller.text;
    final filled = index < text.length;
    final active =
        focusNode.hasFocus &&
        index == math.min(text.length, OtpViewModel.codeLength - 1);
    final (border, fill) = switch (status) {
      OtpStatus.error => (context.colors.error, context.colors.errorSoft),
      OtpStatus.success => (context.colors.success, context.colors.successSoft),
      _ when active => (AppColors.primary, context.colors.card),
      _ when filled => (AppColors.primary.withValues(alpha: 0.45), context.colors.lavender),
      _ => (context.colors.outline, context.colors.field),
    };
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: active ? 2 : 1.4),
      ),
      child: Text(
        filled ? text[index] : '',
        style: context.text.headlineSmall?.copyWith(
          color: switch (status) {
            OtpStatus.error => context.colors.error,
            OtpStatus.success => context.colors.success,
            _ => context.colors.ink,
          },
        ),
      ),
    );
  }
}

/// Shakes [child] sideways whenever [trigger] changes.
class _Shake extends StatelessWidget {
  const _Shake({required this.trigger, required this.child});

  final int trigger;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(trigger),
    tween: Tween(begin: trigger == 0 ? 1 : 0, end: 1),
    duration: const Duration(milliseconds: 420),
    builder: (context, t, child) => Transform.translate(
      offset: Offset(10 * (1 - t) * math.sin(t * math.pi * 5), 0),
      child: child,
    ),
    child: child,
  );
}
