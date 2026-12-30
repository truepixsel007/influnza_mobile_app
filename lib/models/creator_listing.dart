import '../core/network/json.dart';
import 'catalog.dart';
import 'social_platform.dart';

/// Follower bands from the Phase 1 creator segments.
enum FollowerBand {
  nano('Nano · 1K–10K', 1000, 10000),
  micro('Micro · 10K–100K', 10000, 100000),
  mid('Mid-tier · 100K–500K', 100000, 500000),
  macro('Macro · 500K+', 500000, null);

  const FollowerBand(this.label, this.min, this.max);

  final String label;
  final int min;
  final int? max;

  bool contains(int followers) =>
      followers >= min && (max == null || followers < max!);
}

/// 3D characters that stand in for a creator, and for their work, until the
/// booking is paid.
enum CreatorAvatar {
  shades,
  selfie,
  curls,
  headphones,
  studio,
  camera,
  laptop,
  celebration;

  /// The same character every time for the same creator.
  static CreatorAvatar forId(String id) {
    final code = id.codeUnits.fold(0, (sum, unit) => (sum * 31 + unit) & 0xFFFFFF);
    return values[code % values.length];
  }
}

/// A listed creator as a brand sees them in search, from
/// `/discovery/creators`. Their Instagram handle is left out, as it unlocks
/// once the brand has paid.
class CreatorListing {
  const CreatorListing({
    required this.id,
    required this.niches,
    required this.city,
    required this.languages,
    required this.bio,
    required this.followers,
    required this.avatar,
    this.state,
    this.engagementRate,
    this.averageViews,
    this.dealsCompleted,
    this.rating,
    this.reviewCount = 0,
    this.startingPricePaise,
    this.name,
    this.serviceNames = const [],
  });

  factory CreatorListing.fromJson(Json json) {
    final id = json.text(['id', '_id', 'creatorId']);
    final niches = [
      for (final item in (json.pick(['niches', 'creator.niches']) as List?) ?? const [])
        ?nicheFrom(item),
    ];
    return CreatorListing(
      id: id,
      name: json.str(['name', 'displayName', 'creator.name', 'user.name']),
      serviceNames: json.strings(['serviceCategories']),
      niches: niches,
      city: json.text(['city', 'location.city', 'creator.city']),
      state: json.str(['state', 'location.state']),
      languages: json.strings(['languages', 'creator.languages']),
      bio: json.text(['bio', 'about', 'creator.bio']),
      followers: json.whole([
        'followers',
        'followersCount',
        'instagram.followers',
        'instagram.followersCount',
        'stats.followers',
        'followersClaimed',
      ]),
      engagementRate: engagementFrom(json),
      averageViews: json.integer([
        'averageViews',
        'avgViews',
        'instagram.averageViews',
        'instagram.avgReach',
        'stats.averageViews',
      ]),
      dealsCompleted: json.integer([
        'completedOrders',
        'ordersCompleted',
        'dealsCompleted',
        'stats.completedOrders',
      ]),
      rating: json.decimal([
        'rating.average',
        'rating',
        'averageRating',
        'ratingAverage',
        'reviews.average',
        'stats.rating',
      ]),
      reviewCount: json.whole([
        'rating.count',
        'reviewCount',
        'reviewsCount',
        'ratingCount',
        'reviews.count',
      ]),
      startingPricePaise: json.integer([
        'startingPricePaise',
        'minPricePaise',
        'fromPricePaise',
      ]),
      avatar: CreatorAvatar.forId(id),
    );
  }

  final String id;

  /// Null when the API keeps it back.
  final String? name;

  /// The kinds of service they offer, such as `Instagram Reel`.
  final List<String> serviceNames;
  final List<Niche> niches;
  final String city;
  final String? state;
  final List<String> languages;
  final String bio;
  final int followers;

  /// A percentage such as 4.8, or null for creators verified by hand.
  final double? engagementRate;
  final int? averageViews;

  /// Null when the API does not say.
  final int? dealsCompleted;

  /// Null until the creator has a review.
  final double? rating;
  final int reviewCount;

  /// The lowest listed price, platform fee included.
  final int? startingPricePaise;
  final CreatorAvatar avatar;

  Niche? get niche => niches.firstOrNull;

  String get displayName => name ?? '${niche?.name ?? 'Verified'} creator';

  /// Followers on each connected platform. Only Instagram is connected today.
  Map<SocialPlatform, int> get socials => {SocialPlatform.instagram: followers};

  String get location => [city, ?state].where((p) => p.isNotEmpty).join(', ');

