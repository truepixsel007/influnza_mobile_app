import '../core/network/json.dart';
import 'creator_listing.dart';
import 'service_offering.dart';

/// A recent Instagram post. [art] stands in for a picture where the app shows
/// none.
class PortfolioItem {
  const PortfolioItem({
    required this.type,
    required this.likes,
    required this.comments,
    required this.art,
    this.views,
    this.postedAt,
    this.caption = '',
    this.imageUrl,
  });

  factory PortfolioItem.fromJson(Json json, CreatorAvatar art) {
    // A Reel is mediaType VIDEO and mediaProductType REELS.
    final kind = [
      json.text(['mediaProductType']),
      json.text(['mediaType', 'media_type', 'type']),
    ].join(' ').toLowerCase();
    return PortfolioItem(
      type: kind.contains('video') || kind.contains('reel')
          ? ServiceType.reel
          : ServiceType.post,
      likes: json.whole(['likeCount', 'like_count', 'likes']),
      comments: json.whole(['commentsCount', 'comments_count', 'comments']),
      views: json.integer(['viewCount', 'views', 'playCount', 'reach']),
      postedAt: json.date(['timestamp', 'postedAt', 'createdAt']),
      caption: json.text(['caption']),
      // A Reel's mediaUrl is the video itself.
      imageUrl: json.str([
        'thumbnailUrl',
        'thumbnail_url',
        if (!kind.contains('video')) ...['mediaUrl', 'media_url'],
      ]),
      art: art,
    );
  }

  /// The newest posts, each with a different stand-in picture, starting at
  /// [first].
  static List<PortfolioItem> listFrom(
    List<Json> posts, {
    CreatorAvatar first = CreatorAvatar.shades,
  }) => [
    for (final (i, post) in posts.take(9).indexed)
      PortfolioItem.fromJson(
        post,
        CreatorAvatar.values[(first.index + i) % CreatorAvatar.values.length],
      ),
  ];

  final ServiceType type;
  final int likes;
  final int comments;
  final int? views;
  final DateTime? postedAt;
  final CreatorAvatar art;
  final String caption;
  final String? imageUrl;

  String get title => type == ServiceType.reel ? 'Reel' : 'Post';
}

class CreatorReview {
  const CreatorReview({
    required this.brand,
    required this.rating,
    required this.text,
    required this.date,
  });

  factory CreatorReview.fromJson(Json json) => CreatorReview(
    brand: json.text([
      'brand',
      'brandName',
      'brand.name',
      'author',
      'reviewerName',
      'buyerName',
    ], 'Brand'),
    rating: json.whole(['rating', 'stars']).clamp(0, 5),
    text: json.text(['comment', 'text', 'body']),
    date: json.date(['createdAt', 'date']) ?? DateTime.now(),
  );

  final String brand;
  final int rating;
  final String text;
  final DateTime date;
}

/// Reviews and their rating breakdown, from `/discovery/creators/{id}/reviews`.
class ReviewPage {
  const ReviewPage({
    required this.reviews,
    required this.average,
    required this.count,
    this.breakdown = const {},
  });

  factory ReviewPage.fromJson(Object? body) {
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final summary = json.obj(['summary', 'ratings', 'stats']) ?? json;
    final breakdownJson = summary.obj(['breakdown', 'distribution', 'counts']);
    final reviews = listOf(body, ['reviews']).map(CreatorReview.fromJson).toList();
    return ReviewPage(
      reviews: reviews,
      average: summary.decimal(['rating.average', 'average', 'averageRating', 'rating']),
      count: summary.whole([
        'rating.count',
        'count',
        'total',
        'reviewCount',
        'pagination.total',
      ], reviews.length),
      breakdown: {
        for (final MapEntry(:key, :value) in (breakdownJson ?? const {}).entries)
          if (int.tryParse(key) case final stars?) stars: asInt(value) ?? 0,
      },
    );
  }

  static const empty = ReviewPage(reviews: [], average: null, count: 0);

  final List<CreatorReview> reviews;
  final double? average;
  final int count;

  /// Number of reviews for each star rating.
  final Map<int, int> breakdown;
}

/// A creator's public profile, from `/discovery/creators/{id}`, with their
/// reviews.
class CreatorDetails {
  const CreatorDetails({
    required this.creator,
    required this.services,
    required this.portfolio,
    required this.reviews,
    this.joinedAt,
  });

  factory CreatorDetails.fromJson(Object? body, {ReviewPage reviews = ReviewPage.empty}) {
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final profile = {
      ...json,
      ...?json.obj(['creator', 'profile']),
      if (json.obj(['instagram']) case final instagram?) 'instagram': instagram,
    };
    final creator = CreatorListing.fromJson(profile);
    final services = json
        .objects(['services', 'creator.services'])
        .map(ServiceOffering.fromJson)
        .where((s) => s.isActive)
        .toList()
      ..sort((a, b) => a.pricePaise.compareTo(b.pricePaise));
    final posts = json.objects([
      'recentMedia',
      'recentPosts',
      'posts',
      'media',
      'instagram.recentPosts',
    ]);
    return CreatorDetails(
      creator: creator.withServicesFrom(services.firstOrNull?.pricePaise),
      services: services,
      portfolio: PortfolioItem.listFrom(posts, first: creator.avatar),
      reviews: reviews,
      joinedAt: profile.date(['createdAt', 'joinedAt', 'listedAt']),
    );
  }

  final CreatorListing creator;
  final List<ServiceOffering> services;
  final List<PortfolioItem> portfolio;
  final ReviewPage reviews;
  final DateTime? joinedAt;
}
