import 'package:flutter/foundation.dart';

import '../services/service_exception.dart';

/// A [ChangeNotifier] that ignores updates arriving after disposal, so an
/// async call that outlives its screen cannot throw.
abstract class BaseViewModel extends ChangeNotifier {
  bool _disposed = false;

  bool get isDisposed => _disposed;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

enum LoadStatus { loading, ready, failed }

/// Runs [action] and returns null when it worked, or a message to show.
Future<String?> attempt(Future<void> Function() action) async {
  try {
    await action();
    return null;
  } on ServiceException catch (e) {
    return e.message;
  } on Object catch (e) {
    debugPrint('Unexpected error: $e');
    return 'Something went wrong. Try again.';
  }
}

/// The message to show for a failed load.
String messageOf(Object error) => error is ServiceException
    ? error.message
    : 'Something went wrong. Try again.';
