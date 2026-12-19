import '../core/network/api_client.dart';
import '../core/network/json.dart';
import '../models/app_user.dart';
import '../models/user_role.dart';

export 'service_exception.dart';

enum OtpPurpose {
  register,
  login;

  String get apiValue => name;
}

/// A code the API has sent. [devCode] is only filled by a development
/// server, which returns the code instead of texting it.
class OtpChallenge {
  const OtpChallenge({required this.purpose, this.devCode});

  final OtpPurpose purpose;
  final String? devCode;
}

/// One-time-code sign-in for creators and brands (`/auth/*`).
class AuthService {
  AuthService(this._api);

  final ApiClient _api;

  /// The field the API reads the mobile number from. The API takes exactly
  /// one of a mobile number or an email.
  static const phoneField = 'phone';

  /// The number as the API expects it: +91 and ten digits.
  static String apiPhone(String tenDigits) => '+91$tenDigits';

  /// Sends a sign-up code. When the number already has an account, sends a
  /// sign-in code instead, so the one screen serves new and returning users.
  Future<OtpChallenge> register({
    required String phone,
    required String name,
    required UserRole role,
  }) async {
    try {
      final body = await _api.post('/auth/register', auth: false, body: {
        'role': role.apiValue,
        'name': name,
        phoneField: apiPhone(phone),
      });
      return OtpChallenge(purpose: OtpPurpose.register, devCode: _devCode(body));
    } on ApiException catch (e) {
      final taken = e.isConflict ||
          const {'ACCOUNT_EXISTS', 'USER_EXISTS', 'ALREADY_REGISTERED', 'PHONE_TAKEN'}
              .contains(e.code);
      if (!taken) rethrow;
      return login(phone: phone);
    }
  }

  /// Sends a sign-in code. The API answers the same way for unknown numbers,
  /// so a number without an account simply gets no code.
  Future<OtpChallenge> login({required String phone}) async {
    final body = await _api.post(
      '/auth/login',
      auth: false,
      body: {phoneField: apiPhone(phone)},
    );
    return OtpChallenge(purpose: OtpPurpose.login, devCode: _devCode(body));
  }

  /// Starts a session. Throws an [ApiException] when the code is wrong or
  /// has expired.
  Future<AppUser> verifyOtp({
    required String phone,
    required String code,
    required OtpPurpose purpose,
  }) async {
    final body = await _api.postSession('/auth/verify-otp', body: {
      phoneField: apiPhone(phone),
      'purpose': purpose.apiValue,
      'code': code,
    });
    final user = body is Map ? body.cast<String, dynamic>().obj(['user']) : null;
    return user != null ? AppUser.fromJson(user) : me();
  }

  /// The signed-in user, from `/auth/me`.
  Future<AppUser> me() async =>
      AppUser.fromJson(objectOf(await _api.get('/auth/me'), ['user']));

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
