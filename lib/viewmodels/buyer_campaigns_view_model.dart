import '../models/campaign.dart';
import '../models/campaign_application.dart';
import '../models/checkout.dart';
import '../services/campaign_service.dart';
import '../services/payment_service.dart';
import 'base_view_model.dart';

/// Requirements a brand has posted and the applications they received.
class BuyerCampaignsViewModel extends BaseViewModel {
  BuyerCampaignsViewModel(this._service, this._payments);

  final CampaignService _service;
  final PaymentService _payments;

  LoadStatus _status = LoadStatus.loading;
  String? _error;
  List<Campaign> _campaigns = const [];
  final Map<String, List<CampaignApplication>> _applications = {};
  final Map<String, LoadStatus> _detailStatus = {};
  final Map<String, String> _detailErrors = {};
  final Set<String> _busy = {};

  LoadStatus get status => _status;
  String? get error => _error;
  List<Campaign> get campaigns => _campaigns;
  bool isBusy(String id) => _busy.contains(id);

  LoadStatus detailStatus(String campaignId) =>
      _detailStatus[campaignId] ?? LoadStatus.loading;
  String? detailError(String campaignId) => _detailErrors[campaignId];

  Campaign? campaign(String id) => _campaigns.where((c) => c.id == id).firstOrNull;

  List<CampaignApplication> applicationsFor(
    String campaignId, [
    ApplicationStatus? status,
  ]) => [
    for (final a in _applications[campaignId] ?? const <CampaignApplication>[])
      if (status == null || a.status == status) a,
  ];

  /// Applications still waiting for an answer: from the list until the post
  /// is opened.
  int pendingFor(String campaignId) {
    final loaded = _applications[campaignId];
    if (loaded != null) {
      return loaded.where((a) => a.status == ApplicationStatus.pending).length;
    }
    final listed = campaign(campaignId);
    return listed?.awaitingDecision ?? listed?.applicants ?? 0;
  }

  Future<void> load() async {
    // A refresh keeps what is on screen until the new data is here.
    if (_status != LoadStatus.ready) _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      _campaigns = await _service.mine();
      _status = LoadStatus.ready;
    } on Object catch (e) {
      _status = LoadStatus.failed;
      _error = messageOf(e);
    }
    notifyListeners();
  }

  /// Loads one post with its applications.
  Future<void> loadDetail(String campaignId) async {
    _detailStatus[campaignId] = LoadStatus.loading;
    _detailErrors.remove(campaignId);
    notifyListeners();
    try {
      final (campaign, applications) = await _service.mineDetail(campaignId);
      _applications[campaignId] = applications;
      _replace(campaign);
      _detailStatus[campaignId] = LoadStatus.ready;
    } on Object catch (e) {
      _detailStatus[campaignId] = LoadStatus.failed;
      _detailErrors[campaignId] = messageOf(e);
    }
    notifyListeners();
  }

  void _replace(Campaign campaign) {
    final exists = _campaigns.any((c) => c.id == campaign.id);
    _campaigns = exists
        ? [for (final c in _campaigns) c.id == campaign.id ? campaign : c]
        : [campaign, ..._campaigns];
  }

  /// Posts a requirement. It waits for admin approval before creators see it.
  Future<Campaign> post(CampaignBrief brief) async {
    final campaign = await _service.post(brief);
    _campaigns = [campaign, ..._campaigns];
    notifyListeners();
    return campaign;
  }

  /// Edits a post waiting for review or not approved. It goes back to review.
  Future<Campaign> update(String id, CampaignBrief brief) async {
    final updated = await _service.update(id, brief);
    final campaign = updated.id.isEmpty ? (await _service.mineDetail(id)).$1 : updated;
    _replace(campaign);
    notifyListeners();
    return campaign;
  }

  /// Closes a post: no more applications or hires.
  Future<String?> close(String id) async {
    if (!_busy.add(id)) return null;
    notifyListeners();
    final error = await attempt(() => _service.close(id));
    if (error == null) {
      final current = campaign(id);
      if (current != null) _replace(current.withStatus(CampaignStatus.closed));
    }
    _busy.remove(id);
    notifyListeners();
    return error;
  }

  /// Shortlists an application, or passes on it.
  Future<String?> decide(CampaignApplication application, ApplicationStatus status) async {
    if (!_busy.add(application.id)) return null;
    notifyListeners();
    final error = await attempt(() => _service.setApplicationStatus(application.id, status));
    if (error == null) _setStatus(application, status);
    _busy.remove(application.id);
    notifyListeners();
    return error;
  }

  /// Pays the booking amount to hire a creator. The API creates the order,
  /// already accepted by the creator.
  Future<CheckoutResult> hire(CampaignApplication application) async {
    _busy.add(application.id);
    notifyListeners();
    try {
      final session = await _service.hire(application.id);
      final result = await _payments.complete(session, description: 'Hire a creator');
      if (result.isPaid) _setStatus(application, ApplicationStatus.hired);
      return result;
    } finally {
      _busy.remove(application.id);
      notifyListeners();
      await loadDetail(application.campaignId);
    }
  }

  void _setStatus(CampaignApplication application, ApplicationStatus status) {
    final list = _applications[application.campaignId];
    if (list == null) return;
    _applications[application.campaignId] = [
      for (final a in list) a.id == application.id ? a.copyWith(status: status) : a,
    ];
  }
}
