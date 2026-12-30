import 'package:flutter/material.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/cart.dart';
import '../../models/checkout.dart';
import '../../services/payment_gateway.dart';
import '../../viewmodels/base_view_model.dart';
import '../../viewmodels/cart_view_model.dart';
import '../../widgets/app_art.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/home_widgets.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/status_widgets.dart';
import '../../widgets/success_sheet.dart';
import '../../widgets/adaptive_rows.dart';

/// The brand's server-side cart, and checkout: a brief for the creators, then
/// payment of the booking amounts.
class BuyerCartView extends StatelessWidget {
  const BuyerCartView({
    super.key,
    required this.cart,
    required this.signedIn,
    required this.onBrowse,
    required this.onSignIn,
    required this.onOrdersPlaced,
  });

  final CartViewModel cart;
  final bool signedIn;
  final VoidCallback onBrowse;
  final VoidCallback onSignIn;

  /// Called after payment, to show the new orders.
  final VoidCallback onOrdersPlaced;

  Future<void> _remove(BuildContext context, CartItem item) async {
    final error = await cart.remove(item.serviceId);
    if (error != null && context.mounted) context.showMessage(error);
  }

  Future<void> _checkout(BuildContext context) async {
    CheckoutResult? result;
    String? cancelled;
    final submitted = await showFormSheet(
      context,
      title: 'Brief for your creators',
      message:
          'Tell the creators what to make. They read this before accepting.',
      submitLabel: 'Continue to pay ${money(cart.cart.payNowPaise)}',
      fields: const [
        FormFieldSpec(
          key: 'requirements',
          label: 'What you need',
          hint: 'A 30-second Reel showing our new menu, with a call to visit.',
          validator: _brief,
          keyboardType: TextInputType.multiline,
          capitalization: TextCapitalization.sentences,
          maxLines: 5,
          maxLength: 2000,
        ),
        FormFieldSpec(
          key: 'links',
          label: 'Reference links (optional)',
          hint: 'https://… one per line',
          validator: _links,
          keyboardType: TextInputType.url,
          maxLines: 3,
        ),
      ],
      onSubmit: (values) async {
        try {
          result = await cart.checkout(
            requirements: values['requirements']!.trim(),
            links: _linkList(values['links']),
          );
          return null;
        } on PaymentCancelled catch (e) {
          // Closing the payment sheet is not an error worth keeping the
          // form open for.
          cancelled = e.message;
          return null;
        } on Object catch (e) {
          return messageOf(e);
        }
      },
    );
    if (!submitted || !context.mounted) return;
    if (cancelled != null) {
      context.showMessage(cancelled!);
      return;
    }
    final paid = result;
    if (paid == null) return;
    await showSuccessSheet(
      context,
      title: paid.isPaid ? 'Booking sent' : 'Payment processing',
      message: paid.isPaid
          ? 'Each creator has 48 hours to accept. If they decline, '
                'you’re refunded.'
          : 'We’ll place your bookings as soon as the payment clears.',
      actionLabel: 'View my orders',
    );
    onOrdersPlaced();
  }

  @override
  Widget build(BuildContext context) => TabPage(
    title: 'Your cart',
    onRefresh: signedIn ? cart.load : null,
    children: [
      if (!signedIn)
        EmptyState(
          title: 'Sign in to book creators',
          message: 'Your cart is saved to your account.',
          scene: EmptyScene.cart,
          actionLabel: 'Sign in',
          onAction: onSignIn,
        )
      else if (cart.status == LoadStatus.loading && cart.isEmpty)
        const SkeletonCards(count: 2)
      else if (cart.status == LoadStatus.failed && cart.isEmpty)
        LoadFailedView(message: cart.error, onRetry: cart.load)
      else if (cart.isEmpty)
        EmptyState(
          title: 'Your cart is empty',
          message: 'Add services from creators’ profiles to book them together.',
          scene: EmptyScene.cart,
          actionLabel: 'Find creators',
          onAction: onBrowse,
        )
      else ...[
        for (final item in cart.items) _item(context, item),
        const SizedBox(height: 4),
        _summary(context),
      ],
    ],
  );

  Widget _item(BuildContext context, CartItem item) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SoftCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CharacterAvatar(item.creator.avatar, size: 54),
              const SizedBox(width: 14),
              Expanded(
                child: TrailingRow(
                  spreadBelow: true,
                  minTextWidth: 130,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            money(item.pricePaise),
                            style: context.text.titleMedium,
                          ),
                        ),
                      ),
                      if (cart.isBusy(item.serviceId))
                        const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      else
                        IconButton(
                          tooltip: 'Remove ${item.creator.displayName}',
                          onPressed: () => _remove(context, item),
                          icon: Icon(
                            Icons.close_rounded,
                            color: context.colors.muted,
                          ),
                        ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.creator.displayName,
                        style: context.text.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          item.title.isNotEmpty
                              ? item.title
                              : item.category.name,
                          if (item.creator.city.isNotEmpty) item.creator.city,
                        ].join(' · '),
                        style: context.text.bodySmall.muted(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (!item.available) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: NoticeBanner(
                'No longer available: ${item.unavailableLabel}. '
                'Remove it to check out.',
                icon: Icons.block_rounded,
                tone: PillTone.red,
              ),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _summary(BuildContext context) {
    final totals = cart.cart;
    final blocked = cart.items.any((i) => !i.available);
    return SoftCard(
      child: Column(
        children: [
          _row(context, 'Total', money(totals.totalPaise)),
          if (totals.payLaterPaise > 0) ...[
            const SizedBox(height: 8),
            _row(
              context,
              'Balance, due once the creator accepts',
              money(totals.payLaterPaise),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(),
          ),
          Row(
            children: [
              Expanded(child: Text('Pay now', style: context.text.titleLarge)),
              Text(money(totals.payNowPaise), style: context.text.headlineSmall),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Held until you approve the work. Includes the platform fee.',
              style: context.text.bodySmall.muted(context),
            ),
          ),
          if (cart.error != null && cart.status == LoadStatus.failed) ...[
            const SizedBox(height: 12),
            NoticeBanner(cart.error!, icon: Icons.cloud_off_rounded, tone: PillTone.amber),
          ],
          const SizedBox(height: 16),
          GradientButton(
            label: blocked ? 'Remove unavailable items' : 'Continue to brief',
            isLoading: cart.isCheckingOut,
            onPressed: blocked ? null : () => _checkout(context),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) => Row(
    children: [
      Expanded(
        child: Text(label, style: context.text.bodyMedium.muted(context)),
      ),
      const SizedBox(width: 12),
      Text(value, style: context.text.titleMedium),
    ],
  );
}

String? _brief(String? value) => (value ?? '').trim().length < 20
    ? 'Describe what you need in 20 characters or more.'
    : null;

List<String> _linkList(String? value) => [
  for (final part in (value ?? '').split(RegExp(r'[\s,]+')))
    if (part.trim().isNotEmpty) part.trim(),
];

String? _links(String? value) {
  for (final link in _linkList(value)) {
    final error = Validators.postLink(link);
    if (error != null) return error;
  }
  return null;
}
