import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:influnza_app/core/network/api_client.dart';
import 'package:influnza_app/core/network/json.dart' show JsonRead;
import 'package:influnza_app/core/network/token_storage.dart';
import 'package:influnza_app/models/checkout.dart';
import 'package:influnza_app/models/creator_listing.dart';
import 'package:influnza_app/models/service_offering.dart';
import 'package:influnza_app/services/buyer_service.dart';
import 'package:influnza_app/services/payment_gateway.dart';
import 'package:influnza_app/services/payment_service.dart';
import 'package:influnza_app/viewmodels/buyer_campaigns_view_model.dart';
import 'package:influnza_app/widgets/campaign_widgets.dart';

import 'support/fake_backend.dart';

/// Answers copied from the development server, with names changed. The shapes
/// in fake_backend.dart are the app's guesses; these are what the API sends.
final _creator = {
  'id': 'cr9',
  'name': 'Test Creator',
  'bio': 'Fashion reels.',
  'city': 'Gurugram',
  'state': 'Haryana',
  'languages': ['English', 'Hindi'],
  'niches': [
    {'slug': 'fashion', 'name': 'Fashion'},
  ],
  'instagram': {
    'source': 'instagram',
    'username': 'test.creator',
    'followersCount': 30000,
    'engagementRateBp': 228,
  },
  'rating': {'average': 4.5, 'count': 2},
};

