import 'dart:async';

import '../core/network/api_client.dart';
import '../models/campaign.dart';
import '../models/campaign_application.dart';
import '../models/catalog.dart';
import '../services/campaign_service.dart';
import 'base_view_model.dart';

enum CampaignTab {
  discover('Discover'),
  applied('Applied');

  const CampaignTab(this.label);

  final String label;
}

/// The feed of open brand posts and the creator's own applications.
class CreatorCampaignsViewModel extends BaseViewModel {
  CreatorCampaignsViewModel(this._service);

  final CampaignService _service;

  LoadStatus _status = LoadStatus.loading;
  String? _error;
  bool _notListed = false;
  CampaignTab _tab = CampaignTab.discover;
  List<Campaign> _campaigns = const [];
  List<CampaignApplication> _sent = const [];
  final Map<String, Campaign> _extra = {};
  String _query = '';
  Niche? _niche;
  final Set<String> _saved = {};
  final Set<String> _busy = {};
  Timer? _debounce;
  int _token = 0;

  LoadStatus get status => _status;
  String? get error => _error;

  /// The creator is not listed yet, so the API does not show them posts.
  bool get notListed => _notListed;
  CampaignTab get tab => _tab;
  Niche? get niche => _niche;
  String get query => _query;
  List<CampaignApplication> get sent => _sent;
  bool isSaved(String campaignId) => _saved.contains(campaignId);
  bool isBusy(String id) => _busy.contains(id);

  /// Open posts matching the search, as the API returned them.
  List<Campaign> get results => _campaigns;

  /// Open posts the creator has not applied to yet.
  List<Campaign> get suggested =>
      _campaigns.where((c) => applicationFor(c.id) == null).toList();

  CampaignApplication? applicationFor(String campaignId) => _sent
      .where((a) => a.campaignId == campaignId && a.status != ApplicationStatus.withdrawn)
      .firstOrNull;

  /// The latest copy of a post that came from this view model.
  Campaign? campaign(String id) =>
      _extra[id] ??
      _campaigns.where((c) => c.id == id).firstOrNull ??
      _sent.where((a) => a.campaignId == id).firstOrNull?.campaign;

  Future<void> load() async {
    // A refresh keeps what is on screen until the new data is here.
    if (_status != LoadStatus.ready) _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      _sent = await _service.myApplications();
      await _loadOpen();
      _status = LoadStatus.ready;
    } on Object catch (e) {
      _status = LoadStatus.failed;
      _error = messageOf(e);
    }
    notifyListeners();
  }

  Future<void> _loadOpen() async {
    final token = ++_token;
    try {
      final campaigns = await _service.open(niche: _niche?.slug, query: _query);
      if (token != _token) return;
      _campaigns = campaigns;
      _notListed = false;
    } on ApiException catch (e) {
      if (token != _token) return;
      if (e.code == 'CREATOR_NOT_LISTED' || e.isForbidden) {
        _notListed = true;
        _campaigns = const [];
      } else {
        rethrow;
      }
    }
  }

  Future<void> _reloadOpen() async {
    final error = await attempt(_loadOpen);
    if (error != null) _error = error;
    notifyListeners();
  }

  /// Loads a post that is not in the feed, as from a notification.
  Future<String?> loadCampaign(String id) async {
    final error = await attempt(() async {
      final (campaign, application) = await _service.openDetail(id);
      _extra[id] = campaign;
      if (application != null) {
        _sent = [
          application.campaign == null
              ? CampaignApplication(
                  id: application.id,
                  campaignId: id,
                  offer: application.offer,
                  appliedAt: application.appliedAt,
                  status: application.status,
                  campaign: campaign,
                  orderId: application.orderId,
                )
              : application,
          ..._sent.where((a) => a.id != application.id),
        ];
      }
    });
    notifyListeners();
    return error;
  }

  void showTab(CampaignTab tab) {
    _tab = tab;
    notifyListeners();
  }

  void search(String query) {
    _query = query;
    notifyListeners();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _reloadOpen);
  }

  void showNiche(Niche? niche) {
    _niche = niche;
    notifyListeners();
    _reloadOpen();
  }

  void clearFilters() {
    _query = '';
    _niche = null;
    notifyListeners();
    _reloadOpen();
  }

  void toggleSaved(String campaignId) {
    if (!_saved.remove(campaignId)) _saved.add(campaignId);
    notifyListeners();
  }

  /// Returns null once sent, or why it failed.
  Future<String?> apply(Campaign campaign, ApplicationOffer offer) => attempt(() async {
    final application = await _service.apply(campaign.id, offer);
    _sent = [
      CampaignApplication(
        id: application.id,
        campaignId: campaign.id,
        offer: offer,
        appliedAt: application.appliedAt,
        status: application.status,
        campaign: campaign,
      ),
      ..._sent.where((a) => a.campaignId != campaign.id),
    ];
    _campaigns = [
      for (final c in _campaigns)
        if (c.applicants case final count? when c.id == campaign.id)
          c.withApplicants(count + 1)
        else
          c,
    ];
    notifyListeners();
  });

  /// Changes the quote or pitch before the brand acts on it.
  Future<String?> updateApplication(
    CampaignApplication application,
    ApplicationOffer offer,
  ) => attempt(() async {
    await _service.updateApplication(application.id, offer);
    _sent = [
      for (final a in _sent) a.id == application.id ? a.copyWith(offer: offer) : a,
    ];
    notifyListeners();
  });

  Future<String?> withdraw(CampaignApplication application) async {
    if (!_busy.add(application.id)) return null;
    notifyListeners();
    final error = await attempt(() async {
      await _service.withdraw(application.id);
      _sent = [
        for (final a in _sent)
          a.id == application.id ? a.copyWith(status: ApplicationStatus.withdrawn) : a,
      ];
    });
    _busy.remove(application.id);
    notifyListeners();
    return error;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
