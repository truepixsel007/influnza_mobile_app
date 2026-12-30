import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../models/instagram_link.dart';
import '../../viewmodels/base_view_model.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/status_widgets.dart';

/// Instagram's own sign-in page. Closes with an [InstagramConnectResult] once
/// Instagram and the API are done, or with null when the creator closes it.
class InstagramConnectScreen extends StatefulWidget {
  const InstagramConnectScreen({super.key, required this.link});

  final InstagramLink link;

  @override
  State<InstagramConnectScreen> createState() => _InstagramConnectScreenState();
}

class _InstagramConnectScreenState extends State<InstagramConnectScreen> {
  late final WebViewController _controller = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setNavigationDelegate(
      NavigationDelegate(
        onProgress: (progress) => _update(() => _progress = progress),
        onNavigationRequest: _onNavigation,
        onPageStarted: (url) {
          // Android does not ask about every redirect.
          _finishFrom(url);
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame ?? false) _update(() => _failed = true);
        },
      ),
    );

  int _progress = 0;
  bool _failed = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _update(VoidCallback change) {
    if (mounted && !_done) setState(change);
  }

  Future<void> _start() async {
    final link = widget.link;
    final cookies = WebViewCookieManager();
    // Starts signed out of Instagram, so another account can be chosen.
    await cookies.clearCookies();
    if (link.nonce case final nonce? when nonce.isNotEmpty) {
      final callback = link.callbackUrl;
      await cookies.setCookie(
        WebViewCookie(
          name: InstagramLink.nonceCookie,
          // Android's web view encodes the value itself; iOS sends it as is.
          value: defaultTargetPlatform == TargetPlatform.android
              ? nonce
              : Uri.encodeComponent(nonce),
          // Android wants an address here, iOS a host name.
          domain: defaultTargetPlatform == TargetPlatform.android
              ? callback.origin
              : callback.host,
          path: callback.path,
        ),
      );
    }
    if (mounted) await _controller.loadRequest(link.authorizeUrl);
  }

  NavigationDecision _onNavigation(NavigationRequest request) {
    if (_finishFrom(request.url)) return NavigationDecision.prevent;
    // Instagram offers to open its app, which would lose the sign-in.
    final scheme = Uri.tryParse(request.url)?.scheme;
    return const {'https', 'http', 'about'}.contains(scheme)
        ? NavigationDecision.navigate
        : NavigationDecision.prevent;
  }

  /// Closes the screen when [address] is the page the API ends on.
  bool _finishFrom(String address) {
    final url = Uri.tryParse(address);
    final result = url == null ? null : InstagramConnectResult.fromUrl(url);
    if (result == null) return false;
    if (!_done && mounted) {
      _done = true;
      Navigator.pop(context, result);
    }
    return true;
  }

  void _retry() {
    setState(() => _failed = false);
    _start();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.surface,
    appBar: AppBar(
      title: const Text('Connect Instagram'),
      leading: IconButton(
        tooltip: 'Close',
        icon: const Icon(Icons.close_rounded),
        onPressed: () => Navigator.pop(context),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(3),
        child: _progress < 100 && !_failed
            ? LinearProgressIndicator(
                value: _progress == 0 ? null : _progress / 100,
                minHeight: 3,
              )
            : const SizedBox(height: 3),
      ),
    ),
    body: SafeArea(
      top: false,
      child: _failed
          ? LoadFailedView(
              message: 'Instagram didn’t load. Check your connection.',
              onRetry: _retry,
            )
          : WebViewWidget(controller: _controller),
    ),
  );
}

/// Takes the creator through Instagram's sign-in, then says how it went.
///
/// [link] asks the API for the sign-in page and returns null when it failed,
/// having shown why. [connectDemo] connects the demo account of a development
/// server, which has no page to show. [refresh] loads the connection again.
Future<void> connectInstagram(
  BuildContext context, {
  required Future<InstagramLink?> Function() link,
  required Future<InstagramConnectResult> Function(InstagramLink) connectDemo,
  required Future<void> Function() refresh,
}) async {
  final start = await link();
  if (start == null || !context.mounted) return;
  final InstagramConnectResult? result;
  if (start.isDemo) {
    try {
      result = await connectDemo(start);
    } on Object catch (e) {
      if (context.mounted) context.showMessage(messageOf(e));
      return;
    }
  } else {
    result = await context.pushModal<InstagramConnectResult>(
      InstagramConnectScreen(link: start),
    );
  }
  // Closed by hand, it may still have connected, so look either way.
  await refresh();
  if (result != null && context.mounted) context.showMessage(result.message);
}

/// Asks first, then disconnects and says how it went.
Future<void> disconnectInstagram(
  BuildContext context,
  Future<String?> Function() disconnect,
) async {
  final confirmed = await showConfirmDialog(
    context,
    icon: Icons.link_off_rounded,
    title: 'Disconnect Instagram?',
    message:
        'Your posts and numbers are removed, and brands can’t find you '
        'until you connect again.',
    cancelLabel: 'Keep it',
    confirmLabel: 'Disconnect',
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final error = await disconnect();
  if (context.mounted) {
    context.showMessage(error ?? 'Instagram disconnected.');
  }
}
