import '../models/app_user.dart';
import '../models/user_role.dart';
import 'base_view_model.dart';

/// Who is using the app. Signing in needs a verified phone number.
class SessionViewModel extends BaseViewModel {
  AppUser? _user;
  UserRole? _role;
  bool _expired = false;

  AppUser? get user => _user;
  UserRole? get role => _role;
  bool get isSignedIn => _user != null;

  /// True once the API ended the session, until the user signs in again.
  bool get hasExpired => _expired;

  void signIn(AppUser user) {
    _user = user;
    _role = user.role;
    _expired = false;
    notifyListeners();
  }

  /// Shows [user]'s edited details. Ignored when they have signed out, or
  /// someone else has signed in, while the edit was being saved.
  void updateUser(AppUser user) {
    if (_user?.id != user.id) return;
    _user = user;
    notifyListeners();
  }

  void signOut() {
    _user = null;
    _role = null;
    notifyListeners();
  }

  /// The refresh token stopped working, so the user must sign in again.
  /// Keeps [role], so sign-in opens on the same side.
  void expire() {
    if (_user == null) return;
    _expired = true;
    _user = null;
    notifyListeners();
  }
}
