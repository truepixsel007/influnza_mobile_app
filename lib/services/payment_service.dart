import '../core/network/api_client.dart';
import '../models/checkout.dart';
import 'payment_gateway.dart';

/// Booking and balance payments (`/checkout`), finished with Razorpay
/// Checkout, or with the mock gateway in local development.
class PaymentService {
  PaymentService(this._api, this._gateway);

  final ApiClient _api;
  final PaymentGateway _gateway;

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
    return CheckoutResult.fromJson(
      await _api.post('/checkout/$id/verify', body: payment.toJson()),
    );
  }
}
