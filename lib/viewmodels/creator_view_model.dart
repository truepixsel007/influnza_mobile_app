import '../models/creator_profile.dart';
import '../models/order.dart';
import '../models/service_offering.dart';
import '../services/creator_service.dart';
import '../services/order_service.dart';
import 'base_view_model.dart';

enum BookingTab {
  requests('Requests'),
  active('Active'),
  history('History');

  const BookingTab(this.label);

  final String label;
}

/// State shared by every tab of the Creator app.
class CreatorViewModel extends BaseViewModel {
  CreatorViewModel(this._creator, this._orders);

  final CreatorService _creator;
  final OrderService _orders;

  LoadStatus _status = LoadStatus.loading;
  String? _error;
  CreatorProfile? _profile;
  List<Order> _orderList = const [];
  List<ServiceOffering> _services = const [];
  BookingTab _bookingTab = BookingTab.requests;
  final Set<String> _busy = {};

  LoadStatus get status => _status;
  String? get error => _error;
  CreatorProfile get profile => _profile!;
  List<Order> get bookings => _orderList;
  List<ServiceOffering> get services => _services;
  BookingTab get bookingTab => _bookingTab;
  bool isBusy(String id) => _busy.contains(id);

  List<Order> bookingsIn(BookingTab tab) => _orderList
      .where(
        (o) => switch (tab) {
          BookingTab.requests => o.status.isRequest,
          BookingTab.active => o.status.isActive,
          BookingTab.history => o.status.isClosed,
        },
      )
      .toList();

  List<Order> get requests => bookingsIn(BookingTab.requests);

  /// Orders waiting for a first or revised draft.
  List<Order> get awaitingDraft => _orderList
      .where((o) => o.likelyActions.contains(OrderAction.submitDraft))
      .toList();

  Future<void> load() async {
    _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _creator.profile(),
        _orders.orders(),
        _creator.services(),
      ]);
      _profile = results[0] as CreatorProfile;
      _orderList = (results[1] as OrderPage).orders;
      _services = results[2] as List<ServiceOffering>;
      _status = LoadStatus.ready;
    } on Object catch (e) {
      _status = LoadStatus.failed;
      _error = messageOf(e);
    }
    notifyListeners();
  }

  /// Reloads without the loading screen, as after pull to refresh.
  Future<void> refresh() async {
    final error = await attempt(() async {
      final results = await Future.wait([
        _creator.profile(),
        _orders.orders(),
        _creator.services(),
      ]);
      _profile = results[0] as CreatorProfile;
      _orderList = (results[1] as OrderPage).orders;
      _services = results[2] as List<ServiceOffering>;
    });
    if (error == null) _status = LoadStatus.ready;
    notifyListeners();
  }

  Future<void> reloadProfile() async {
    final error = await attempt(() async => _profile = await _creator.profile());
    if (error == null) notifyListeners();
  }

  Future<String?> saveProfile(ProfileUpdate update) async {
    final error = await attempt(() async => _profile = await _creator.updateProfile(update));
    notifyListeners();
    return error;
  }

  void showBookingTab(BookingTab tab) {
    _bookingTab = tab;
    notifyListeners();
  }

  /// Puts an order loaded elsewhere in place of the listed copy.
  void replaceOrder(Order order) {
    _orderList = [for (final o in _orderList) o.id == order.id ? order : o];
    notifyListeners();
  }

  Future<String?> respond(String id, {required bool accept, String? note}) =>
      _updateOrder(
        id,
        () => accept ? _orders.accept(id) : _orders.decline(id, note: note),
      );

  Future<String?> submitDraft(String id, {String? url, String? note}) =>
      _updateOrder(id, () => _orders.submitDraft(id, url: url, note: note));

  Future<String?> submitLiveLink(String id, String url) =>
      _updateOrder(id, () => _orders.submitLiveLink(id, url));

  Future<String?> _updateOrder(String id, Future<Order> Function() request) async {
    if (!_busy.add(id)) return null;
    notifyListeners();
    final error = await attempt(() async => replaceOrder(await request()));
    _busy.remove(id);
    notifyListeners();
    return error;
  }

  // ----------------------------------------------------------- services

  Future<String?> addService(ServiceDraft draft) async {
    final error = await attempt(() async {
      final service = await _creator.addService(draft);
      _services = service.id.isEmpty
          ? await _creator.services()
          : [..._services, service];
    });
    notifyListeners();
    if (error == null) await reloadProfile();
    return error;
  }

  Future<String?> updateService(String id, ServiceDraft draft) async {
    final error = await attempt(() async {
      await _creator.updateService(id, draft);
      _services = await _creator.services();
    });
    notifyListeners();
    return error;
  }

  Future<String?> setServicePaused(ServiceOffering service, {required bool paused}) =>
      _serviceChange(service.id, () => _creator.setServicePaused(service.id, paused: paused));

  Future<String?> archiveService(ServiceOffering service) =>
      _serviceChange(service.id, () => _creator.archiveService(service.id));

  Future<String?> _serviceChange(String id, Future<void> Function() request) async {
    if (!_busy.add(id)) return null;
    notifyListeners();
    final error = await attempt(() async {
      await request();
      _services = await _creator.services();
    });
    _busy.remove(id);
    notifyListeners();
    if (error == null) await reloadProfile();
    return error;
  }
}
