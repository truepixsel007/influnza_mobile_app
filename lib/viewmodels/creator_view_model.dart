import '../models/creator_profile.dart';
import '../models/instagram_link.dart';
import '../models/order.dart';
import '../models/service_offering.dart';
import '../services/creator_service.dart';
import '../services/order_service.dart';
import '../services/service_exception.dart';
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
  InstagramStatus? _instagram;
  bool _instagramBusy = false;
  BookingTab _bookingTab = BookingTab.requests;
  final Set<String> _busy = {};

  LoadStatus get status => _status;
  String? get error => _error;
  CreatorProfile get profile => _profile!;
  List<Order> get bookings => _orderList;
  List<ServiceOffering> get services => _services;
  BookingTab get bookingTab => _bookingTab;

  /// Null until it is known.
  InstagramStatus? get instagram => _instagram;
  bool get isInstagramBusy => _instagramBusy;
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
    if (_status == LoadStatus.ready) await _loadInstagram();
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
    await _loadInstagram();
  }

  // ---------------------------------------------------------- instagram

  /// Loaded apart from the rest, so the app opens even when it fails.
  Future<void> _loadInstagram() async {
    final error = await attempt(() async {
      _instagram = await _creator.instagramStatus();
    });
    if (error == null) notifyListeners();
  }

  Future<String?> _changeInstagram(Future<void> Function() action) async {
    if (_instagramBusy) return null;
    _instagramBusy = true;
    notifyListeners();
    final error = await attempt(action);
    _instagramBusy = false;
    notifyListeners();
    return error;
  }

  Future<InstagramLink> instagramLink() async {
    late InstagramLink link;
    final error = await _changeInstagram(() async {
      link = await _creator.instagramConnect();
    });
    if (error != null) throw ServiceException(error);
    return link;
  }

  Future<InstagramConnectResult> connectDemoInstagram(InstagramLink link) async {
    late InstagramConnectResult result;
    final error = await _changeInstagram(() async {
      result = await _creator.connectDemoInstagram(link);
    });
    if (error != null) throw ServiceException(error);
    return result;
  }

  /// Loads the connection again, with the profile, whose followers and
  /// listing depend on it.
  Future<void> refreshInstagram() async {
    await Future.wait([_loadInstagram(), reloadProfile()]);
  }

  Future<String?> syncInstagram() => _changeInstagram(() async {
    await _creator.syncInstagram();
    await refreshInstagram();
  });

  Future<String?> disconnectInstagram() => _changeInstagram(() async {
    await _creator.disconnectInstagram();
    await refreshInstagram();
  });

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
