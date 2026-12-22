import '../core/network/api_client.dart';
import '../core/network/json.dart';
import '../models/checkout.dart';
import '../models/order.dart';
import '../models/support.dart';

/// Order groups `GET /orders` accepts as `status`.
enum OrderGroup {
  active('active'),
  completed('completed'),
  cancelled('cancelled');

  const OrderGroup(this.apiValue);

  final String apiValue;
}

/// The order flow for brands and creators (`/orders/*`), with draft files,
/// disputes, reviews and receipts.
class OrderService {
  OrderService(this._api);

  final ApiClient _api;

  /// Brands get the orders they placed; creators the ones they received.
  Future<OrderPage> orders({OrderGroup? group, int page = 1, int limit = 50}) async =>
      OrderPage.fromJson(
        await _api.get('/orders', query: {
          'status': group?.apiValue,
          'page': page,
          'limit': limit,
        }),
      );

  /// One order with its brief, drafts, timeline and available actions.
  Future<Order> order(String id) async =>
      Order.fromJson(objectOf(await _api.get('/orders/$id'), ['order']));

  /// Runs an action. Uses the order in the reply when it is complete with
  /// its actions; otherwise loads it again, so the screen never shows stale
  /// buttons.
  Future<Order> _act(String id, String action, [Object? body]) async {
    final reply = await _api.post('/orders/$id/$action', body: body);
    if (reply is Map) {
      final json = objectOf(reply, ['order']);
      if (json.pick(['actions', 'availableActions']) is List &&
          json.text(['id', '_id']) == id) {
        return Order.fromJson(json);
      }
    }
    return order(id);
  }

  // ------------------------------------------------------------ creator

  /// Within 48 hours of booking.
  Future<Order> accept(String id) => _act(id, 'accept');

  /// Allowed until the first draft.
  Future<Order> decline(String id, {String? note}) => _act(id, 'decline', {
    if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
  });

  /// Sends a draft: a link, uploaded files, or both.
  Future<Order> submitDraft(
    String id, {
    String? url,
    String? note,
    List<DraftUpload> files = const [],
  }) async {
    final uploadIds = [for (final file in files) await _uploadDraftFile(id, file)];
    return _act(id, 'drafts', {
      if (uploadIds.isNotEmpty) 'uploadIds': uploadIds,
      if (url != null && url.trim().isNotEmpty) 'url': url.trim(),
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    });
  }

  /// Gets a signed URL, sends the bytes there, and returns the upload id.
  Future<String> _uploadDraftFile(String orderId, DraftUpload file) async {
    final json = objectOf(await _api.post('/orders/$orderId/uploads', body: {
      'fileName': file.fileName,
      'contentType': file.contentType,
      'sizeBytes': file.bytes.length,
    }));
    final upload = json.obj(['upload']) ?? json;
    final target = json.obj(['target']) ?? const <String, dynamic>{};
    final url = target.str(['url']);
    if (url == null) throw const ApiException('The upload couldn’t start. Try again.');
    await _api.upload(url, file.bytes, fileName: file.fileName, headers: {
      'Content-Type': file.contentType,
      for (final MapEntry(:key, :value)
          in (target.obj(['headers']) ?? const <String, dynamic>{}).entries)
        key: '$value',
    });
    return upload.text(['id', '_id', 'uploadId']);
  }

  /// After the brand approves the draft, for services posted on Instagram.
  Future<Order> submitLiveLink(String id, String url) =>
      _act(id, 'live', {'url': url.trim()});

  // -------------------------------------------------------------- brand

  /// Starts paying the balance of an accepted order.
  Future<CheckoutSession> payBalance(String id) async =>
      CheckoutSession.fromJson(await _api.post('/orders/$id/pay'));

  Future<Order> approve(String id) => _act(id, 'approve');

  Future<Order> requestRevision(String id, String feedback) =>
      _act(id, 'request-revision', {'feedback': feedback.trim()});

  Future<Order> cancel(String id, {String? note}) => _act(id, 'cancel', {
    if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
  });

  /// Rates the creator, once per completed order.
  Future<Order> review(String id, {required int rating, String? comment}) =>
      _act(id, 'review', {
        'rating': rating,
        if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
      });

  Future<Receipt> receipt(String paymentId) async =>
      Receipt.fromJson(await _api.get('/receipts/$paymentId'));

  // -------------------------------------------------------------- both

  /// A link to a draft file, valid for 15 minutes.
  Future<Uri> draftFileUrl(
    String orderId,
    String draftId,
    int index, {
    bool download = false,
  }) async {
    final body = await _api.get(
      '/orders/$orderId/drafts/$draftId/files/$index',
      query: {if (download) 'download': 'true'},
    );
    final url = body is String ? body : objectOf(body).str(['url', 'link', 'signedUrl']);
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null) throw const ApiException('That file isn’t available.');
    return uri;
  }

  /// The order's latest dispute, or null when there is none.
  Future<Dispute?> dispute(String orderId) async {
    try {
      return Dispute.fromJson(await _api.get('/orders/$orderId/dispute'));
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }

  Future<Dispute?> openDispute(
    String orderId, {
    required DisputeReason reason,
    required String description,
    List<String> links = const [],
  }) async {
    final body = await _api.post('/orders/$orderId/dispute', body: {
      'reason': reason.apiValue,
      'description': description.trim(),
      'links': links,
    });
    return Dispute.fromJson(body) ?? await dispute(orderId);
  }

  Future<Dispute?> addDisputeMessage(
    String orderId, {
    required String text,
    List<String> links = const [],
  }) async {
    await _api.post('/orders/$orderId/dispute/messages', body: {
      'text': text.trim(),
      'links': links,
    });
    return dispute(orderId);
  }
}
