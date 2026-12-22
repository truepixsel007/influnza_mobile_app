import '../models/creator_details.dart';
import '../services/buyer_service.dart';
import 'base_view_model.dart';

enum ProfileTab {
  services('Services'),
  portfolio('Posts'),
  reviews('Reviews'),
  about('About');

  const ProfileTab(this.label);

  final String label;
}

/// One creator's public profile, as a brand sees it.
class CreatorDetailsViewModel extends BaseViewModel {
  CreatorDetailsViewModel(this._service, this.creatorId);

  final BuyerService _service;
  final String creatorId;

  LoadStatus _status = LoadStatus.loading;
  String? _error;
  CreatorDetails? _details;
  ProfileTab _tab = ProfileTab.services;

  LoadStatus get status => _status;
  String? get error => _error;
  CreatorDetails get details => _details!;
  CreatorDetails? get detailsOrNull => _details;
  ProfileTab get tab => _tab;

  void showTab(ProfileTab tab) {
    _tab = tab;
    notifyListeners();
  }

  Future<void> load() async {
    // A refresh keeps what is on screen until the new data is here.
    if (_status != LoadStatus.ready) _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      _details = await _service.creatorDetails(creatorId);
      _status = LoadStatus.ready;
    } on Object catch (e) {
      _status = LoadStatus.failed;
      _error = messageOf(e);
    }
    notifyListeners();
  }
}
