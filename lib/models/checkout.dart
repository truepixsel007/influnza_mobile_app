import '../core/network/json.dart';
import 'order.dart';

/// The Razorpay order to open Checkout with. With the mock gateway (local
/// development), [isMock] is true and the payment is finished with
/// `/checkout/{id}/mock-pay` instead.
class PaymentGatewayOrder {
  const PaymentGatewayOrder({
    required this.provider,
    required this.orderId,
    required this.amountPaise,
    this.keyId,
    this.currency = 'INR',
    this.name,
    this.description,
    this.prefill = const {},
  });

  factory PaymentGatewayOrder.fromJson(Json json) => PaymentGatewayOrder(
    provider: json.text(['provider', 'name', 'gateway'], 'razorpay'),
    keyId: json.str(['keyId', 'key', 'key_id']),
    orderId: json.text(['orderId', 'order_id', 'id']),
    amountPaise: json.whole(['amountPaise', 'amount']),
    currency: json.text(['currency'], 'INR'),
    name: json.str(['businessName', 'merchantName']),
    description: json.str(['description']),
    prefill: {
      for (final MapEntry(:key, :value)
          in (json.obj(['prefill']) ?? const <String, dynamic>{}).entries)
        if (value is String) key: value,
    },
  );

  final String provider;
  final String? keyId;
  final String orderId;
  final int amountPaise;
  final String currency;
  final String? name;
  final String? description;
  final Map<String, String> prefill;

  bool get isMock =>
      provider.toLowerCase() == 'mock' ||
      keyId == null ||
      keyId!.isEmpty ||
      keyId!.startsWith('mock');
}

/// A payment the brand has started: a booking for the cart or a hire, or
/// the balance of one order.
class CheckoutSession {
  const CheckoutSession({
    required this.paymentId,
    required this.amountPaise,
    required this.gateway,
    this.status,
  });

  factory CheckoutSession.fromJson(Object? body) {
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final payment = json.obj(['payment', 'checkout']) ?? json;
    final gateway = PaymentGatewayOrder.fromJson(
      json.obj(['gateway', 'razorpay']) ?? const <String, dynamic>{},
    );
    return CheckoutSession(
      paymentId: payment.text(['id', '_id', 'paymentId']),
      amountPaise: payment.integer(['amountPaise', 'amount']) ?? gateway.amountPaise,
      status: payment.str(['status']),
      gateway: gateway,
    );
  }

  final String paymentId;
  final int amountPaise;
  final String? status;
  final PaymentGatewayOrder gateway;
}

/// What Razorpay Checkout hands back on success.
class GatewayPayment {
  const GatewayPayment({
    required this.orderId,
    required this.paymentId,
    required this.signature,
  });

  final String orderId;
  final String paymentId;
  final String signature;

  Json toJson() => {
    'razorpayOrderId': orderId,
    'razorpayPaymentId': paymentId,
    'razorpaySignature': signature,
  };
}

/// A confirmed payment, with the orders it created or started.
class CheckoutResult {
  const CheckoutResult({required this.status, required this.orders});

  factory CheckoutResult.fromJson(Object? body, {String missingStatus = 'paid'}) {
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    return CheckoutResult(
      status: json.text(['payment.status', 'checkout.status', 'status'], missingStatus),
      orders: json.objects(['orders']).map(Order.fromJson).toList(),
    );
  }

  final String status;
  final List<Order> orders;

  bool get isPaid => const {'paid', 'captured', 'succeeded', 'completed'}.contains(status);
}
