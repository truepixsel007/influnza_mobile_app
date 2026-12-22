import '../core/network/json.dart';
import 'catalog.dart';
import 'service_offering.dart';

enum CampaignStatus {
  pendingReview('In review'),
  open('Open'),
  rejected('Not approved'),
  closed('Closed');

  const CampaignStatus(this.label);

  final String label;

  static CampaignStatus fromApi(String? value) => switch (value) {
    'pending_review' || 'pending' => pendingReview,
    'rejected' => rejected,
    'closed' || 'filled' || 'expired' || 'removed' => closed,
    _ => open,
  };

  String get apiValue => switch (this) {
    pendingReview => 'pending_review',
    open => 'open',
    rejected => 'rejected',
    closed => 'closed',
  };

  /// Brands may edit a post in these states.
  bool get isEditable => this == pendingReview || this == rejected;
}

/// What a brand fills in to post a requirement. Amounts are in paise.
class CampaignBrief {
  const CampaignBrief({
    required this.title,
    required this.description,
    required this.categoryId,
    required this.budgetMinPaise,
    required this.budgetMaxPaise,
    required this.applyBy,
    required this.creatorsNeeded,
    this.nicheIds = const [],
    this.city,
    this.languages = const [],
    this.links = const [],
  });

  final String title;
  final String description;
  final String categoryId;
  final List<String> nicheIds;
  final String? city;
  final List<String> languages;
  final List<String> links;
  final int budgetMinPaise;
  final int budgetMaxPaise;

  /// Last day creators can apply.
  final DateTime applyBy;
  final int creatorsNeeded;

  Json toJson() => {
    'title': title,
    'categoryId': categoryId,
    'description': description,
    'links': links,
    'nicheIds': nicheIds,
    if (city != null && city!.isNotEmpty) 'city': city,
    'languages': languages,
    'budgetMinPaise': budgetMinPaise,
    'budgetMaxPaise': budgetMaxPaise,
    // The end of the chosen day, as the collection's example does.
    'applyBy': DateTime(applyBy.year, applyBy.month, applyBy.day, 23, 59, 59)
        .toUtc()
        .toIso8601String(),
    'creatorsNeeded': creatorsNeeded,
  };
}

/// A brand's post. Brands see budgets as listed prices; creators see them in
/// creator prices, what they would earn.
class Campaign {
  const Campaign({
    required this.id,
    required this.brand,
    required this.title,
    required this.description,
    required this.category,
    required this.postedAt,
    required this.status,
    this.niches = const [],
    this.city,
    this.languages = const [],
    this.links = const [],
    this.budgetMinPaise,
    this.budgetMaxPaise,
    this.applyBy,
    this.creatorsNeeded = 1,
    this.hired = 0,
    this.applicants,
    this.awaitingDecision,
    this.acceptingApplications,
    this.rejectionReason,
  });

  factory Campaign.fromJson(Json json) {
    final budget = json.obj(['budget']) ?? const <String, dynamic>{};
    return Campaign(
      id: json.text(['id', '_id']),
      brand: json.text([
        'brand.name',
        'brand.businessName',
        'brandName',
        'buyer.name',
      ], 'A brand'),
      title: json.text(['title']),
      description: json.text(['description']),
      category:
          categoryFrom(json.pick(['category', 'serviceCategory'])) ??
          categoryFrom(json.pick(['categoryId'])) ??
          const ServiceCategory(id: '', slug: 'service', name: 'Service'),
      niches: [
        for (final item in (json.pick(['niches', 'nicheIds']) as List?) ?? const [])
          ?nicheFrom(item),
      ],
      city: json.str(['city']),
      languages: json.strings(['languages']),
      links: json.strings(['links']),
      budgetMinPaise: json.integer(['budgetMinPaise']) ??
          budget.integer(['minPaise', 'min', 'minPricePaise']),
      budgetMaxPaise: json.integer(['budgetMaxPaise']) ??
          budget.integer(['maxPaise', 'max', 'maxPricePaise']),
      applyBy: json.date(['applyBy', 'deadline']),
      creatorsNeeded: json.whole(['creatorsNeeded'], 1),
      hired: json.whole(['hiredCount', 'hired', 'creatorsHired']),
      applicants: json.integer([
        'applicationsCount',
        'applicationCount',
        'applicants',
        'counts.applications',
        '_count.applications',
      ]),
      awaitingDecision: json.integer(['awaitingDecision']),
      acceptingApplications: switch (json['acceptingApplications']) {
        final bool accepting => accepting,
        _ => null,
      },
      postedAt: json.date(['createdAt', 'postedAt', 'approvedAt']) ?? DateTime.now(),
      status: CampaignStatus.fromApi(json.str(['status'])),
      rejectionReason: json.str(['rejectionReason', 'reviewNote', 'review.note']),
    );
  }

  final String id;
  final String brand;
  final String title;
  final String description;
  final ServiceCategory category;
  final List<Niche> niches;
  final String? city;
  final List<String> languages;
  final List<String> links;
  final int? budgetMinPaise;
  final int? budgetMaxPaise;
  final DateTime? applyBy;
  final int creatorsNeeded;
  final int hired;

  /// Everyone who applied. Null when the API does not say, as in the brand's
  /// own list, which has [awaitingDecision] instead.
  final int? applicants;

  /// Applications the brand has not answered yet.
  final int? awaitingDecision;

  /// Whether the API still takes applications, when it says.
  final bool? acceptingApplications;
  final DateTime postedAt;
  final CampaignStatus status;
  final String? rejectionReason;

  ServiceType get type => ServiceType.fromSlug(category.slug);

  /// Whole days until applications close: 0 on the day itself, negative
  /// after it, null without a date.
  int? daysLeft([DateTime? now]) {
    final deadline = applyBy;
    if (deadline == null) return null;
    final today = now ?? DateTime.now();
    // UTC dates, so a daylight-saving change cannot drop a day.
    return DateTime.utc(
      deadline.year,
      deadline.month,
      deadline.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  }

  /// Still taking applications.
  bool get isOpen =>
      status == CampaignStatus.open &&
      (acceptingApplications ?? true) &&
      (daysLeft() ?? 0) >= 0;

  int get placesLeft => (creatorsNeeded - hired).clamp(0, creatorsNeeded);

  Campaign withApplicants(int applicants) => Campaign(
    id: id,
    brand: brand,
    title: title,
    description: description,
    category: category,
    niches: niches,
    city: city,
    languages: languages,
    links: links,
    budgetMinPaise: budgetMinPaise,
    budgetMaxPaise: budgetMaxPaise,
    applyBy: applyBy,
    creatorsNeeded: creatorsNeeded,
    hired: hired,
    applicants: applicants,
    awaitingDecision: awaitingDecision,
    acceptingApplications: acceptingApplications,
    postedAt: postedAt,
    status: status,
    rejectionReason: rejectionReason,
  );

  Campaign withStatus(CampaignStatus status) => Campaign(
    id: id,
    brand: brand,
    title: title,
    description: description,
    category: category,
    niches: niches,
    city: city,
    languages: languages,
    links: links,
    budgetMinPaise: budgetMinPaise,
    budgetMaxPaise: budgetMaxPaise,
    applyBy: applyBy,
    creatorsNeeded: creatorsNeeded,
    hired: hired,
    applicants: applicants,
    awaitingDecision: awaitingDecision,
    acceptingApplications: acceptingApplications,
    postedAt: postedAt,
    status: status,
    rejectionReason: rejectionReason,
  );
}
