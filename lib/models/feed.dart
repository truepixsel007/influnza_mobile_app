import '../core/network/json.dart';
import 'campaign.dart';
import 'creator_details.dart';
import 'creator_listing.dart';

enum FeedTab {
  forYou('For you', 'for_you'),
  following('Following', 'following'),
  saved('Saved', 'saved');

  const FeedTab(this.label, this.apiValue);

  final String label;
  final String apiValue;
}

/// One post in the feed. Brands see [CreatorPost]s and creators see
/// [CampaignPost]s.
sealed class FeedPost {
  const FeedPost({
    this.ownerId,
    this.likes = 0,
    this.comments = 0,
    this.isLiked = false,
    this.isSaved = false,
    this.isFollowing = false,
  });

  /// Reads an item of `/feed`. Null for a kind the app does not know.
  static FeedPost? fromJson(Json json) {
    final engagement = {...json, ...?json.obj(['engagement'])};
    final viewer = {...engagement, ...?engagement.obj(['viewer', 'me'])};
    final likes = engagement.whole(['likeCount', 'likesCount', 'likes']);
    final comments = engagement.whole([
      'commentCount',
      'commentsCount',
      'comments',
    ]);
    final isLiked = viewer.flag(['liked', 'isLiked', 'likedByMe']);
    final isSaved = viewer.flag(['saved', 'isSaved', 'savedByMe']);
    final isFollowing = viewer.flag([
      'following',
      'isFollowing',
      'creator.following',
      'creator.isFollowing',
      'brand.following',
      'campaign.brand.following',
    ]);

    // An item is the record itself, or wraps it with its kind.
    final campaign =
        json.obj(['campaign']) ??
        (json.text(['type', 'kind']) == 'campaign' || json['budget'] != null
            ? json.obj(['item', 'post', 'data']) ?? json
            : null);
    if (campaign != null) {
      final merged = {'brand': ?json['brand'], ...campaign};
      final post = Campaign.fromJson(merged);
      if (post.id.isEmpty) return null;
      return CampaignPost(
        post,
        coverUrl: merged.str(['coverUrl', 'cover.url', 'coverImageUrl', 'cover']),
        ownerId: merged.str(['brand.userId', 'brand.id', 'brandId']),
        likes: likes,
        comments: comments,
        isLiked: isLiked,
        isSaved: isSaved,
        isFollowing: isFollowing,
      );
    }
    final creator = json.obj(['creator', 'item', 'data']) ?? json;
    final details = CreatorDetails.fromJson({
      ...creator,
      ...json,
      'creator': creator,
    });
    if (details.creator.id.isEmpty) return null;
    return CreatorPost(
      details.creator,
      details.portfolio,
      ownerId: creator.str(['userId', 'user.id']) ?? details.creator.id,
      likes: likes,
      comments: comments,
      isLiked: isLiked,
      isSaved: isSaved,
      isFollowing: isFollowing,
    );
  }

  /// The creator or campaign.
  String get id;

  /// What `/engagement/{type}/{id}` calls it.
  String get type;

  /// The account that posted it, to follow. Null when the API does not say.
  final String? ownerId;
  final int likes;
  final int comments;
  final bool isLiked;
  final bool isSaved;
  final bool isFollowing;

  FeedPost copyWith({
    int? likes,
    bool? isLiked,
    bool? isSaved,
    bool? isFollowing,
  });
}

/// A creator with their recent Instagram posts, for brands.
class CreatorPost extends FeedPost {
  const CreatorPost(
    this.creator,
    this.media, {
    super.ownerId,
    super.likes,
    super.comments,
    super.isLiked,
    super.isSaved,
    super.isFollowing,
  });

  final CreatorListing creator;
  final List<PortfolioItem> media;

  @override
  String get id => creator.id;

  @override
  String get type => 'creator';

  @override
  CreatorPost copyWith({
    int? likes,
    bool? isLiked,
    bool? isSaved,
    bool? isFollowing,
    List<PortfolioItem>? media,
  }) => CreatorPost(
    creator,
    media ?? this.media,
    ownerId: ownerId,
    likes: likes ?? this.likes,
    comments: comments,
    isLiked: isLiked ?? this.isLiked,
    isSaved: isSaved ?? this.isSaved,
    isFollowing: isFollowing ?? this.isFollowing,
  );
}

/// A brand's campaign, for creators.
class CampaignPost extends FeedPost {
  const CampaignPost(
    this.campaign, {
    this.coverUrl,
    super.ownerId,
    super.likes,
    super.comments,
    super.isLiked,
    super.isSaved,
    super.isFollowing,
  });

  final Campaign campaign;
  final String? coverUrl;

  @override
  String get id => campaign.id;

  @override
  String get type => 'campaign';

  @override
  CampaignPost copyWith({
    int? likes,
    bool? isLiked,
    bool? isSaved,
    bool? isFollowing,
  }) => CampaignPost(
    campaign,
    coverUrl: coverUrl,
    ownerId: ownerId,
    likes: likes ?? this.likes,
    comments: comments,
    isLiked: isLiked ?? this.isLiked,
    isSaved: isSaved ?? this.isSaved,
    isFollowing: isFollowing ?? this.isFollowing,
  );
}

/// A brand or creator in the row above the feed.
class FeedAccount {
  const FeedAccount({
    required this.id,
    required this.name,
    this.creator,
    this.hasNew = false,
  });

  /// An account in `/feed/rail`.
  static FeedAccount? fromJson(Json json, {required bool isCreator}) {
    final account = {
      ...json,
      ...?json.obj(['account', 'user', isCreator ? 'creator' : 'brand']),
    };
    final id = account.text(['id', '_id', 'userId']);
    if (id.isEmpty) return null;
    final creator = isCreator ? CreatorListing.fromJson(account) : null;
    return FeedAccount(
      id: id,
      name:
          creator?.displayName ??
          account.text(['name', 'businessName', 'brandName'], 'A brand'),
      creator: creator,
      hasNew: json.flag(['hasNew', 'isNew', 'hasNewContent']),
    );
  }

  /// Who posted [post].
  factory FeedAccount.of(FeedPost post) => switch (post) {
    CreatorPost(:final creator) => FeedAccount(
      id: creator.id,
      name: creator.displayName,
      creator: creator,
    ),
    CampaignPost(:final campaign, :final ownerId) => FeedAccount(
      id: ownerId ?? campaign.brand,
      name: campaign.brand,
    ),
  };

  final String id;
  final String name;

  /// Set for creators, whose profile opens from the row.
  final CreatorListing? creator;
  final bool hasNew;

  bool posted(FeedPost post) => FeedAccount.of(post).id == id;
}

class FeedPage {
  const FeedPage({required this.posts, this.next, this.isSocial = true});

  final List<FeedPost> posts;

  /// Where the next page starts. Null on the last one.
  final String? next;

  /// Whether the API can like, save and follow. False while the feed is put
  /// together from the older endpoints.
  final bool isSocial;
}
