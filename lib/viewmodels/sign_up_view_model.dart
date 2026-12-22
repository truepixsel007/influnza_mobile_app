import '../core/utils/validators.dart';
import '../models/app_user.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';
import 'base_view_model.dart';

/// Finishes sign-up for a number whose code was accepted: a role and a name.
class SignUpViewModel extends BaseViewModel {
  SignUpViewModel(this._auth, this._signupToken, {required UserRole role})
    : _role = role;

  final AuthService _auth;
  final String _signupToken;
  UserRole _role;
  bool _isSubmitting = false;
  bool _hasExpired = false;
  String? _nameError;
  String? _error;

  UserRole get role => _role;
  bool get isSubmitting => _isSubmitting;
  String? get nameError => _nameError;
  String? get error => _error;

  /// True when the number must be verified again before signing up.
  bool get hasExpired => _hasExpired;

  void selectRole(UserRole role) {
    if (_role == role || _isSubmitting) return;
    _role = role;
    notifyListeners();
  }

  void clearError() {
    if (_hasExpired || (_error == null && _nameError == null)) return;
    _error = null;
    _nameError = null;
    notifyListeners();
  }

  /// Returns the new, signed-in user, or null on failure.
  Future<AppUser?> submit(String name) async {
    if (_isSubmitting || _hasExpired) return null;
    _error = null;
    _nameError = Validators.name(name);
    if (_nameError != null) {
      notifyListeners();
      return null;
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      return await _auth.completeSignup(
        signupToken: _signupToken,
        role: _role,
        name: name.trim(),
      );
    } on SignUpExpiredException catch (e) {
      _hasExpired = true;
      _error = e.message;
      return null;
    } on ServiceException catch (e) {
      _error = e.message;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
