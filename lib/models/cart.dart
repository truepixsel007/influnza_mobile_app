import '../core/network/json.dart';
import 'catalog.dart';
import 'creator_listing.dart';
import 'service_offering.dart';

/// One service in the brand's cart, with its live price.
class CartItem {
  const CartItem({
    required this.serviceId,
    required this.title,
    required this.category,
    required this.creator,
    required this.pricePaise,
    required this.available,
    this.bookingAmountPaise,
    this.unavailableReason,
  });

  factory CartItem.fromJson(Json json) {
    final service = json.obj(['service']) ?? const <String, dynamic>{};
    final category =
        categoryFrom(service.pick(['category'])) ??
        categoryFrom(json.pick(['category'])) ??
        const ServiceCategory(id: '', slug: 'service', name: 'Service');
    final creatorJson = json.obj(['creator', 'service.creator']) ??
        <String, dynamic>{'id': json.text(['creatorId', 'service.creatorId'])};
    return CartItem(
      serviceId: json.str(['serviceId']) ?? service.text(['id', '_id']),
      title: service.str(['title', 'name']) ?? json.text(['title'], category.name),
      category: category,
      creator: CreatorListing.fromJson(creatorJson),
      pricePaise: json.integer(['pricePaise', 'listedPricePaise']) ??
          service.whole(['pricePaise', 'listedPricePaise']),
      bookingAmountPaise: json.integer(['bookingAmountPaise']),
      available: json.flag(['available', 'isAvailable'], true),
      unavailableReason: json.str(['unavailableReason']),
    );
  }

  final String serviceId;
  final String title;
  final ServiceCategory category;
  final CreatorListing creator;

  /// Listed price, platform fee included.
  final int pricePaise;
  final int? bookingAmountPaise;
  final bool available;
  final String? unavailableReason;

  ServiceType get type => ServiceType.fromSlug(category.slug);

  String get unavailableLabel => switch (unavailableReason) {
    'service_paused' => 'The creator paused this service',
    'service_archived' || 'service_removed' => 'This service was removed',
    'creator_unlisted' || 'creator_not_listed' => 'This creator isn’t taking bookings',
    final reason? => reason.replaceAll('_', ' '),
    null => 'Not available right now',
  };
}

/// From `GET /cart`. `payNowPaise` is charged at checkout; `payLaterPaise`
/// is paid order by order once each creator accepts.
class Cart {
  const Cart({
    this.items = const [],
    this.totalPaise = 0,
    this.payNowPaise = 0,
    this.payLaterPaise = 0,
  });

  factory Cart.fromJson(Object? body) {
    final root = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final json = root.obj(['cart']) ?? root;
    final totals = json.obj(['totals']) ?? json;
    final items = json.objects(['items']).map(CartItem.fromJson).toList();
    final total = totals.integer(['totalPaise']) ??
        items.where((i) => i.available).fold<int>(0, (s, i) => s + i.pricePaise);
    final now = totals.integer(['payNowPaise']) ?? total;
    return Cart(
      items: items,
      totalPaise: total,
      payNowPaise: now,
      payLaterPaise: totals.integer(['payLaterPaise']) ?? (total - now).clamp(0, total),
    );
  }

  static const empty = Cart();

  final List<CartItem> items;
  final int totalPaise;
  final int payNowPaise;
  final int payLaterPaise;

  bool get isEmpty => items.isEmpty;
  bool get hasPurchasable => items.any((i) => i.available);
  int get creatorCount => {for (final i in items) i.creator.id}.length;

  bool contains(String serviceId) => items.any((i) => i.serviceId == serviceId);
}
