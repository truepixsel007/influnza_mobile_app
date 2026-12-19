import '../core/network/api_client.dart';
import '../core/network/json.dart';
import '../models/campaign.dart';
import '../models/campaign_application.dart';
import '../models/checkout.dart';

/// Brand posts and creator applications (`/campaigns/*`). Calls throw an
/// [ApiException] when they fail.
class CampaignService {
  CampaignService(this._api);

  final ApiClient _api;

  // -------------------------------------------------------------- brand

  /// Waits for admin approval (`pending_review`) before creators see it.
  Future<Campaign> post(CampaignBrief brief) async => Campaign.fromJson(
    objectOf(await _api.post('/campaigns', body: brief.toJson()), ['campaign']),
  );

  /// The brand's posts, newest first.
  Future<List<Campaign>> mine({CampaignStatus? status}) async => listOf(
    await _api.get('/campaigns/mine', query: {
      'status': status?.apiValue,
      'limit': 50,
    }),
    ['campaigns'],
  ).map(Campaign.fromJson).toList();

  /// One post with its applications. Withdrawn ones are left out.
  Future<(Campaign, List<CampaignApplication>)> mineDetail(String id) async {
    final body = await _api.get('/campaigns/mine/$id');
    final campaign = Campaign.fromJson(objectOf(body, ['campaign']));
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final applications = json
        .objects(['applications', 'campaign.applications'])
        .map((a) => CampaignApplication.fromJson(a, campaignId: id))
        .toList();
    return (campaign.withApplicants(applications.length), applications);
  }

  /// Only posts waiting for review or not approved can be edited; the post
  /// goes back to review.
  Future<Campaign> update(String id, CampaignBrief brief) async => Campaign.fromJson(
    objectOf(await _api.put('/campaigns/mine/$id', body: brief.toJson()), ['campaign']),
  );

  Future<void> close(String id) => _api.post('/campaigns/mine/$id/close');

  /// Shortlists an application, or passes on it.
  Future<void> setApplicationStatus(String id, ApplicationStatus status) =>
      _api.patch('/campaigns/applications/$id', body: {
        'status': status == ApplicationStatus.shortlisted ? 'shortlisted' : 'passed',
      });

  /// Starts the booking payment for a hire. Asking again resumes it.
  Future<CheckoutSession> hire(String applicationId) async => CheckoutSession.fromJson(
    await _api.post('/campaigns/applications/$applicationId/hire'),
  );

  // ------------------------------------------------------------ creator

  /// Approved posts still taking applications. Creators who are not listed
  /// get 403 `CREATOR_NOT_LISTED`.
  Future<List<Campaign>> open({String? category, String? niche, String? query}) async =>
      listOf(
        await _api.get('/campaigns/open', query: {
          'category': category,
          'niche': niche,
          'q': query?.trim(),
          'limit': 50,
        }),
        ['campaigns'],
      ).map(Campaign.fromJson).toList();

  /// One post, with the creator's application to it if they sent one.
  Future<(Campaign, CampaignApplication?)> openDetail(String id) async {
    final body = await _api.get('/campaigns/open/$id');
    final campaign = Campaign.fromJson(objectOf(body, ['campaign']));
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final mine = json.obj(['application', 'myApplication', 'campaign.myApplication']);
    return (
      campaign,
      mine == null ? null : CampaignApplication.fromJson(mine, campaignId: id),
    );
  }

  Future<CampaignApplication> apply(String campaignId, ApplicationOffer offer) async =>
      CampaignApplication.fromJson(
        objectOf(
          await _api.post('/campaigns/open/$campaignId/applications', body: offer.toJson()),
          ['application'],
        ),
        campaignId: campaignId,
      );

  /// The creator's applications, latest first, each with its post.
  Future<List<CampaignApplication>> myApplications() async => listOf(
    await _api.get('/campaigns/my-applications', query: {'limit': 50}),
    ['applications'],
  ).map(CampaignApplication.fromJson).toList();

  /// Changes a quote or pitch before the brand acts on it.
  Future<void> updateApplication(String id, ApplicationOffer offer) =>
      _api.put('/campaigns/my-applications/$id', body: offer.toJson());

  Future<void> withdraw(String id) => _api.post('/campaigns/my-applications/$id/withdraw');
}
