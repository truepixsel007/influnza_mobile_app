import '../core/network/api_client.dart';
import '../models/feed.dart';
import '../services/feed_service.dart';
import 'base_view_model.dart';

/// The feed on the first tab, for the brand or the creator.
class FeedViewModel extends BaseViewModel {
  FeedViewModel(
    this._service, {
    required this.forCreator,
    required bool Function() isSignedIn,
  }) : _isSignedIn = isSignedIn;

  final FeedService _service;

  /// Creators see brands' campaigns, and brands see creators.
  final bool forCreator;
  final bool Function() _isSignedIn;

  LoadStatus _status = LoadStatus.loading;
  String? _error;
  bool _notListed = false;
  FeedTab _tab = FeedTab.forYou;
  List<FeedPost> _posts = const [];
  List<FeedAccount> _rail = const [];
  FeedAccount? _account;
  String? _next;
  bool _social = false;
  bool _loadingMore = false;
  String? _moreError;
  int _token = 0;
  final Set<String> _busy = {};

  LoadStatus get status => _status;
  String? get error => _error;

  /// The creator is not approved yet, so the API shows them no brands.
  bool get notListed => _notListed;
  FeedTab get tab => _tab;

  /// Whether posts can be liked and saved, and accounts followed.
  bool get isSocial => _social;
  bool get isLoadingMore => _loadingMore;

  /// Why the next page did not load. It is not tried again by scrolling.
  String? get moreError => _moreError;

  /// The account picked in the row, whose posts are the only ones shown.
  FeedAccount? get account => _account;

  List<FeedPost> get posts => switch (_account) {
    final account? => _posts.where(account.posted).toList(),
    null => _posts,
  };

  /// The accounts for the row, or those in the feed when the API has none.
  List<FeedAccount> get accounts {
    if (_rail.isNotEmpty) return _rail;
    final seen = <String>{};
    return [
      for (final account in _posts.map(FeedAccount.of))
        if (seen.add(account.id)) account,
    ];
  }

  Future<void> load() async {
    final token = ++_token;
    // A refresh keeps what is on screen until the new posts are here.
    if (_status != LoadStatus.ready) _status = LoadStatus.loading;
    _error = null;
    _loadingMore = false;
    _moreError = null;
    notifyListeners();
    try {
      final page = await _service.page(
        forCreator: forCreator,
        signedIn: _isSignedIn(),
        tab: _tab,
      );
      if (token != _token) return;
      _posts = page.posts;
      _next = page.next;
      _social = page.isSocial;
      _notListed = false;
      _status = LoadStatus.ready;
    } on Object catch (e) {
      if (token != _token) return;
      if (forCreator && e is ApiException && e.isForbidden) {
        _notListed = true;
        _posts = const [];
        _next = null;
        _status = LoadStatus.ready;
      } else {
        _status = LoadStatus.failed;
        _error = messageOf(e);
      }
    }
    if (_account case final account? when !_posts.any(account.posted)) {
      _account = null;
    }
    notifyListeners();
    if (_social && _status == LoadStatus.ready) await _loadRail(token);
  }

  /// Without it, the row shows the accounts in the feed.
  Future<void> _loadRail(int token) async {
    await attempt(() async {
      final rail = await _service.rail(forCreator: forCreator);
      if (token != _token) return;
      _rail = rail;
      notifyListeners();
    });
  }

  Future<void> loadMore() async {
    final next = _next;
    if (next == null ||
        _loadingMore ||
        _moreError != null ||
        _status != LoadStatus.ready) {
      return;
    }
    final token = _token;
    _loadingMore = true;
    notifyListeners();
    try {
      final page = await _service.page(
        forCreator: forCreator,
        signedIn: _isSignedIn(),
        tab: _tab,
        next: next,
      );
      if (token != _token) return;
      final seen = {for (final post in _posts) post.id};
      _posts = [
        ..._posts,
        for (final post in page.posts)
          if (seen.add(post.id)) post,
      ];
      _next = page.next;
    } on Object catch (e) {
      if (token != _token) return;
      _moreError = messageOf(e);
    }
    _loadingMore = false;
    notifyListeners();
  }

  Future<void> retryMore() {
    _moreError = null;
    return loadMore();
  }

  void showTab(FeedTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    _account = null;
    _posts = const [];
    _status = LoadStatus.loading;
    load();
  }

  /// Shows only [account]'s posts, or everyone's again when it is picked
  /// twice.
  void pickAccount(FeedAccount? account) {
    _account = account?.id == _account?.id ? null : account;
    notifyListeners();
  }

  void _replace(bool Function(FeedPost) test, FeedPost Function(FeedPost) change) {
    _posts = [for (final post in _posts) test(post) ? change(post) : post];
    notifyListeners();
  }

  /// Shows a tap at once, and takes it back if the API refuses.
  Future<String?> _toggle(
    String key,
    bool Function(FeedPost) test,
    FeedPost Function(FeedPost) change,
    FeedPost Function(FeedPost) undo,
    Future<void> Function() request,
  ) async {
    if (!_busy.add(key)) return null;
    _replace(test, change);
    final error = await attempt(request);
    if (error != null) _replace(test, undo);
    _busy.remove(key);
    return error;
  }

  Future<String?> toggleLiked(FeedPost post) {
    final liked = !post.isLiked;
    final step = liked ? 1 : -1;
    return _toggle(
      'like ${post.id}',
      (p) => p.id == post.id,
      (p) => p.copyWith(isLiked: liked, likes: p.likes + step),
      (p) => p.copyWith(isLiked: !liked, likes: p.likes - step),
      () => _service.setLiked(post, liked),
    );
  }

  Future<String?> toggleSaved(FeedPost post) => _toggle(
    'save ${post.id}',
    (p) => p.id == post.id,
    (p) => p.copyWith(isSaved: !post.isSaved),
    (p) => p.copyWith(isSaved: post.isSaved),
    () => _service.setSaved(post, !post.isSaved),
  );

  /// Follows or unfollows the account behind [post], in all its posts.
  Future<String?> toggleFollowing(FeedPost post) async {
    final owner = post.ownerId;
    if (owner == null) return null;
    return _toggle(
      'follow $owner',
      (p) => p.ownerId == owner,
      (p) => p.copyWith(isFollowing: !post.isFollowing),
      (p) => p.copyWith(isFollowing: post.isFollowing),
      () => _service.setFollowing(owner, !post.isFollowing),
    );
  }
}
