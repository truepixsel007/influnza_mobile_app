import '../core/utils/validators.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';
import 'base_view_model.dart';

/// A sent code, and what the OTP screen needs to check it.
class SentCode {
  const SentCode({required this.phone, required this.role, required this.challenge, this.name});

  final String phone;
  final UserRole role;
  final OtpChallenge challenge;
  final String? name;
}

class LoginViewModel extends BaseViewModel {
  LoginViewModel(this._auth, {UserRole initialRole = UserRole.creator})
    : _role = initialRole;

  final AuthService _auth;
  UserRole _role;
  bool _creatingAccount = false;
  bool _isSending = false;
  String? _error;
  String? _nameError;

  UserRole get role => _role;

  /// True for a new account, which needs a name and a role.
  bool get isCreatingAccount => _creatingAccount;
  bool get isSending => _isSending;
  String? get error => _error;
  String? get nameError => _nameError;

  void selectRole(UserRole role) {
    if (_role == role) return;
    _role = role;
    notifyListeners();
  }

  void setCreatingAccount(bool value) {
    if (_creatingAccount == value) return;
    _creatingAccount = value;
    _error = null;
    _nameError = null;
    notifyListeners();
  }

  void clearError() {
    if (_error == null && _nameError == null) return;
    _error = null;
    _nameError = null;
    notifyListeners();
  }

  /// Returns the sent code once the API has sent it, or null on failure.
  Future<SentCode?> sendOtp(String input, {String name = ''}) async {
    if (_isSending) return null;
    _error = Validators.mobile(input);
    _nameError = _creatingAccount ? Validators.name(name) : null;
    if (_error != null || _nameError != null) {
      notifyListeners();
      return null;
    }
    final phone = Validators.normalizeMobile(input);
    _isSending = true;
    notifyListeners();
    try {
      final challenge = _creatingAccount
          ? await _auth.register(phone: phone, name: name.trim(), role: _role)
          : await _auth.login(phone: phone);
      return SentCode(
        phone: phone,
        role: _role,
        challenge: challenge,
        name: _creatingAccount ? name.trim() : null,
      );
    } on ServiceException catch (e) {
      _error = e.message;
      return null;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }
}
