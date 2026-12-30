import 'dart:async';

import 'package:flutter/services.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../models/checkout.dart';
import 'service_exception.dart';

/// The brand closed Checkout without paying.
class PaymentCancelled extends ServiceException {
  const PaymentCancelled() : super('Payment cancelled. Nothing was charged.');
}

/// Opens the payment sheet for a gateway order.
abstract interface class PaymentGateway {
  Future<GatewayPayment> pay(
    PaymentGatewayOrder order, {
    String? description,
    Map<String, String> prefill,
  });
}

/// Razorpay Checkout, through the official plugin.
class RazorpayGateway implements PaymentGateway {
  @override
  Future<GatewayPayment> pay(
    PaymentGatewayOrder order, {
    String? description,
    Map<String, String> prefill = const {},
  }) {
    final razorpay = Razorpay();
    final result = Completer<GatewayPayment>();
    razorpay
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse response) {
        if (result.isCompleted) return;
        result.complete(
          GatewayPayment(
            orderId: response.orderId ?? order.orderId,
            paymentId: response.paymentId ?? '',
            signature: response.signature ?? '',
          ),
        );
      })
      ..on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse response) {
        if (result.isCompleted) return;
        result.completeError(
          response.code == Razorpay.PAYMENT_CANCELLED
              ? const PaymentCancelled()
              : ServiceException(_failure(response.message)),
        );
      })
      // No outside wallets are offered. If one is picked anyway, Checkout has
      // closed and nothing else will answer.
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse response) {
        if (result.isCompleted) return;
        result.completeError(
          ServiceException(
            '${response.walletName ?? 'That wallet'} isn’t supported. '
            'Choose another way to pay.',
          ),
        );
      });
    try {
      razorpay.open({
        'key': order.keyId,
        'order_id': order.orderId,
        'amount': order.amountPaise,
        'currency': order.currency,
        'name': order.name ?? 'Influenzaa',
        'description': ?description ?? order.description,
        if (prefill.isNotEmpty) 'prefill': prefill,
        'theme': {'color': '#7C3AED'},
      });
    } on Object {
      result.completeError(
        const ServiceException('Payments can’t open on this device.'),
      );
    }
    return result.future.whenComplete(() {
      razorpay.clear();
      // iOS brings back the keyboard that was open before Checkout, though no
      // field has the focus any more. It would cover what comes next.
      SystemChannels.textInput.invokeMethod<void>('TextInput.hide').ignore();
    });
  }

  /// Some of Razorpay's messages already begin with "Payment failed".
  static String _failure(String? message) {
    if (message == null || message.isEmpty) {
      return 'The payment didn’t go through. Nothing was charged.';
    }
    return message.toLowerCase().startsWith('payment failed')
        ? message
        : 'Payment failed: $message';
  }
}
