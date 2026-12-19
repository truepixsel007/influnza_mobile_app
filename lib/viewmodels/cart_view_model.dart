import '../models/cart.dart';
import '../models/checkout.dart';
import '../services/buyer_service.dart';
import '../services/payment_service.dart';
import 'base_view_model.dart';

/// The brand's cart, kept on the server so prices and availability stay
/// live. Lives as long as the session.
class CartViewModel extends BaseViewModel {
  CartViewModel(this._buyer, this._payments);

  final BuyerService _buyer;
  final PaymentService _payments;

  LoadStatus _status = LoadStatus.ready;
  String? _error;
  Cart _cart = Cart.empty;
  final Set<String> _busy = {};
  bool _checkingOut = false;

  LoadStatus get status => _status;
  String? get error => _error;
  Cart get cart => _cart;
  List<CartItem> get items => _cart.items;
  bool get isEmpty => _cart.isEmpty;
  bool get isCheckingOut => _checkingOut;
  bool contains(String serviceId) => _cart.contains(serviceId);
  bool isBusy(String serviceId) => _busy.contains(serviceId);

  Future<void> load() async {
    _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      _cart = await _buyer.cart();
      _status = LoadStatus.ready;
    } on Object catch (e) {
      _status = LoadStatus.failed;
      _error = messageOf(e);
    }
    notifyListeners();
  }

  /// Returns null once added, or why it failed.
  Future<String?> add(String serviceId) => _change(serviceId, () => _buyer.addToCart(serviceId));

  Future<String?> remove(String serviceId) =>
      _change(serviceId, () => _buyer.removeFromCart(serviceId));

  Future<String?> _change(String serviceId, Future<Cart> Function() request) async {
    if (!_busy.add(serviceId)) return null;
    notifyListeners();
    final error = await attempt(() async => _cart = await request());
    _busy.remove(serviceId);
    notifyListeners();
    return error;
  }

  /// Pays the booking amounts for the whole cart. Returns the confirmed
  /// payment, whose orders now exist; the API empties the cart.
  Future<CheckoutResult> checkout({
    required String requirements,
    List<String> links = const [],
  }) async {
    _checkingOut = true;
    notifyListeners();
    try {
      final session = await _payments.checkoutCart(
        requirements: requirements,
        links: links,
      );
      final result = await _payments.complete(
        session,
        description: '${_cart.items.length} booking'
            '${_cart.items.length == 1 ? '' : 's'}',
      );
      _cart = Cart.empty;
      return result;
    } finally {
      _checkingOut = false;
      notifyListeners();
      // Prices or availability may have changed; show the cart as it is now.
      await load();
    }
  }

  void clear() {
    _cart = Cart.empty;
    _status = LoadStatus.ready;
    notifyListeners();
  }
}
