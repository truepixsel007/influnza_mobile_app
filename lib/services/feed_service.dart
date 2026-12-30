import '../core/network/api_client.dart';
import '../core/network/json.dart';
import '../models/campaign.dart';
import '../models/creator_details.dart';
import '../models/creator_listing.dart';
import '../models/feed.dart';

/// The feed on the first tab: creators and their posts for brands, brands
/// and their campaigns for creators.
///
/// It comes from `/feed`. A server that does not have that yet, and brands
/// who have not signed in, get the same posts from `/discovery/creators` and
/// `/campaigns/open`, without likes, saves and follows.
class FeedService {
  FeedService(this._api);

  final ApiClient _api;

  static const pageSize = 8;

  /// Marks a position in the older endpoints, which count pages.
  static const _pagePrefix = 'page:';

  Future<FeedPage> page({
    required bool forCreator,
    required bool signedIn,
    FeedTab tab = FeedTab.forYou,
    String? next,
  }) async {
    if (next != null && next.startsWith(_pagePrefix)) {
      return _older(forCreator, int.parse(next.substring(_pagePrefix.length)));
    }
    if (!signedIn) return _older(forCreator, 1);
    final Object? body;
    try {
      body = await _api.get(
        '/feed',
        query: {'tab': tab.apiValue, 'cursor': next, 'limit': pageSize},
      );
    } on ApiException catch (e) {
      if (!e.isNotFound || tab != FeedTab.forYou) rethrow;
      return _older(forCreator, 1);
    }
    final json = objectOf(body);
    final posts = [
      for (final item in listOf(body, ['posts', 'feed']))
        ?FeedPost.fromJson(item),
    ];
    return FeedPage(
      posts: await Future.wait(posts.map(_withMedia)),
      next: json.str(['nextCursor', 'pagination.nextCursor', 'meta.nextCursor']),
    );
  }

  Future<FeedPage> _older(bool forCreator, int page) async {
    final body = forCreator
        ? await _api.get(
            '/campaigns/open',
            query: {'page': page, 'limit': pageSize},
          )
        : await _api.get(
            '/discovery/creators',
            auth: false,
            query: const CreatorFilter(
              sort: CreatorSort.rating,
            ).toQuery(page: page, limit: pageSize),
          );
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final posts = [
      for (final item in listOf(body, ['campaigns', 'creators']))
        if (forCreator) _campaignPost(item) else _creatorPost(item),
    ];
    final pages = json.whole(['pagination.totalPages', 'totalPages']);
    return FeedPage(
      posts: await Future.wait(posts.map(_withMedia)),
      next: page < pages ? '$_pagePrefix${page + 1}' : null,
      isSocial: false,
    );
  }

  static FeedPost _campaignPost(Json json) => CampaignPost(
    Campaign.fromJson(json),
    ownerId: json.str(['brand.id', 'brand.userId', 'brandId']),
  );

  static FeedPost _creatorPost(Json json) =>
      CreatorPost(CreatorListing.fromJson(json), const []);

  /// Adds a creator's recent posts when the list came without them. The
  /// creator is still worth showing when that fails.
  Future<FeedPost> _withMedia(FeedPost post) async {
    if (post is! CreatorPost || post.media.isNotEmpty) return post;
    try {
      final body = await _api.get(
        '/discovery/creators/${post.creator.id}',
        auth: false,
      );
      return post.copyWith(media: CreatorDetails.fromJson(body).portfolio);
    } on ApiException {
      return post;
    }
  }

  /// Followed accounts with something new, then suggestions.
  Future<List<FeedAccount>> rail({required bool forCreator}) async {
    final body = await _api.get('/feed/rail');
    final json = objectOf(body);
    final seen = <String>{};
    return [
      for (final item in [
        ...json.objects(['following', 'followed', 'accounts']),
        ...json.objects(['suggestions', 'suggested']),
        if (body is List || json['items'] is List) ...listOf(body),
      ])
        if (FeedAccount.fromJson(item, isCreator: !forCreator)
            case final account? when seen.add(account.id))
          account,
    ];
  }

  Future<void> setLiked(FeedPost post, bool liked) => liked
      ? _api.put('/engagement/${post.type}/${post.id}/like')
      : _api.delete('/engagement/${post.type}/${post.id}/like');

  Future<void> setSaved(FeedPost post, bool saved) => saved
      ? _api.put('/engagement/${post.type}/${post.id}/save')
      : _api.delete('/engagement/${post.type}/${post.id}/save');

  Future<void> setFollowing(String userId, bool following) => following
      ? _api.put('/follows/$userId')
      : _api.delete('/follows/$userId');
}
