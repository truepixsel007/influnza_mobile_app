import '../core/network/api_client.dart';
import '../models/checkout.dart';
import 'payment_gateway.dart';
import 'service_exception.dart';

/// Booking and balance payments (`/checkout`), finished with Razorpay
/// Checkout, or with the mock gateway in local development.
class PaymentService {
  PaymentService(
    this._api,
    this._gateway, {
    this.retryDelay = const Duration(seconds: 2),
    this.payer,
  });

  final ApiClient _api;
  final PaymentGateway _gateway;

  /// The signed-in brand's own name, phone and email, so they don't have to
  /// type them again in Razorpay Checkout.
  final Map<String, String> Function()? payer;

  /// The wait before confirming a payment again, longer each time.
  final Duration retryDelay;

  /// Starts paying for the whole cart. The brief is copied to every order.
  Future<CheckoutSession> checkoutCart({
    required String requirements,
    List<String> links = const [],
  }) async => CheckoutSession.fromJson(
    await _api.post('/checkout', body: {
      'brief': {'requirements': requirements, 'links': links},
    }),
  );

  Future<CheckoutResult> status(String paymentId) async =>
      CheckoutResult.fromJson(
        await _api.get('/checkout/$paymentId'),
        // Only an answer that says so counts as paid.
        missingStatus: 'created',
      );

  /// Takes the brand through the payment and confirms it with the API.
  /// Throws [PaymentCancelled] when the brand closes Checkout.
  Future<CheckoutResult> complete(
    CheckoutSession session, {
    String? description,
    Map<String, String> prefill = const {},
  }) async {
    final id = session.paymentId;
    if (session.gateway.isMock) {
      return CheckoutResult.fromJson(await _api.post('/checkout/$id/mock-pay'));
    }
    final GatewayPayment payment;
    try {
      payment = await _gateway.pay(
        session.gateway,
        description: description,
        prefill: {...?payer?.call(), ...session.gateway.prefill, ...prefill},
      );
    } on ServiceException {
      // A UPI payment can go through in the UPI app while Checkout is closed
      // or loses its connection. Razorpay then tells the API, not the app.
      final paid = await _paidAnyway(id);
      if (paid != null) return paid;
      rethrow;
    }
    return _verify(id, payment);
  }

  Future<CheckoutResult?> _paidAnyway(String id) async {
    try {
      final result = await status(id);
      return result.isPaid ? result : null;
    } on ServiceException {
      return null;
    }
  }

  /// Confirms a payment Razorpay has taken. Confirming twice is safe, so a
  /// lost connection is tried again: the brand has already paid.
  Future<CheckoutResult> _verify(String id, GatewayPayment payment) async {
    const tries = 3;
    for (var attempt = 1; ; attempt++) {
      try {
        return CheckoutResult.fromJson(
          await _api.post('/checkout/$id/verify', body: payment.toJson()),
        );
      } on ApiException catch (e) {
        if (!e.isNetwork) rethrow;
        if (attempt == tries) {
          throw const ApiException(
            'Your payment went through, but we couldn’t confirm it yet. '
            'Check your orders in a few minutes before paying again.',
          );
        }
        await Future<void>.delayed(retryDelay * attempt);
      }
    }
  }
}
