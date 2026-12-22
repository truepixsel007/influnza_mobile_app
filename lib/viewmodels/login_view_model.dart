import '../core/utils/validators.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';
import 'base_view_model.dart';

/// A sent code, and what the OTP screen needs to check it.
class SentCode {
  const SentCode({
    required this.phone,
    required this.role,
    required this.challenge,
  });

  final String phone;

  /// The side the user came in on. A new account starts with it selected; an
  /// existing one keeps its own role.
  final UserRole role;
  final OtpChallenge challenge;
}

/// Asks for a mobile number and sends it a code. New and returning users
/// start here alike; the code decides which they are.
class LoginViewModel extends BaseViewModel {
  LoginViewModel(this._auth, {this.role = UserRole.creator});

  final AuthService _auth;
  final UserRole role;
  bool _isSending = false;
  String? _error;

  bool get isSending => _isSending;
  String? get error => _error;

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  /// Returns the sent code once the API has sent it, or null on failure.
  Future<SentCode?> sendOtp(String input) async {
    if (_isSending) return null;
    _error = Validators.mobile(input);
    if (_error != null) {
      notifyListeners();
      return null;
    }
    final phone = Validators.normalizeMobile(input);
    _isSending = true;
    notifyListeners();
    try {
      final challenge = await _auth.login(phone: phone);
      return SentCode(phone: phone, role: role, challenge: challenge);
    } on ServiceException catch (e) {
      _error = e.message;
      return null;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }
}
