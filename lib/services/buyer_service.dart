import '../core/network/api_client.dart';
import '../core/network/json.dart';
import '../models/cart.dart';
import '../models/creator_details.dart';
import '../models/creator_listing.dart';

/// Creator search and profiles (public), and the brand's cart.
class BuyerService {
  BuyerService(this._api);

  final ApiClient _api;

  static const pageSize = 24;

  // ---------------------------------------------------------- discovery

  Future<CreatorPage> searchCreators(CreatorFilter filter, {int page = 1}) async {
    final body = await _api.get(
      '/discovery/creators',
      auth: false,
      query: filter.toQuery(page: page, limit: pageSize),
    );
    final creators = listOf(body, ['creators']).map(CreatorListing.fromJson).toList();
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final total = json.integer(['total', 'meta.total', 'pagination.total']) ?? creators.length;
    final pages = json.integer(['totalPages', 'meta.totalPages', 'pagination.totalPages']);
    final more = json.pick(['hasMore', 'meta.hasMore', 'pagination.hasMore', 'hasNext']);
    return CreatorPage(
      creators: creators,
      total: total,
      hasMore: more is bool
          ? more
          : pages != null
          ? page < pages
          : (page - 1) * pageSize + creators.length < total,
    );
  }

  /// The public profile and the first page of reviews.
  Future<CreatorDetails> creatorDetails(String id) async {
    final results = await Future.wait([
      _api.get('/discovery/creators/$id', auth: false),
      reviews(id).catchError((_) => ReviewPage.empty),
    ]);
    return CreatorDetails.fromJson(results[0], reviews: results[1] as ReviewPage);
  }

  Future<ReviewPage> reviews(String creatorId, {int page = 1}) async => ReviewPage.fromJson(
    await _api.get(
      '/discovery/creators/$creatorId/reviews',
      auth: false,
      query: {'page': page, 'limit': 10},
    ),
  );

  // --------------------------------------------------------------- cart

  Future<Cart> cart() async => Cart.fromJson(await _api.get('/cart'));

  /// Adding a service already in the cart does nothing. Up to 10 services.
  Future<Cart> addToCart(String serviceId) async {
    await _api.post('/cart/items', body: {'serviceId': serviceId});
    return cart();
  }

  Future<Cart> removeFromCart(String serviceId) async {
    await _api.delete('/cart/items/$serviceId');
    return cart();
  }
}