  CreatorListing withServicesFrom(int? startingPricePaise) => CreatorListing(
    id: id,
    name: name,
    serviceNames: serviceNames,
    niches: niches,
    city: city,
    state: state,
    languages: languages,
    bio: bio,
    followers: followers,
    engagementRate: engagementRate,
    averageViews: averageViews,
    dealsCompleted: dealsCompleted,
    rating: rating,
    reviewCount: reviewCount,
    startingPricePaise: startingPricePaise ?? this.startingPricePaise,
    avatar: avatar,
  );
}

extension CreatorListingFallback on CreatorListing {
  /// Fills what the detail response left out from the search result, and
  /// keeps the same avatar either way.
  CreatorListing withFallback(CreatorListing other) => CreatorListing(
    id: id.isNotEmpty ? id : other.id,
    name: name ?? other.name,
    serviceNames: serviceNames.isNotEmpty ? serviceNames : other.serviceNames,
    niches: niches.isNotEmpty ? niches : other.niches,
    city: city.isNotEmpty ? city : other.city,
    state: state ?? other.state,
    languages: languages.isNotEmpty ? languages : other.languages,
    bio: bio.isNotEmpty ? bio : other.bio,
    followers: followers > 0 ? followers : other.followers,
    engagementRate: engagementRate ?? other.engagementRate,
    averageViews: averageViews ?? other.averageViews,
    dealsCompleted: dealsCompleted ?? other.dealsCompleted,
    rating: rating ?? other.rating,
    reviewCount: reviewCount > 0 ? reviewCount : other.reviewCount,
    startingPricePaise: startingPricePaise ?? other.startingPricePaise,
    avatar: other.avatar,
  );
}

/// Engagement as a percentage. The API sends basis points: 228 is 2.28%.
double? engagementFrom(Json json) {
  final points = json.decimal(['instagram.engagementRateBp', 'engagementRateBp']);
  if (points != null) return points / 100;
  return _percent(
    json.decimal([
      'engagementRate',
      'instagram.engagementRate',
      'stats.engagementRate',
    ]),
  );
}

/// The API sends engagement either as a fraction (0.048) or a percentage.
double? _percent(double? value) =>
    value == null ? null : (value < 1 ? value * 100 : value);

enum CreatorSort {
  followers('Most followers', 'followers'),
  engagement('Best engagement', 'engagement'),
  rating('Top rated', 'rating');

  const CreatorSort(this.label, this.apiValue);

  final String label;
  final String apiValue;
}

/// Search filters, sent to `/discovery/creators` as query parameters.
class CreatorFilter {
  const CreatorFilter({
    this.query = '',
    this.niche,
    this.category,
    this.city,
    this.language,
    this.followerBand,
    this.maxPricePaise,
    this.sort = CreatorSort.followers,
  });

  final String query;
  final Niche? niche;
  final ServiceCategory? category;
  final String? city;
  final String? language;
  final FollowerBand? followerBand;

  /// Upper limit on the listed price, platform fee included.
  final int? maxPricePaise;
  final CreatorSort sort;

  /// Filters set in the filter sheet (search text and niche have own controls).
  int get activeCount => [
    city != null,
    language != null,
    followerBand != null,
    category != null,
    maxPricePaise != null,
    sort != CreatorSort.followers,
  ].where((active) => active).length;

  Map<String, Object?> toQuery({int page = 1, int limit = 24}) => {
    'q': query.trim(),
    'niche': niche?.slug,
    'category': category?.slug,
    'city': city,
    'language': language,
    'minFollowers': followerBand?.min,
    'maxFollowers': followerBand?.max,
    'maxPricePaise': maxPricePaise,
    'sort': sort.apiValue,
    'page': page,
    'limit': limit,
  };

  CreatorFilter copyWith({
    String? query,
    Niche? Function()? niche,
    ServiceCategory? Function()? category,
    String? Function()? city,
    String? Function()? language,
    FollowerBand? Function()? followerBand,
    int? Function()? maxPricePaise,
    CreatorSort? sort,
  }) => CreatorFilter(
    query: query ?? this.query,
    niche: niche == null ? this.niche : niche(),
    category: category == null ? this.category : category(),
    city: city == null ? this.city : city(),
    language: language == null ? this.language : language(),
    followerBand: followerBand == null ? this.followerBand : followerBand(),
    maxPricePaise: maxPricePaise == null ? this.maxPricePaise : maxPricePaise(),
    sort: sort ?? this.sort,
  );

  CreatorFilter withQuery(String query) => copyWith(query: query);

  CreatorFilter withNiche(Niche? niche) => copyWith(niche: () => niche);
}

/// One page of search results.
class CreatorPage {
  const CreatorPage({required this.creators, required this.total, this.hasMore = false});

  final List<CreatorListing> creators;
  final int total;
  final bool hasMore;
}
