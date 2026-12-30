import '../models/catalog.dart';
import '../models/creator_profile.dart';
import '../models/instagram_link.dart';
import '../models/service_offering.dart';
import '../models/verification_step.dart';
import '../services/catalog_service.dart';
import '../services/creator_service.dart';
import 'base_view_model.dart';

/// The steps a creator finishes before submitting their profile for review:
/// Instagram, profile details, a service and a bank account.
class CreatorSetupViewModel extends BaseViewModel {
  CreatorSetupViewModel(this._creator, this._catalog);

  final CreatorService _creator;
  final CatalogService _catalog;

  LoadStatus _status = LoadStatus.loading;
  String? _error;
  CreatorProfile? _profile;
  InstagramStatus _instagram = InstagramStatus.unknown;
  List<ServiceOffering> _services = const [];
  PayoutAccount? _payout;
  Catalog _catalogData = Catalog.empty;
  final Set<VerificationStep> _working = {};
  final Map<VerificationStep, String> _errors = {};
  bool _submitting = false;

  LoadStatus get status => _status;
  String? get error => _error;
  CreatorProfile? get profile => _profile;
  InstagramStatus get instagram => _instagram;
  List<ServiceOffering> get services => _services;
  PayoutAccount? get payout => _payout;
  Catalog get catalog => _catalogData;
  bool get isSubmitting => _submitting;

  List<VerificationStep> get steps => VerificationStep.values;

  bool isDone(VerificationStep step) => switch (step) {
    VerificationStep.instagram =>
      _instagram.connected ||
          _instagram.verification.isUnderwayOrDone ||
          _checklistDone(const ['instagram', 'verification']),
    VerificationStep.profile => _profile?.hasDetails ?? false,
    VerificationStep.service => _services.any((s) => s.isActive),
    VerificationStep.bank => _payout != null,
  };

  bool _checklistDone(List<String> keys) =>
      _profile?.checklist.any((i) => keys.contains(i.key) && i.done) ?? false;

  VerificationStepState stateOf(VerificationStep step) {
    if (_working.contains(step)) {
      return const VerificationStepState(StepStatus.submitting);
    }
    if (_errors[step] case final error?) {
      return VerificationStepState(StepStatus.failed, error: error);
    }
    if (!isDone(step)) return const VerificationStepState.todo();
    return VerificationStepState(StepStatus.done, detail: _detailOf(step));
  }

  String? _detailOf(VerificationStep step) => switch (step) {
    VerificationStep.instagram => _instagram.summary,
    VerificationStep.profile => [
      ...?_profile?.niches.map((n) => n.name),
      ?_profile?.city,
    ].where((p) => p.isNotEmpty).join(' · '),
    VerificationStep.service =>
      '${_services.length} service${_services.length == 1 ? '' : 's'}',
    VerificationStep.bank => _payout?.summary,
  };

  int get completed => steps.where(isDone).length;
  double get progress => completed / steps.length;
  bool get isComplete => completed == steps.length;

  /// The profile is already submitted or approved.
  bool get isSubmitted {
    final status = _profile?.status;
    return status != null && !status.canSubmit;
  }

  Future<void> load() async {
    _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait<Object?>([
        _creator.profile(),
        _creator.services(),
        _catalog.catalog(),
        _creator.instagramStatus().catchError((_) => InstagramStatus.unknown),
        _creator.payoutAccount().catchError((_) => null),
      ]);
      _profile = results[0] as CreatorProfile;
      _services = results[1] as List<ServiceOffering>;
      _catalogData = results[2] as Catalog;
      _instagram = results[3] as InstagramStatus;
      _payout = results[4] as PayoutAccount?;
      _status = LoadStatus.ready;
    } on Object catch (e) {
      _status = LoadStatus.failed;
      _error = messageOf(e);
    }
    notifyListeners();
  }

  Future<String?> _step(VerificationStep step, Future<void> Function() action) async {
    _working.add(step);
    _errors.remove(step);
    notifyListeners();
    final error = await attempt(action);
    _working.remove(step);
    if (error != null) _errors[step] = error;
    notifyListeners();
    return error;
  }

  /// Instagram's sign-in page. Null on failure, which the step then shows.
  Future<InstagramLink?> instagramLink() async {
    InstagramLink? link;
    await _step(VerificationStep.instagram, () async {
      link = await _creator.instagramConnect();
    });
    return link;
  }

  Future<InstagramConnectResult> connectDemoInstagram(InstagramLink link) =>
      _creator.connectDemoInstagram(link);

  Future<String?> disconnectInstagram() async {
    final error = await attempt(_creator.disconnectInstagram);
    if (error == null) await refreshInstagram();
    return error;
  }

  /// Checks the connection again, as after signing in to Instagram.
  Future<void> refreshInstagram() async {
    final error = await attempt(() async {
      _instagram = await _creator.instagramStatus();
      _profile = await _creator.profile();
    });
    if (error == null) _errors.remove(VerificationStep.instagram);
    notifyListeners();
  }

  Future<String?> requestManualVerification({
    required String handle,
    required int followers,
    String? note,
  }) => _step(VerificationStep.instagram, () async {
    await _creator.requestManualVerification(
      instagramHandle: handle,
      followersClaimed: followers,
      note: note,
    );
    _instagram = await _creator.instagramStatus().catchError((_) => _instagram);
    _profile = await _creator.profile();
  });

  Future<String?> saveProfile(ProfileUpdate update) =>
      _step(VerificationStep.profile, () async {
        _profile = await _creator.updateProfile(update);
      });

  Future<String?> addService(ServiceDraft draft) =>
      _step(VerificationStep.service, () async {
        await _creator.addService(draft);
        _services = await _creator.services();
        _profile = await _creator.profile();
      });

  Future<String?> savePayout({
    required String holderName,
    required String accountNumber,
    required String ifsc,
  }) => _step(VerificationStep.bank, () async {
    _payout = await _creator.savePayoutAccount(
      holderName: holderName,
      accountNumber: accountNumber,
      ifsc: ifsc,
    );
  });

  /// Sends the profile for admin review.
  Future<String?> submit() async {
    _submitting = true;
    notifyListeners();
    final error = await attempt(() async => _profile = await _creator.submitProfile());
    _submitting = false;
    notifyListeners();
    return error;
  }
}
