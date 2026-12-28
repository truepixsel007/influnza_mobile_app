import '../core/network/api_client.dart';
import '../core/network/json.dart';
import '../models/app_user.dart';
import '../models/user_role.dart';

import 'service_exception.dart';

export 'service_exception.dart';

/// A code the API has sent. [devCode] is only filled by a development
/// server, which returns the code instead of texting it.
class OtpChallenge {
  const OtpChallenge({this.devCode});

  final String? devCode;
}

/// What a correct code led to.
sealed class OtpResult {
  const OtpResult();
}

/// The number has an account, and its session has started.
class SignedIn extends OtpResult {
  const SignedIn(this.user);

  final AppUser user;
}

/// The number is new. [signupToken] proves it was verified, and lets
/// [AuthService.completeSignup] create the account within 30 minutes.
class SignUpNeeded extends OtpResult {
  const SignUpNeeded(this.signupToken);

  final String signupToken;
}

/// The sign-up token has expired or was already used, so the number must be
/// verified again.
class SignUpExpiredException extends ServiceException {
  const SignUpExpiredException(super.message);
}

/// Sign-in and sign-up for creators and brands (`/auth/*`).
///
/// Both start the same way: [login] texts a code to any number, and
/// [verifyOtp] says whether it has an account. A new number then gives a role
/// and a name to [completeSignup].
class AuthService {
  AuthService(this._api);

  final ApiClient _api;

  /// The field the API reads the mobile number from. The API takes exactly
  /// one of a mobile number or an email.
  static const phoneField = 'phone';

  /// The number as the API expects it: +91 and ten digits.
  static String apiPhone(String tenDigits) => '+91$tenDigits';

  /// Texts a code to [phone], whether or not it has an account. The API does
  /// not say which, so as not to reveal who is registered.
  Future<OtpChallenge> login({required String phone}) async {
    final body = await _api.post(
      '/auth/login',
      auth: false,
      body: {phoneField: apiPhone(phone)},
    );
    return OtpChallenge(devCode: _devCode(body));
  }

  /// Checks a code from [login]. Throws an [ApiException] when it is wrong or
  /// has expired.
  Future<OtpResult> verifyOtp({
    required String phone,
    required String code,
  }) async {
    final body = await _api.postSession('/auth/verify-otp', body: {
      phoneField: apiPhone(phone),
      'purpose': 'login',
      'code': code,
    });
    final signupToken = body is Map
        ? body.cast<String, dynamic>().str(['signup.signupToken'])
        : null;
    if (signupToken != null) return SignUpNeeded(signupToken);
    return SignedIn(await _userIn(body));
  }

  /// Creates the account for a verified number and starts its session. Throws
  /// a [SignUpExpiredException] when [signupToken] no longer works.
  Future<AppUser> completeSignup({
    required String signupToken,
    required UserRole role,
    required String name,
  }) async {
    try {
      final body = await _api.postSession('/auth/complete-signup', body: {
        'signupToken': signupToken,
        'role': role.apiValue,
        'name': name,
      });
      return await _userIn(body);
    } on ApiException catch (e) {
      // A conflict means the account was made meanwhile, for example by an
      // earlier try whose answer got lost. A new code signs in to it.
      if (e.code == 'SIGNUP_SESSION_INVALID' || e.isConflict) {
        throw SignUpExpiredException(e.message);
      }
      rethrow;
    }
  }

  /// The user in a new session's response, or else from `/auth/me`.
  Future<AppUser> _userIn(Object? body) async {
    final user = body is Map ? body.cast<String, dynamic>().obj(['user']) : null;
    return user != null ? AppUser.fromJson(user) : me();
  }

  /// The signed-in user, from `/auth/me`.
  Future<AppUser> me() async =>
      AppUser.fromJson(objectOf(await _api.get('/auth/me'), ['user']));

  /// Changes the signed-in user's name, and returns the user as saved.
  ///
  /// As of December 2026 the API has no such route yet: only creators have
  /// one, `PUT /creators/me`. This expects `PUT /auth/me` with `{name}`.
  Future<AppUser> updateName(String name) async {
    try {
      await _api.put('/auth/me', body: {'name': name});
    } on ApiException catch (e) {
      if (!e.isNotFound) rethrow;
      throw const ApiException(
        'Editing your profile isn’t available yet. Please try again later.',
      );
    }
    return me();
  }

  /// Signs back in with the refresh token saved by an earlier launch.
  /// Returns null when there is none or it no longer works.
  Future<AppUser?> restoreSession() async {
    await _api.loadSavedSession();
    if (!_api.hasSession) return null;
    try {
      if (!await _api.refresh()) return null;
      return await me();
    } on ApiException catch (e) {
      if (e.isUnauthorized) await _api.clearSession();
      if (e.isNetwork) rethrow;
      return null;
    }
  }

  Future<void> signOut() => _api.logout();

  static String? _devCode(Object? body) =>
      body is Map ? body.cast<String, dynamic>().str(['otp.devCode', 'devCode']) : null;
}
