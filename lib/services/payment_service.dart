import '../core/network/api_client.dart';
import '../models/checkout.dart';
import 'payment_gateway.dart';

/// Booking and balance payments (`/checkout`), finished with Razorpay
/// Checkout, or with the mock gateway in local development.
class PaymentService {
  PaymentService(
    this._api,
    this._gateway, {
    this.retryDelay = const Duration(seconds: 2),
  });

  final ApiClient _api;
  final PaymentGateway _gateway;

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
      CheckoutResult.fromJson(await _api.get('/checkout/$paymentId'));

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
    final payment = await _gateway.pay(
      session.gateway,
      description: description,
      prefill: {...session.gateway.prefill, ...prefill},
    );
    return _verify(id, payment);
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
