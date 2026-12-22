import '../models/creator_profile.dart';
import '../services/creator_service.dart';
import 'base_view_model.dart';

/// The creator's earnings and where they are paid.
class EarningsViewModel extends BaseViewModel {
  EarningsViewModel(this._creator);

  final CreatorService _creator;

  LoadStatus _status = LoadStatus.loading;
  String? _error;
  Earnings? _earnings;
  PayoutAccount? _account;

  LoadStatus get status => _status;
  String? get error => _error;
  Earnings get earnings => _earnings!;
  PayoutAccount? get account => _account;

  Future<void> load() async {
    // A refresh keeps what is on screen until the new data is here.
    if (_status != LoadStatus.ready) _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait<Object?>([
        _creator.earnings(),
        _creator.payoutAccount(),
      ]);
      _earnings = results[0] as Earnings;
      _account = results[1] as PayoutAccount?;
      _status = LoadStatus.ready;
    } on Object catch (e) {
      _status = LoadStatus.failed;
      _error = messageOf(e);
    }
    notifyListeners();
  }

  Future<String?> saveAccount({
    required String holderName,
    required String accountNumber,
    required String ifsc,
  }) async {
    final error = await attempt(() async {
      _account = await _creator.savePayoutAccount(
        holderName: holderName,
        accountNumber: accountNumber,
        ifsc: ifsc,
      );
    });
    notifyListeners();
    return error;
  }
}
