import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/network/api_client.dart';
import 'package:influnza_app/core/network/token_storage.dart';
import 'package:influnza_app/models/checkout.dart';
import 'package:influnza_app/services/auth_service.dart';
import 'package:influnza_app/services/payment_gateway.dart';

typedef Handler = Object? Function(http.Request request);

/// A reply with a status other than 200.
class Reply {
  const Reply(this.status, [this.body, this.headers = const {}]);

  /// The API's error envelope.
  Reply.error(this.status, String code, String message)
    : body = {
        'error': {'code': code, 'message': message},
      },
      headers = const {};

  final int status;
  final Object? body;
  final Map<String, String> headers;
}

const base = 'http://test.local/api/v1';

/// An in-memory stand-in for the Influenzaa API. Routes are
/// `'METHOD /path'`; a handler returns a JSON body, or a [Reply].
class FakeBackend {
  FakeBackend({bool withDefaults = true}) {
    if (withDefaults) routes.addAll(defaultRoutes());
  }

  final Map<String, Handler> routes = {};
  final List<http.Request> requests = [];

  /// Awaited before each reply, to see a screen while it loads.
  Future<void> Function()? hold;

  void on(String route, Handler handler) => routes[route] = handler;

  /// Requests made to [route], e.g. `'POST /orders/o1/accept'`.
  List<http.Request> calls(String route) => [
    for (final r in requests)
      if ('${r.method} ${r.url.path.replaceFirst('/api/v1', '')}' == route) r,
  ];

  Json bodyOf(http.Request request) =>
      request.body.isEmpty ? {} : jsonDecode(request.body) as Json;

  late final client = MockClient((request) async {
    requests.add(request);
    await hold?.call();
    final path = request.url.path.replaceFirst('/api/v1', '');
    final handler = routes['${request.method} $path'];
    if (handler == null) {
      return http.Response(
        jsonEncode({
          'error': {'code': 'NOT_FOUND', 'message': 'No route ${request.method} $path'},
        }),
        404,
        headers: {'content-type': 'application/json'},
      );
    }
    final result = handler(request);
    final reply = result is Reply ? result : Reply(200, result);
    return http.Response(
      reply.body == null ? '' : jsonEncode(reply.body),
      reply.status,
      headers: {'content-type': 'application/json', ...reply.headers},
    );
  });

  ApiClient api({TokenStorage? storage}) => ApiClient(
    httpClient: client,
    storage: storage ?? MemoryTokenStorage(),
    baseUrl: base,
  );

  AppDependencies dependencies({TokenStorage? storage}) => AppDependencies(
    api: api(storage: storage),
    paymentGateway: FakeGateway(),
  );
}

typedef Json = Map<String, dynamic>;

/// Never opens a real payment sheet.
class FakeGateway implements PaymentGateway {
  bool cancel = false;

  @override
  Future<GatewayPayment> pay(
    PaymentGatewayOrder order, {
    String? description,
    Map<String, String> prefill = const {},
  }) async {
    if (cancel) throw const PaymentCancelled();
    return GatewayPayment(
      orderId: order.orderId,
      paymentId: 'pay_test',
      signature: 'sig_test',
    );
  }
}

// ------------------------------------------------------------ fixtures

final soon = DateTime.now().toUtc().add(const Duration(days: 5));

Json niche(String slug, String name) => {'id': 'n_$slug', 'slug': slug, 'name': name};

Json category(String slug, String name) => {
  'id': 'c_$slug',
  'slug': slug,
  'name': name,
  'minPricePaise': 10000,
  'maxPricePaise': 100000000,
  'requiresPosting': slug != 'ugc',
};

final catalogJson = {
  'niches': [niche('food', 'Food'), niche('fashion', 'Fashion'), niche('tech', 'Tech')],
  'serviceCategories': [
    category('reel', 'Instagram Reel'),
    category('story', 'Instagram Story'),
    category('post', 'Instagram Post'),
  ],
  'languages': ['Hindi', 'English'],
  'states': ['Punjab', 'Delhi'],
};

Json userJson(String role) => {
  'id': 'u_$role',
  'role': role,
  'name': role == 'creator' ? 'Asha' : 'Chai Co',
  'phone': '+919876543210',
};

Json listing(String id, {int followers = 52000, int? price = 500000}) => {
  'id': id,
  'niches': [niche('food', 'Food')],
  'city': 'Mohali',
  'state': 'Punjab',
  'languages': ['Hindi'],
  'bio': 'Food reels from Punjab.',
  'followers': followers,
  'engagementRate': 0.048,
  'rating': 4.6,
  'reviewCount': 12,
  'startingPricePaise': price,
};

Json service(String id, {String status = 'active', int price = 500000}) => {
  'id': id,
  'category': category('reel', 'Instagram Reel'),
  'title': 'Food Reel',
  'description': 'A 30-second Reel',
  'pricePaise': price,
  'deliveryDays': 5,
  'revisionsIncluded': 1,
  'status': status,
};

