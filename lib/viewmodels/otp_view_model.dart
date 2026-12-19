import 'dart:async';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import 'base_view_model.dart';
import 'login_view_model.dart';

enum OtpStatus { idle, verifying, success, error }

class OtpViewModel extends BaseViewModel {
  OtpViewModel(this._auth, this._sent) : _challenge = _sent.challenge {
    _startCountdown();
  }

  static const codeLength = 6;

  /// The API allows one code every 60 seconds.
  static const resendDelay = 60;

  final AuthService _auth;
  final SentCode _sent;
  OtpChallenge _challenge;

  Timer? _timer;
  OtpStatus _status = OtpStatus.idle;
  String _code = '';
  String? _error;
  int _secondsLeft = resendDelay;
  int _failures = 0;
  AppUser? _user;

  String get phone => _sent.phone;
  OtpStatus get status => _status;
  String get code => _code;
  String? get error => _error;
  int get secondsLeft => _secondsLeft;

  /// The signed-in user once the code is accepted.
  AppUser? get user => _user;

  /// True when the code started a new account.
  bool get isNewAccount => _challenge.purpose == OtpPurpose.register;

  bool get canResend =>
      _secondsLeft == 0 &&
      _status != OtpStatus.verifying &&
      _status != OtpStatus.success;
  bool get canVerify =>
      _code.length == codeLength &&
      (_status == OtpStatus.idle || _status == OtpStatus.error);

  /// Only a development server returns the code; production texts it.
  String? get demoCode => _challenge.devCode;

  /// Goes up on every rejected code, so the view can replay its shake.
  int get failures => _failures;

  void updateCode(String value) {
    if (value == _code) return;
    _code = value;
    if (_status == OtpStatus.error) {
      _status = OtpStatus.idle;
      _error = null;
    }
    notifyListeners();
  }

  Future<bool> verify() async {
    if (!canVerify) return false;
    _status = OtpStatus.verifying;
    _error = null;
    notifyListeners();
    try {
      _user = await _auth.verifyOtp(
        phone: _sent.phone,
        code: _code,
        purpose: _challenge.purpose,
      );
      _status = OtpStatus.success;
      _timer?.cancel();
      return true;
    } on ServiceException catch (e) {
      _status = OtpStatus.error;
      _error = e.message;
      _failures++;
      return false;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> resend() async {
    if (!canResend) return false;
    _code = '';
    _error = null;
    _status = OtpStatus.idle;
    _startCountdown();
    notifyListeners();
    try {
      _challenge = _challenge.purpose == OtpPurpose.register
          ? await _auth.register(
              phone: _sent.phone,
              name: _sent.name ?? '',
              role: _sent.role,
            )
          : await _auth.login(phone: _sent.phone);
      notifyListeners();
      return true;
    } on ServiceException catch (e) {
      _status = OtpStatus.error;
      _error = e.message;
      _secondsLeft = 0;
      _timer?.cancel();
      notifyListeners();
      return false;
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    _secondsLeft = resendDelay;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _secondsLeft--;
      if (_secondsLeft <= 0) {
        _secondsLeft = 0;
        timer.cancel();
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
