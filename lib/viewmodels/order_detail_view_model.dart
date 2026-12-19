import '../models/checkout.dart';
import '../models/order.dart';
import '../models/support.dart';
import '../services/order_service.dart';
import '../services/payment_service.dart';
import 'base_view_model.dart';

/// One order for the brand or creator, with the actions the API allows now.
class OrderDetailViewModel extends BaseViewModel {
  OrderDetailViewModel(this._orders, this._payments, this.orderId, {Order? initial})
    : _order = initial;

  final OrderService _orders;
  final PaymentService _payments;
  final String orderId;

  LoadStatus _status = LoadStatus.loading;
  String? _error;
  Order? _order;
  Dispute? _dispute;
  bool _busy = false;

  LoadStatus get status => _status;
  String? get error => _error;
  Order? get order => _order;
  Dispute? get dispute => _dispute;
  bool get isBusy => _busy;

  /// Called with the latest copy after every change, to update lists.
  void Function(Order order)? onChanged;

  Set<OrderAction> get actions => _order?.actions ?? const {};

  Future<void> load() async {
    _status = _order == null ? LoadStatus.loading : LoadStatus.ready;
    _error = null;
    notifyListeners();
    try {
      _order = await _orders.order(orderId);
      _status = LoadStatus.ready;
      onChanged?.call(_order!);
    } on Object catch (e) {
      _error = messageOf(e);
      if (_order == null) _status = LoadStatus.failed;
    }
    notifyListeners();
    if (_order?.hasDispute ?? false) await loadDispute();
  }

  Future<void> loadDispute() async {
    await attempt(() async => _dispute = await _orders.dispute(orderId));
    notifyListeners();
  }

  Future<String?> _run(Future<Order> Function() action) async {
    if (_busy) return null;
    _busy = true;
    notifyListeners();
    final error = await attempt(() async {
      _order = await action();
      onChanged?.call(_order!);
    });
    _busy = false;
    notifyListeners();
    return error;
  }

  // creator
  Future<String?> accept() => _run(() => _orders.accept(orderId));
  Future<String?> decline(String? note) => _run(() => _orders.decline(orderId, note: note));
  Future<String?> submitDraft({String? url, String? note, List<DraftUpload> files = const []}) =>
      _run(() => _orders.submitDraft(orderId, url: url, note: note, files: files));
  Future<String?> submitLiveLink(String url) => _run(() => _orders.submitLiveLink(orderId, url));

  // brand
  Future<String?> approve() => _run(() => _orders.approve(orderId));
  Future<String?> requestRevision(String feedback) =>
      _run(() => _orders.requestRevision(orderId, feedback));
  Future<String?> cancel(String? note) => _run(() => _orders.cancel(orderId, note: note));
  Future<String?> review(int rating, String? comment) =>
      _run(() => _orders.review(orderId, rating: rating, comment: comment));

  /// Pays the balance, then reloads the order, now in progress.
  Future<String?> payBalance() async {
    if (_busy) return null;
    _busy = true;
    notifyListeners();
    final error = await attempt(() async {
      final CheckoutSession session = await _orders.payBalance(orderId);
      await _payments.complete(session, description: _order?.serviceTitle);
      _order = await _orders.order(orderId);
      onChanged?.call(_order!);
    });
    _busy = false;
    notifyListeners();
    return error;
  }

  // both
  Future<String?> openDispute(DisputeReason reason, String description) async {
    final error = await _run(() async {
      _dispute = await _orders.openDispute(
        orderId,
        reason: reason,
        description: description,
      );
      return _orders.order(orderId);
    });
    return error;
  }

  Future<String?> addDisputeMessage(String text) async {
    final error = await attempt(() async {
      _dispute = await _orders.addDisputeMessage(orderId, text: text);
    });
    notifyListeners();
    return error;
  }

  Future<Uri> draftFileUrl(Draft draft, DraftFile file) =>
      _orders.draftFileUrl(orderId, draft.id, file.index);

  Future<Receipt> receipt(String paymentId) => _orders.receipt(paymentId);
}
