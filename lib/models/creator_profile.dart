import 'package:flutter/foundation.dart' show setEquals;

import '../core/network/json.dart';
import 'catalog.dart';
import 'creator_details.dart' show PortfolioItem;
import 'creator_listing.dart' show engagementFrom;
import 'social_platform.dart';

/// Where the creator's profile is in admin review.
enum ProfileStatus {
  draft('Not submitted'),
  pendingReview('Under review'),
  approved('Approved'),
  changesRequested('Changes requested'),
  rejected('Not approved'),
  suspended('Suspended');

  const ProfileStatus(this.label);

  final String label;

  static ProfileStatus fromApi(String? value) => switch (value) {
    'pending_review' || 'pending' || 'submitted' || 'in_review' => pendingReview,
    'approved' || 'active' || 'listed' => approved,
    'changes_requested' => changesRequested,
    'rejected' => rejected,
    'suspended' || 'hidden' => suspended,
    _ => draft,
  };

  /// The profile can be sent for review from these.
  bool get canSubmit =>
      this == draft || this == changesRequested || this == rejected;
}

/// One thing the creator must finish before submitting the profile.
class ChecklistItem {
  const ChecklistItem({required this.key, required this.label, required this.done});

  final String key;
  final String label;
  final bool done;

  static const _labels = {
    'bio': 'Bio of 50 characters or more',
    'niche': 'At least one niche',
    'niches': 'At least one niche',
    'location': 'City and state',
    'city': 'City and state',
    'language': 'At least one language',
    'languages': 'At least one language',
    'service': 'An active service',
    'services': 'An active service',
    'instagram': 'Instagram verification',
    'verification': 'Instagram verification',
  };

  /// Reads a list of items, or a map of item to done.
  static List<ChecklistItem> listFrom(Object? value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();
      final items = json['items'] ?? json['checklist'];
      if (items != null) return listFrom(items);
      return [
        for (final MapEntry(:key, :value) in json.entries)
          if (value is bool)
            ChecklistItem(key: key, label: _labels[key] ?? _humanize(key), done: value),
      ];
    }
    return [
      for (final item in asObjects(value))
        ChecklistItem(
          key: item.text(['key', 'id', 'name']),
          label: item.str(['label', 'title', 'description']) ??
              _labels[item.text(['key', 'id', 'name'])] ??
              _humanize(item.text(['key', 'id', 'name'])),
          done: item.flag(['done', 'complete', 'completed', 'ok', 'met']),
        ),
    ];
  }
}

