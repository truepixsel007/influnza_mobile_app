import '../core/network/json.dart';
import 'campaign.dart';
import 'creator_listing.dart';

enum ApplicationStatus {
  pending('New'),
  shortlisted('Shortlisted'),
  hired('Hired'),
  passed('Passed'),
  withdrawn('Withdrawn');

  const ApplicationStatus(this.label);

  final String label;

  static ApplicationStatus fromApi(String? value) => switch (value) {
    'shortlisted' => shortlisted,
    'hired' => hired,
    'passed' || 'rejected' || 'declined' => passed,
    'withdrawn' => withdrawn,
    _ => pending,
  };

  /// The brand has not decided yet, so the creator may still edit it.
  bool get isEditable => this == pending;

  /// The creator may withdraw until hired.
  bool get canWithdraw => this == pending || this == shortlisted;
}

/// What a creator sends to apply. Amounts are in paise.
class ApplicationOffer {
  const ApplicationOffer({
    required this.pitch,
    required this.pricePaise,
    required this.deliveryDays,
    required this.revisionsIncluded,
  });

  final String pitch;

  /// To the creator, their own price. To the brand, the price they would
  /// pay, with the platform fee built in.
  final int pricePaise;
  final int deliveryDays;
  final int revisionsIncluded;

  Json toJson() => {
    'pricePaise': pricePaise,
    'deliveryDays': deliveryDays,
    'revisionsIncluded': revisionsIncluded,
    'pitch': pitch,
  };
}

class CampaignApplication {
  const CampaignApplication({
    required this.id,
    required this.campaignId,
    required this.offer,
    required this.appliedAt,
    this.status = ApplicationStatus.pending,
    this.creator,
    this.campaign,
    this.orderId,
  });

  factory CampaignApplication.fromJson(Json json, {String? campaignId}) {
    final campaignJson = json.obj(['campaign', 'post']);
    final creatorJson = json.obj(['creator', 'creatorProfile']);
    return CampaignApplication(
      id: json.text(['id', '_id']),
      campaignId: campaignId ??
          json.str(['campaignId', 'postId']) ??
          campaignJson?.text(['id', '_id']) ??
          '',
      offer: ApplicationOffer(
        pitch: json.text(['pitch', 'proposal', 'message']),
        pricePaise: json.whole(['pricePaise', 'listedPricePaise', 'quotePaise']),
        deliveryDays: json.whole(['deliveryDays'], 1),
        revisionsIncluded: json.whole(['revisionsIncluded', 'revisions']),
      ),
      appliedAt: json.date(['createdAt', 'appliedAt']) ?? DateTime.now(),
      status: ApplicationStatus.fromApi(json.str(['status'])),
      creator: creatorJson == null ? null : CreatorListing.fromJson(creatorJson),
      campaign: campaignJson == null ? null : Campaign.fromJson(campaignJson),
      orderId: json.str(['orderId', 'order.id']),
    );
  }

  final String id;
  final String campaignId;
  final ApplicationOffer offer;
  final DateTime appliedAt;
  final ApplicationStatus status;

  /// Masked, like every creator a brand sees before paying. Only in the
  /// brand's view.
  final CreatorListing? creator;

  /// Only in the creator's own list.
  final Campaign? campaign;
  final String? orderId;

  CampaignApplication copyWith({ApplicationStatus? status, ApplicationOffer? offer}) =>
      CampaignApplication(
        id: id,
        campaignId: campaignId,
        offer: offer ?? this.offer,
        appliedAt: appliedAt,
        status: status ?? this.status,
        creator: creator,
        campaign: campaign,
        orderId: orderId,
      );
}
