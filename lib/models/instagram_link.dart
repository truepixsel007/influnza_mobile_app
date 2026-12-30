/// Everything needed to sign in to Instagram for a creator, from
/// `/instagram/connect`.
///
/// The API ties the sign-in to the browser that asked for it with a cookie,
/// which it checks at the end. The app asks with its own client, so it must
/// open [authorizeUrl] in a web view that has been given the same cookie.
/// The phone's browser does not have it, and would always end in
/// `invalid_state`.
class InstagramLink {
  const InstagramLink({
    required this.authorizeUrl,
    required this.nonce,
    required this.apiUrl,
  });

  static const nonceCookie = 'inf_ig_nonce';

  final Uri authorizeUrl;

  /// The cookie's value, or null when the API set none.
  final String? nonce;
  final Uri apiUrl;

  /// Whether this connects a made-up account instead of a real one. A
  /// development server has no Instagram app, so its link skips Instagram and
  /// goes straight to the API's own callback.
  bool get isDemo => authorizeUrl.path.endsWith('/instagram/callback');

  /// Where Instagram sends the creator back to, and so where the cookie is
  /// needed. It goes to no other page.
  Uri get callbackUrl {
    final fallback = apiUrl.replace(
      path: '${apiUrl.path}/instagram/callback',
    );
    final redirect = Uri.tryParse(
      authorizeUrl.queryParameters['redirect_uri'] ?? '',
    );
    return redirect != null && redirect.host.isNotEmpty ? redirect : fallback;
  }
}

/// How signing in to Instagram ended.
class InstagramConnectResult {
  const InstagramConnectResult.connected() : reason = null, connected = true;
  const InstagramConnectResult.failed([this.reason]) : connected = false;

  /// Reads the website page the API ends on,
  /// `/dashboard/instagram?result=connected` or `?result=error&reason=…`.
  /// Null for any other page.
  static InstagramConnectResult? fromUrl(Uri url) {
    if (!url.path.endsWith('/dashboard/instagram')) return null;
    return switch (url.queryParameters['result']) {
      'connected' => const InstagramConnectResult.connected(),
      'error' => InstagramConnectResult.failed(url.queryParameters['reason']),
      _ => null,
    };
  }

  final bool connected;
  final String? reason;

  String get message => connected
      ? 'Instagram connected.'
      : switch (reason) {
          'access_denied' =>
            'You didn’t allow access, so Instagram isn’t connected.',
          'not_professional' =>
            'Instagram needs a professional account. Switch to one in '
                'Instagram’s settings for free, then try again.',
          'account_in_use' =>
            'That Instagram account is connected to another creator.',
          'not_creator' => 'Only creators can connect Instagram.',
          'expired_state' || 'invalid_state' =>
            'That sign-in ran out of time. Try again.',
          'instagram_unavailable' =>
            'Instagram isn’t answering right now. Try again later.',
          _ => 'Instagram couldn’t be connected. Try again.',
        };
}