String _humanize(String key) {
  final words = key
      .replaceAllMapped(RegExp('([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
      .replaceAll(RegExp('[_-]+'), ' ')
      .trim();
  return words.isEmpty ? key : words[0].toUpperCase() + words.substring(1).toLowerCase();
}

/// The signed-in creator's own profile, from `/creators/me`.
class CreatorProfile {
  const CreatorProfile({
    required this.id,
    required this.name,
    required this.bio,
    required this.niches,
    required this.city,
    required this.state,
    required this.languages,
    required this.status,
    required this.followers,
    this.engagementRate,
    this.rating,
    this.reviewCount = 0,
    this.checklist = const [],
    this.isListed = false,
    this.hiddenReasons = const [],
    this.reviewNote,
    this.instagramHandle,
  });

  factory CreatorProfile.fromJson(Object? body) {
    final root = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final json = {...root, ...?root.obj(['creator', 'profile'])};
    final visibility = root.obj(['visibility', 'publicVisibility']) ??
        json.obj(['visibility']) ??
        const <String, dynamic>{};
    return CreatorProfile(
      id: json.text(['id', '_id']),
      name: json.text(['name', 'user.name', 'displayName']),
      bio: json.text(['bio']),
      niches: [
        for (final item in (json.pick(['niches']) as List?) ?? const [])
          ?nicheFrom(item),
      ],
      city: json.text(['city']),
      state: json.text(['state']),
      languages: json.strings(['languages']),
      status: ProfileStatus.fromApi(
        json.str(['review.status', 'profileStatus', 'status']),
      ),
      followers: json.whole([
        'followers',
        'instagram.followers',
        'instagram.followersCount',
        'followersClaimed',
      ]),
      engagementRate: engagementFrom(json),
      rating: json.decimal([
        'rating.average',
        'rating',
        'averageRating',
        'ratingAverage',
      ]),
      reviewCount: json.whole(['rating.count', 'reviewCount', 'ratingCount']),
      checklist: ChecklistItem.listFrom(
        root.pick(['checklist', 'completion', 'completion.items']) ??
            json.pick(['checklist', 'completion']),
      ),
      isListed: visibility.flag(['listed', 'isListed', 'visible', 'public']),
      hiddenReasons: visibility.strings(['reasons', 'missing', 'blockers']),
      reviewNote: json.str(['review.note', 'review.reason', 'reviewNote']),
      instagramHandle: json.str([
        'instagramHandle',
        'instagram.username',
        'instagram.handle',
      ]),
    );
  }

  final String id;
  final String name;
  final String bio;
  final List<Niche> niches;
  final String city;
  final String state;
  final List<String> languages;
  final ProfileStatus status;
  final int followers;
  final double? engagementRate;
  final double? rating;
  final int reviewCount;
  final List<ChecklistItem> checklist;

  /// True when brands can find the creator in search.
  final bool isListed;
  final List<String> hiddenReasons;

  /// What the admin said when asking for changes or rejecting.
  final String? reviewNote;
  final String? instagramHandle;

  Map<SocialPlatform, int> get socials => {SocialPlatform.instagram: followers};

  bool get isChecklistComplete =>
      checklist.isNotEmpty && checklist.every((item) => item.done);

  /// Needs every checklist item, and a status that allows submitting.
  bool get canSubmit => status.canSubmit && isChecklistComplete;

  bool get hasDetails =>
      bio.trim().length >= 50 &&
      niches.isNotEmpty &&
      city.isNotEmpty &&
      state.isNotEmpty &&
      languages.isNotEmpty;
}

/// What a creator edits with `PUT /creators/me`. Only set fields are sent.
class ProfileUpdate {
  const ProfileUpdate({this.bio, this.niches, this.city, this.state, this.languages});

  final String? bio;

  /// From the catalog, which has the ids the API needs. Niches on a profile
  /// can come without one.
  final List<Niche>? niches;
  final String? city;
  final String? state;
  final List<String>? languages;

  bool get isEmpty => toJson().isEmpty;

  /// Only the fields that differ from [saved]. Any edit marks an approved
  /// profile as changed for the admins, so untouched fields are left out.
  ProfileUpdate changesFrom(CreatorProfile? saved) {
    if (saved == null) return this;
    bool differs<T>(List<T>? now, List<T> before) =>
        now != null && !setEquals(now.toSet(), before.toSet());
    return ProfileUpdate(
      bio: bio == saved.bio.trim() ? null : bio,
      niches: differs(niches, saved.niches) ? niches : null,
      city: city == saved.city.trim() ? null : city,
      state: state == saved.state ? null : state,
      languages: differs(languages, saved.languages) ? languages : null,
    );
  }

  Json toJson() => {
    'bio': ?bio,
    'nicheIds': ?niches?.map((n) => n.id).toList(),
    'city': ?city,
    'state': ?state,
    'languages': ?languages,
  };
}

enum VerificationStatus {
  none('Not verified'),
  pending('Verification pending'),
  approved('Verified'),
  rejected('Verification rejected');

  const VerificationStatus(this.label);

  final String label;

  static VerificationStatus fromApi(String? value) => switch (value) {
    'pending' || 'pending_review' || 'submitted' => pending,
    'approved' || 'verified' => approved,
    'rejected' => rejected,
    _ => none,
  };

  /// Enough to submit the profile.
  bool get isUnderwayOrDone => this == pending || this == approved;
}

/// The creator's Instagram connection, from `/instagram/status`.
class InstagramStatus {
  const InstagramStatus({
    required this.connected,
    required this.verification,
    this.username,
    this.followers,
    this.mediaCount,
    this.method,
    this.connectionState,
    this.lastSyncedAt,
    this.isDemo = false,
    this.name,
    this.accountType,
    this.engagementRate,
    this.averageLikes,
    this.reach,
    this.views,
    this.accountsEngaged,
    this.interactions,
    this.posts = const [],
  });

  factory InstagramStatus.fromJson(Object? body) {
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final account = json.obj(['account', 'instagram', 'profile', 'connection']) ??
        const <String, dynamic>{};
    final connection = json.str(['connection.status', 'connectionStatus', 'status']);
    // The API sends `connection: null` until an account is connected.
    final hasAccount = json.str(['connection.username']) != null &&
        !const {'revoked', 'expired', 'disconnected', 'error'}.contains(connection);
    final insights = _insights(json.pick(['insights', 'connection.insights']));
    int? insight(List<String> names) => names
        .map((name) => insights[name])
        .nonNulls
        .firstOrNull;
    return InstagramStatus(
      connected: json.flag(['connected', 'isConnected', 'connection.connected']) ||
          connection == 'connected' ||
          connection == 'active' ||
          hasAccount,
      isDemo: json.str(['provider']) == 'mock',
      name: account.str(['name', 'displayName', 'fullName']),
      accountType: account.str(['accountType', 'account_type']),
      engagementRate: engagementFrom({...account, 'instagram': account}),
      averageLikes: account.integer(['avgLikes', 'averageLikes']),
      reach: insight(['reach']),
      views: insight(['views', 'impressions']),
      accountsEngaged: insight(['accountsengaged']),
      interactions: insight(['totalinteractions', 'interactions']),
      posts: PortfolioItem.listFrom(json.objects(['recentMedia', 'connection.recentMedia'])),
      verification: VerificationStatus.fromApi(
        json.str([
          'verification.status',
          'verificationStatus',
          'creator.verificationStatus',
        ]),
      ),
      method: json.str(['verification.method', 'verificationMethod']),
      username: json.str(['username', 'handle']) ??
          account.str(['username', 'handle']),
      followers: json.integer(['followers', 'followersCount']) ??
          account.integer(['followersCount', 'followers', 'followers_count']),
      mediaCount: account.integer(['mediaCount', 'media_count']),
      connectionState: connection,
      lastSyncedAt: json.date(['lastSyncedAt', 'syncedAt']) ??
          account.date(['lastSyncedAt', 'syncedAt']),
    );
  }

  /// Every number in `insights` by its name, in small letters without
  /// separators. The API's documentation does not say how they are nested.
  static Map<String, int> _insights(Object? value, [String name = '']) {
    if (value is Map) {
      final named = value['name'] ?? value['metric'];
      return {
        for (final MapEntry(:key, value: child) in value.entries)
          ..._insights(
            child,
            const {'value', 'total', 'total_value', 'totalValue'}.contains(key)
                ? (named is String ? named : name)
                : '$key',
          ),
      };
    }
    if (value is List) {
      return {for (final item in value) ..._insights(item, name)};
    }
    return value is num
        ? {name.toLowerCase().replaceAll(RegExp('[^a-z]'), ''): value.round()}
        : const {};
  }

  static const unknown = InstagramStatus(
    connected: false,
    verification: VerificationStatus.none,
  );

  final bool connected;
  final VerificationStatus verification;

  /// `instagram` or `manual`.
  final String? method;
  final String? username;
  final int? followers;
  final int? mediaCount;
  final String? connectionState;
  final DateTime? lastSyncedAt;

  /// Whether the server connects a made-up account instead of a real one, as
  /// development servers do.
  final bool isDemo;
  final String? name;
  final String? accountType;

  /// A percentage.
  final double? engagementRate;
  final int? averageLikes;

  /// Over the last 28 days, like the three below.
  final int? reach;
  final int? views;
  final int? accountsEngaged;
  final int? interactions;
  final List<PortfolioItem> posts;

  /// For example `Demo Creator · Creator account`.
  String get accountLabel => [
    ?name,
    ?switch (accountType?.toUpperCase()) {
      'MEDIA_CREATOR' || 'CREATOR' => 'Creator account',
      'BUSINESS' => 'Business account',
      _ => null,
    },
  ].join(' · ');

  /// Was connected, but Instagram no longer lets the API in.
  bool get needsReconnect =>
      !connected && const {'revoked', 'expired'}.contains(connectionState);

  String get summary {
    if (connected && username != null) return '@$username connected';
    if (verification == VerificationStatus.pending) {
      return method == 'manual'
          ? 'Manual check requested'
          : 'Connected, waiting for approval';
    }
    if (verification == VerificationStatus.approved) return 'Verified';
    if (verification == VerificationStatus.rejected) {
      return 'Not approved. Try again or ask for a manual check.';
    }
    return 'Needs a professional account. Switching is free.';
  }
}

/// Where the creator is paid, masked, from `/payouts/account`.
class PayoutAccount {
  const PayoutAccount({
    required this.method,
    required this.holderName,
    required this.maskedNumber,
    this.ifsc,
  });

  static PayoutAccount? fromJson(Object? body) {
    if (body is! Map) return null;
    final root = body.cast<String, dynamic>();
    final json = root.obj(['account', 'payoutAccount', 'data']) ?? root;
    final number = json.str([
      'accountNumberMasked',
      'maskedAccountNumber',
      'accountNumber',
      'last4',
      'accountLast4',
    ]);
    if (number == null) return null;
    return PayoutAccount(
      method: json.text(['method'], 'bank'),
      holderName: json.text(['accountHolderName', 'holderName', 'name']),
      maskedNumber: number.length <= 4 ? '••••$number' : number,
      ifsc: json.str(['ifsc']),
    );
  }

  final String method;
  final String holderName;
  final String maskedNumber;
  final String? ifsc;

  String get summary {
    final digits = maskedNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final last = digits.length >= 4 ? digits.substring(digits.length - 4) : digits;
    return last.isEmpty ? 'Bank account saved' : 'Account ending $last';
  }
}

/// One line of the creator's earnings.
class EarningEntry {
  const EarningEntry({
    required this.title,
    required this.amountPaise,
    required this.status,
    this.date,
  });

  factory EarningEntry.fromJson(Json json) => EarningEntry(
    title: json.text([
      'brandName',
      'brand.name',
      'service.title',
      'serviceTitle',
      'reference',
      'title',
    ], 'Order'),
    amountPaise: json.whole([
      'amountPaise',
      'earningPaise',
      'creatorEarningPaise',
      'creatorPricePaise',
      'payoutPaise',
    ]),
    status: json.text(['status'], 'pending'),
    date: json.date(['paidAt', 'completedAt', 'createdAt', 'date']),
  );

  final String title;
  final int amountPaise;
  final String status;
  final DateTime? date;
}

/// From `/payouts/earnings`.
class Earnings {
  const Earnings({
    required this.totalPaise,
    required this.paidPaise,
    required this.owedPaise,
    required this.entries,
    required this.payouts,
  });

  factory Earnings.fromJson(Object? body) {
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final totals = json.obj(['totals', 'summary']) ?? json;
    final paid = totals.whole(['paidPaise', 'paidOutPaise', 'totalPaidPaise']);
    final owed = totals.whole(['owedPaise', 'pendingPaise', 'balancePaise', 'unpaidPaise']);
    return Earnings(
      totalPaise: totals.integer(['earnedPaise', 'totalEarnedPaise', 'totalPaise']) ??
          paid + owed,
      paidPaise: paid,
      owedPaise: owed,
      entries: json
          .objects(['orders', 'earnings', 'items', 'data'])
          .map(EarningEntry.fromJson)
          .toList(),
      payouts: json.objects(['payouts']).map(EarningEntry.fromJson).toList(),
    );
  }

  final int totalPaise;
  final int paidPaise;
  final int owedPaise;
  final List<EarningEntry> entries;
  final List<EarningEntry> payouts;
}
