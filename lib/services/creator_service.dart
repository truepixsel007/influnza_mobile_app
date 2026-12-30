import '../core/network/api_client.dart';
import '../core/network/json.dart';
import '../models/creator_profile.dart';
import '../models/instagram_link.dart';
import '../models/service_offering.dart';

/// The signed-in creator's profile, services, Instagram connection and
/// payouts (`/creators/me`, `/creator-services`, `/instagram`, `/payouts`).
class CreatorService {
  CreatorService(this._api);

  final ApiClient _api;

  // ------------------------------------------------------------ profile

  Future<CreatorProfile> profile() async =>
      CreatorProfile.fromJson(await _api.get('/creators/me'));

  Future<CreatorProfile> updateProfile(ProfileUpdate update) async {
    await _api.put('/creators/me', body: update.toJson());
    // The update's answer may hold only the changed fields; the checklist
    // comes with the full profile.
    return profile();
  }

  /// Sends the profile for admin review. Needs every checklist item.
  Future<CreatorProfile> submitProfile() async {
    await _api.post('/creators/me/submit');
    return profile();
  }

  /// The fallback when Instagram cannot be connected.
  Future<void> requestManualVerification({
    required String instagramHandle,
    required int followersClaimed,
    String? note,
  }) => _api.post('/creators/me/manual-verification', body: {
    'instagramHandle': instagramHandle.startsWith('@')
        ? instagramHandle
        : '@$instagramHandle',
    'followersClaimed': followersClaimed,
    if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
  });

  // ----------------------------------------------------------- services

  /// Active and paused services. Archived ones are left out by the API.
  Future<List<ServiceOffering>> services() async =>
      listOf(await _api.get('/creator-services/mine'), ['services'])
          .map(ServiceOffering.fromJson)
          .toList();

  Future<ServiceOffering> addService(ServiceDraft draft) async => ServiceOffering.fromJson(
    objectOf(await _api.post('/creator-services', body: draft.toJson()), ['service']),
  );

  Future<ServiceOffering> updateService(String id, ServiceDraft draft) async =>
      ServiceOffering.fromJson(
        objectOf(await _api.put('/creator-services/$id', body: draft.toJson()), ['service']),
      );

  /// Archives a service. It stays in order history and cannot be restored.
  Future<void> archiveService(String id) => _api.delete('/creator-services/$id');

  Future<void> setServicePaused(String id, {required bool paused}) => _api.patch(
    '/creator-services/$id/status',
    body: {'status': paused ? 'paused' : 'active'},
  );

  // ---------------------------------------------------------- instagram

  Future<InstagramStatus> instagramStatus() async =>
      InstagramStatus.fromJson(await _api.get('/instagram/status'));

  /// Instagram's sign-in page, to open in the app's own web view.
  Future<InstagramLink> instagramConnect() async {
    final (body, nonce) = await _api.getWithCookie(
      '/instagram/connect',
      InstagramLink.nonceCookie,
    );
    final json = objectOf(body);
    final url = json.str(['authorizeUrl', 'url', 'authUrl']);
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null) {
      throw const ApiException('Instagram isn’t available right now. Try again later.');
    }
    return InstagramLink(
      authorizeUrl: uri,
      nonce: nonce,
      apiUrl: Uri.parse(_api.baseUrl),
    );
  }

  /// Connects the demo account of a development server ([InstagramLink.isDemo]).
  ///
  /// The link's address is the one the server knows itself by, often
  /// `localhost`, which a phone cannot open. So the app calls the callback on
  /// the server it already uses, and only reads where that would lead.
  Future<InstagramConnectResult> connectDemoInstagram(InstagramLink link) async {
    final end = await _api.redirectOf(
      '/instagram/callback',
      query: link.authorizeUrl.queryParameters,
      cookies: {InstagramLink.nonceCookie: ?link.nonce},
    );
    return (end == null ? null : InstagramConnectResult.fromUrl(end)) ??
        const InstagramConnectResult.failed();
  }

  /// Refreshes followers and posts. The API allows this once every 5 minutes.
  Future<void> syncInstagram() => _api.post('/instagram/sync');

  Future<void> disconnectInstagram() => _api.post('/instagram/disconnect');

  // ------------------------------------------------------------ payouts

  Future<PayoutAccount?> payoutAccount() async {
    try {
      return PayoutAccount.fromJson(await _api.get('/payouts/account'));
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }

  /// Saves bank details, replacing any earlier ones. Returns the masked
  /// summary to show.
  Future<PayoutAccount> savePayoutAccount({
    required String holderName,
    required String accountNumber,
    required String ifsc,
  }) async {
    final body = await _api.put('/payouts/account', body: {
      'method': 'bank',
      'accountHolderName': holderName,
      'accountNumber': accountNumber,
      'ifsc': ifsc,
    });
    final last4 = accountNumber.substring(accountNumber.length - 4);
    return PayoutAccount.fromJson(body) ??
        PayoutAccount(
          method: 'bank',
          holderName: holderName,
          maskedNumber: '••••$last4',
          ifsc: ifsc,
        );
  }

  Future<Earnings> earnings() async =>
      Earnings.fromJson(await _api.get('/payouts/earnings'));
}