Json orderJson(
  String id, {
  String status = 'pending_acceptance',
  List<String> actions = const ['accept', 'decline'],
}) => {
  'id': id,
  'number': 'INF-${id.toUpperCase()}',
  'status': status,
  'service': {'id': 's1', 'title': 'Food Reel', 'category': category('reel', 'Instagram Reel')},
  'brand': {'name': 'Chai Co'},
  'creator': {'id': 'cr1', 'name': 'Creator'},
  'totalPaise': 560000,
  'bookingAmountPaise': 280000,
  'balancePaise': 280000,
  'brief': {'requirements': 'Show our new menu.', 'links': <String>[]},
  'actions': actions,
  'acceptBy': soon.toIso8601String(),
  'deliverBy': soon.toIso8601String(),
  'createdAt': DateTime.now().toUtc().toIso8601String(),
};

Json campaignJson(String id, {String status = 'open', int applicants = 1}) => {
  'id': id,
  'brand': {'name': 'Chai Co'},
  'title': 'Winter menu Reels',
  'description': 'Short Reels showing our winter menu to people in Mohali.',
  'category': category('reel', 'Instagram Reel'),
  'niches': [niche('food', 'Food')],
  'city': 'Mohali',
  'languages': ['Hindi'],
  'links': <String>[],
  'budgetMinPaise': 300000,
  'budgetMaxPaise': 800000,
  'applyBy': soon.toIso8601String(),
  'creatorsNeeded': 2,
  'hiredCount': 0,
  'applicationCount': applicants,
  'createdAt': DateTime.now().toUtc().toIso8601String(),
  'status': status,
};

Json applicationJson(String id, {String status = 'pending', String campaignId = 'cp1'}) => {
  'id': id,
  'campaignId': campaignId,
  'creator': listing('cr1'),
  'pitch': 'I make food Reels for local cafes every week.',
  'pricePaise': 450000,
  'deliveryDays': 4,
  'revisionsIncluded': 1,
  'createdAt': DateTime.now().toUtc().toIso8601String(),
  'status': status,
};

Json profileJson({String status = 'approved', bool listed = true}) => {
  'creator': {
    'id': 'cr1',
    'name': 'Asha',
    'bio': 'Food reels from Punjab, every week, for local cafes and brands.',
    'niches': [niche('food', 'Food')],
    'city': 'Mohali',
    'state': 'Punjab',
    'languages': ['Hindi'],
    'status': status,
    'followers': 52000,
    'rating': 4.6,
  },
  'visibility': {'listed': listed, 'reasons': <String>[]},
};

Json cartJson(List<Json> items) => {
  'items': items,
  'totals': {
    'totalPaise': items.fold<int>(0, (sum, i) => sum + (i['pricePaise'] as int)),
    'payNowPaise': items.fold<int>(0, (sum, i) => sum + (i['pricePaise'] as int) ~/ 2),
    'payLaterPaise': items.fold<int>(0, (sum, i) => sum + (i['pricePaise'] as int) ~/ 2),
  },
};

Json cartItem(String serviceId) => {
  'serviceId': serviceId,
  'service': {
    'id': serviceId,
    'title': 'Food Reel',
    'category': category('reel', 'Instagram Reel'),
    'creator': listing('cr1'),
  },
  'pricePaise': 560000,
  'available': true,
};

/// Enough for every screen to load, signed in or not.
Map<String, Handler> defaultRoutes() {
  var cart = <Json>[];
  return {
    'GET /catalog': (_) => catalogJson,
    'GET /discovery/filters': (_) => {
      'cities': ['Mohali', 'Delhi'],
    },
    'GET /discovery/creators': (_) => {
      'items': [listing('cr1'), listing('cr2', followers: 9000)],
      'total': 2,
      'page': 1,
      'hasMore': false,
    },
    'GET /discovery/creators/cr1': (_) => {
      'creator': listing('cr1'),
      'services': [service('s1')],
      'recentPosts': <Json>[],
    },
    'GET /discovery/creators/cr1/reviews': (_) => {'items': <Json>[]},
    'GET /cart': (_) => cartJson(cart),
    'POST /cart/items': (r) {
      final id = (jsonDecode(r.body) as Json)['serviceId'] as String;
      cart = [...cart, cartItem(id)];
      return cartJson(cart);
    },
    'GET /orders': (_) => {'items': <Json>[]},
    'GET /notifications': (_) => {'items': <Json>[]},
    'GET /notifications/unread-count': (_) => {'count': 0},
    'GET /campaigns/mine': (_) => {'items': <Json>[]},
    'GET /campaigns/open': (_) => {'items': [campaignJson('cp1')]},
    'GET /campaigns/my-applications': (_) => {'items': <Json>[]},
    'GET /creators/me': (_) => profileJson(),
    'GET /creator-services/mine': (_) => {'items': [service('s1')]},
    'GET /contact': (_) => {'business': {'email': 'support@example.com'}},
  };
}

/// Signs [deps] in as [role] without going through the OTP screens.
Future<void> signIn(FakeBackend backend, AppDependencies deps, String role) async {
  backend.on('POST /auth/verify-otp', (_) => Reply(
    200,
    {'accessToken': 'access-1', 'user': userJson(role)},
    {'set-cookie': 'inf_rt=refresh-1; Path=/api/v1/auth; HttpOnly'},
  ));
  backend.on('POST /auth/login', (_) => {'otp': {'devCode': '123456'}});
  await deps.auth.login(phone: '9876543210');
  final result = await deps.auth.verifyOtp(phone: '9876543210', code: '123456');
  final user = (result as SignedIn).user;
  deps.session.signIn(user);
}