void main() {
  test('search results keep rating, reviews, engagement and followers', () async {
    final backend = FakeBackend()
      ..on('GET /discovery/creators', (_) => {
        'data': [
          {..._creator, 'startingPricePaise': 180000, 'activeServices': 2},
          {
            ..._creator,
            'id': 'cr8',
            'instagram': {'source': 'manual', 'followersCount': 1200},
            'rating': {'count': 0},
          },
        ],
        'pagination': {'page': 1, 'limit': 24, 'total': 30, 'totalPages': 2},
      });
    final page = await BuyerService(backend.api()).searchCreators(const CreatorFilter());

    expect(page.total, 30);
    expect(page.hasMore, isTrue);
    final creator = page.creators.first;
    expect(creator.rating, 4.5);
    expect(creator.reviewCount, 2);
    expect(creator.engagementRate, 2.28);
    expect(creator.followers, 30000);
    expect(creator.startingPricePaise, 180000);
    expect(creator.dealsCompleted, isNull);

    expect(page.creators.last.rating, isNull);
    expect(page.creators.last.engagementRate, isNull);
  });

  test('a profile keeps its posts, its join date and who wrote each review', () async {
    final backend = FakeBackend()
      ..on('GET /discovery/creators/cr9', (_) => {
        'creator': {..._creator, 'joinedAt': '2026-12-16T09:22:17.090Z'},
        'services': [
          {
            'id': 's9',
            'category': {'slug': 'reel', 'name': 'Instagram Reel'},
            'title': 'instagram reel',
            'pricePaise': 240000,
            'deliveryDays': 3,
            'revisionsIncluded': 3,
          },
        ],
        'recentMedia': [
          {
            'igMediaId': 'm0',
            'commentsCount': 10,
            'likeCount': 400,
            'mediaProductType': 'REELS',
            'mediaType': 'VIDEO',
            'postedAt': '2026-12-22T04:25:42.354Z',
          },
          {
            'igMediaId': 'm1',
            'commentsCount': 41,
            'likeCount': 537,
            'mediaProductType': 'FEED',
            'mediaType': 'IMAGE',
            'postedAt': '2026-12-19T04:25:42.354Z',
          },
        ],
      })
      ..on('GET /discovery/creators/cr9/reviews', (_) => {
        'rating': {'average': 4.5, 'count': 2},
        'breakdown': {'1': 0, '2': 0, '3': 0, '4': 1, '5': 1},
        'data': [
          {
            'id': 'r1',
            'rating': 4,
            'serviceTitle': 'instagram reel',
            'brand': 'Xyz B.',
            'createdAt': '2026-12-17T10:49:01.694Z',
          },
        ],
        'pagination': {'page': 1, 'limit': 10, 'total': 2, 'totalPages': 1},
      });
    final details = await BuyerService(backend.api()).creatorDetails('cr9');

    expect(details.creator.rating, 4.5);
    expect(details.joinedAt, isNotNull);
    expect(details.portfolio.map((p) => p.type), [ServiceType.reel, ServiceType.post]);
    expect(details.portfolio.first.likes, 400);
    expect(details.reviews.average, 4.5);
    expect(details.reviews.count, 2);
    expect(details.reviews.breakdown[5], 1);
    expect(details.reviews.reviews.single.brand, 'Xyz B.');
  });

  test('a field of another type is passed over, not read as missing', () {
    final json = <String, dynamic>{'rating': {'average': 4}, 'score': 3.5, 'a': '', 'b': 'x'};
    expect(json.decimal(['rating', 'score']), 3.5);
    expect(json.decimal(['rating.average', 'rating']), 4);
    expect(json.str(['a', 'b']), 'x');
    expect(json.obj(['score', 'rating']), {'average': 4});
  });

  for (final (status, kept) in [(500, true), (429, true), (401, false)]) {
    test('a refresh answered $status ${kept ? 'keeps' : 'ends'} the session', () async {
      final storage = MemoryTokenStorage('refresh-1');
      final backend = FakeBackend()
        ..on('POST /auth/refresh', (_) => Reply.error(status, 'X', 'No'));
      final api = backend.api(storage: storage);
      var expired = 0;
      api.onSessionExpired = () => expired++;
      await api.loadSavedSession();

      await expectLater(api.get('/orders'), throwsA(isA<ApiException>()));
      expect(await storage.readRefreshToken(), kept ? 'refresh-1' : isNull);
      expect(expired, kept ? 0 : 1);
      // A refused session must not go on to ask without a token.
      expect(backend.calls('GET /orders'), isEmpty);
    });
  }

  test('the brand list shows applications waiting before a post is opened', () async {
    Map<String, Object?> post(String id, {required bool accepting}) => {
      'id': id,
      'title': 'Winter Reels',
      'category': {'slug': 'reel', 'name': 'Instagram Reel'},
      'niches': <Object>[],
      'languages': ['Hindi'],
      'applyBy': DateTime.now().toUtc().add(const Duration(days: 4)).toIso8601String(),
      'creatorsNeeded': 1,
      'status': 'open',
      'acceptingApplications': accepting,
      'budgetMinPaise': 300000,
      'budgetMaxPaise': 800000,
      'awaitingDecision': 3,
    };
    final backend = FakeBackend()
      ..on('GET /campaigns/mine', (_) => {
        'data': [post('cp7', accepting: true), post('cp8', accepting: false)],
        'pagination': {'page': 1, 'limit': 50, 'total': 2, 'totalPages': 1},
      });
    final deps = backend.dependencies();
    final viewModel = BuyerCampaignsViewModel(deps.campaigns, deps.payments);
    addTearDown(viewModel.dispose);
    await viewModel.load();
    expect(viewModel.pendingFor('cp7'), 3);
    expect(applicantsLabel(viewModel.campaign('cp7')!), '3 to review');
    expect(viewModel.campaign('cp7')!.isOpen, isTrue);
    expect(viewModel.campaign('cp8')!.isOpen, isFalse);
  });

  test('the badge counts every unread notification, not only the loaded ones', () async {
    final backend = FakeBackend()
      ..on('GET /notifications', (_) => {
        'data': [
          {'id': 'n1', 'title': 'New order', 'body': 'You have a booking.'},
        ],
        'unreadCount': 42,
        'pagination': {'page': 1, 'limit': 30, 'total': 42, 'totalPages': 2},
      });
    final viewModel = backend.dependencies().notifications;
    await viewModel.load();
    expect(viewModel.items, hasLength(1));
    expect(viewModel.unread, 42);
  });

  group('confirming a payment', () {
    CheckoutSession session() => CheckoutSession.fromJson({
      'payment': {'id': 'p1', 'amountPaise': 50000},
      'gateway': {'provider': 'razorpay', 'keyId': 'rzp_test_x', 'orderId': 'order_1'},
    });

    ApiClient failing(int times, List<String> seen) => ApiClient(
      baseUrl: base,
      storage: MemoryTokenStorage(),
      httpClient: MockClient((request) async {
        seen.add(request.url.path);
        if (seen.length <= times) throw http.ClientException('lost');
        return http.Response(
          '{"payment":{"status":"paid"},"orders":[]}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    test('is tried again after a lost connection', () async {
      final seen = <String>[];
      final payments = PaymentService(
        failing(2, seen),
        FakeGateway(),
        retryDelay: Duration.zero,
      );
      expect((await payments.complete(session())).isPaid, isTrue);
      expect(seen, hasLength(3));
    });

    test('warns against paying twice when it never gets through', () async {
      final payments = PaymentService(
        failing(9, []),
        FakeGateway(),
        retryDelay: Duration.zero,
      );
      await expectLater(
        payments.complete(session()),
        throwsA(
          isA<ApiException>().having((e) => e.message, 'message', contains('before paying again')),
        ),
      );
    });

    test('a cancelled payment is never confirmed', () async {
      for (final answer in [
        {'payment': {'status': 'created'}},
        // Without a status, nothing says that it was paid.
        {'payment': {'id': 'p1'}},
      ]) {
        final backend = FakeBackend()..on('GET /checkout/p1', (_) => answer);
        final payments = PaymentService(backend.api(), FakeGateway()..cancel = true);
        await expectLater(payments.complete(session()), throwsA(isA<PaymentCancelled>()));
        expect(backend.calls('POST /checkout/p1/verify'), isEmpty);
      }
    });

    test('closing Checkout after paying in a UPI app still counts', () async {
      final backend = FakeBackend()
        ..on('GET /checkout/p1', (_) => {
          'payment': {'status': 'paid'},
          'orders': [orderJson('o1')],
        });
      final payments = PaymentService(backend.api(), FakeGateway()..cancel = true);
      final result = await payments.complete(session());
      expect(result.isPaid, isTrue);
      expect(result.orders.single.id, 'o1');
    });
  });
}
