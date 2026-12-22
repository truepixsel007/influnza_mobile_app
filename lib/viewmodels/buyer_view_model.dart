import 'dart:async';

import '../models/catalog.dart';
import '../models/creator_listing.dart';
import '../models/order.dart';
import '../services/buyer_service.dart';
import '../services/catalog_service.dart';
import '../services/favourites_service.dart';
import '../services/order_service.dart';
import '../services/service_exception.dart';
import 'base_view_model.dart';

/// State shared by every tab of the Brand app except the cart.
class BuyerViewModel extends BaseViewModel {
  BuyerViewModel(
    this._buyer,
    this._catalog,
    this._orders, {
    required bool Function() isSignedIn,
    FavouritesService favourites = const FavouritesService(),
    String? userId,
  }) : _isSignedIn = isSignedIn,
       _favourites = favourites,
       _userId = userId {
    _savedLoad = _loadSaved();
  }

  final BuyerService _buyer;
  final CatalogService _catalog;
  final OrderService _orders;
  final bool Function() _isSignedIn;
  final FavouritesService _favourites;

  /// Whose favourites these are. Null for a guest.
  final String? _userId;
  late final Future<void> _savedLoad;

  LoadStatus _status = LoadStatus.loading;
  String? _error;
  Catalog _catalogData = Catalog.empty;
  List<CreatorListing> _topCreators = const [];
  List<String> _cities = const [];
  List<Order> _orderList = const [];
  String? _ordersError;
  bool _ordersLoaded = false;
  final Set<String> _saved = {};

  /// Hearts tapped before the stored ones were read, which win over them.
  final Set<String> _touched = {};

  CreatorFilter _filter = const CreatorFilter();
  LoadStatus _searchStatus = LoadStatus.loading;
  String? _searchError;
  List<CreatorListing> _results = const [];

  /// The filter that [_results] answer.
  CreatorFilter? _resultsFilter;
  int _total = 0;
  int _page = 1;
  bool _hasMore = false;
  bool _loadingMore = false;
  int _searchToken = 0;
  Timer? _debounce;

  LoadStatus get status => _status;
  String? get error => _error;
  Catalog get catalog => _catalogData;
  List<Niche> get niches => _catalogData.niches;
  List<ServiceCategory> get categories => _catalogData.categories;
  List<String> get languages => _catalogData.languages;
  List<String> get cities => _cities;
  List<CreatorListing> get topCreators => _topCreators;
  List<Order> get orders => _orderList;
  String? get ordersError => _ordersError;

  /// The first load of [orders] has not finished. Guests have none to load.
  bool get ordersLoading => _isSignedIn() && !_ordersLoaded;
  bool isSaved(String id) => _saved.contains(id);

  CreatorFilter get filter => _filter;
  LoadStatus get searchStatus => _searchStatus;
  String? get searchError => _searchError;
  List<CreatorListing> get results => _results;
  int get total => _total;
  bool get hasMore => _hasMore;
  bool get isLoadingMore => _loadingMore;

  Future<void> load() async {
    // A refresh keeps what is on screen until the new data is here.
    if (_status != LoadStatus.ready) _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _catalog.catalog(),
        _buyer.searchCreators(
          const CreatorFilter(sort: CreatorSort.rating),
        ),
      ]);
      _catalogData = results[0] as Catalog;
      _topCreators = (results[1] as CreatorPage).creators;
      _status = LoadStatus.ready;
    } on ServiceException catch (e) {
      _status = LoadStatus.failed;
      _error = e.message;
    }
    notifyListeners();
    if (_status != LoadStatus.ready) return;
    unawaited(_loadCities());
    unawaited(loadOrders());
    unawaited(search());
  }

  Future<void> _loadCities() async {
    try {
      _cities = await _catalog.cities();
      notifyListeners();
    } on ServiceException {
      // The city filter is simply empty.
    }
  }

  /// The brand's orders, newest first. Guests have none.
  Future<void> loadOrders() async {
    if (!_isSignedIn()) {
      _orderList = const [];
      notifyListeners();
      return;
    }
    try {
      _orderList = (await _orders.orders()).orders;
      _ordersError = null;
    } on ServiceException catch (e) {
      _ordersError = e.message;
    }
    _ordersLoaded = true;
    notifyListeners();
  }

  /// Puts an order loaded elsewhere in place of the listed copy.
  void replaceOrder(Order order) {
    final exists = _orderList.any((o) => o.id == order.id);
    _orderList = exists
        ? [for (final o in _orderList) o.id == order.id ? order : o]
        : [order, ..._orderList];
    notifyListeners();
  }

  Future<void> _loadSaved() async {
    final userId = _userId;
    final stored = await (userId == null
        ? _favourites.load(null)
        : _favourites.loadSignedIn(userId));
    _saved.addAll(stored.difference(_touched));
    notifyListeners();
  }

  /// Adds a creator to the favourites or takes them out. Shows at once, and
  /// is stored in the background.
  Future<void> toggleSaved(String id) async {
    _touched.add(id);
    if (!_saved.remove(id)) _saved.add(id);
    notifyListeners();
    await _savedLoad;
    await _favourites.save(_userId, {..._saved});
  }

  /// Changes the filter and searches again. Typing waits for a pause and
  /// keeps the last results until then. Any other change clears them, so
  /// creators of one category never show under another.
  void updateFilter(CreatorFilter filter) {
    final typed = filter.query != _filter.query;
    _filter = filter;
    _debounce?.cancel();
    // Drops replies on their way, and paging, which belong to the old filter.
    _searchToken++;
    _hasMore = false;
    if (typed) {
      notifyListeners();
      _debounce = Timer(const Duration(milliseconds: 350), search);
    } else {
      _results = const [];
      _total = 0;
      search();
    }
  }

  void clearFilters() => updateFilter(const CreatorFilter());

  Future<void> search() async {
    final token = ++_searchToken;
    _searchStatus = LoadStatus.loading;
    _searchError = null;
    notifyListeners();
    try {
      final filter = _filter;
      final page = await _buyer.searchCreators(filter);
      if (token != _searchToken) return;
      _resultsFilter = filter;
      _results = page.creators;
      _total = page.total;
      _hasMore = page.hasMore;
      _page = 1;
      _searchStatus = LoadStatus.ready;
    } on ServiceException catch (e) {
      if (token != _searchToken) return;
      // After a failed refresh the list still holds. After a failed search for
      // something else it would be wrong.
      if (_resultsFilter != _filter) _results = const [];
      _searchStatus = LoadStatus.failed;
      _searchError = e.message;
    }
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (!_hasMore || _loadingMore || _searchStatus != LoadStatus.ready) return;
    final token = _searchToken;
    _loadingMore = true;
    notifyListeners();
    try {
      final page = await _buyer.searchCreators(_filter, page: _page + 1);
      if (token != _searchToken) return;
      _page++;
      _results = [..._results, ...page.creators];
      _hasMore = page.hasMore;
    } on ServiceException {
      _hasMore = false;
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
