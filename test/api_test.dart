import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:influnza_app/core/network/api_client.dart';
import 'package:influnza_app/core/network/token_storage.dart';
import 'package:influnza_app/models/order.dart';
import 'package:influnza_app/models/user_role.dart';
import 'package:influnza_app/services/auth_service.dart';

import 'support/fake_backend.dart';

void main() {
  group('ApiClient', () {
    test('sends the bearer token and reads the error envelope', () async {
      final backend = FakeBackend(withDefaults: false);
      final deps = backend.dependencies();
      await signIn(backend, deps, 'creator');
      backend.on('GET /orders/o9', (_) => Reply.error(404, 'ORDER_NOT_FOUND', 'Order not found'));

      await expectLater(
        deps.api.get('/orders/o9'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.status, 'status', 404)
              .having((e) => e.code, 'code', 'ORDER_NOT_FOUND')
              .having((e) => e.message, 'message', 'Order not found'),
        ),
      );
      expect(
        backend.calls('GET /orders/o9').single.headers['authorization'],
        'Bearer access-1',
      );
    });

    test('keeps the refresh cookie and refreshes once on 401', () async {
      final backend = FakeBackend(withDefaults: false);
      final storage = MemoryTokenStorage();
      final deps = backend.dependencies(storage: storage);
      await signIn(backend, deps, 'buyer');
      expect(await storage.readRefreshToken(), 'refresh-1');

      var expired = true;
      backend.on('GET /auth/me', (r) {
        if (expired && r.headers['authorization'] == 'Bearer access-1') {
          return Reply.error(401, 'TOKEN_EXPIRED', 'Expired');
        }
        return {'user': userJson('buyer')};
      });
      backend.on('POST /auth/refresh', (r) {
        expect(r.headers['cookie'], contains('inf_rt=refresh-1'));
        expired = false;
        return Reply(
          200,
          {'accessToken': 'access-2'},
          {'set-cookie': 'inf_rt=refresh-2; Path=/api/v1/auth; HttpOnly'},
        );
      });

      // Two calls at once share one refresh: the API revokes the session
      // if a rotated refresh token is used twice.
      final users = await Future.wait([deps.auth.me(), deps.auth.me()]);
      expect(users.map((u) => u.role), everyElement(UserRole.buyer));
      expect(backend.calls('POST /auth/refresh'), hasLength(1));
      expect(await storage.readRefreshToken(), 'refresh-2');
    });

    test('a rejected refresh ends the session once', () async {
      final backend = FakeBackend(withDefaults: false);
      final deps = backend.dependencies();
      await signIn(backend, deps, 'creator');
      var expiredCalls = 0;
      deps.api.onSessionExpired = () => expiredCalls++;
      backend.on('GET /orders', (_) => Reply.error(401, 'TOKEN_EXPIRED', 'Expired'));
      backend.on('POST /auth/refresh', (_) => Reply.error(401, 'INVALID_REFRESH', 'Nope'));

      await expectLater(deps.orders.orders(), throwsA(isA<ApiException>()));
      expect(expiredCalls, 1);
      expect(deps.api.hasSession, isFalse);
    });

    test('a network failure has a readable message', () async {
      final backend = FakeBackend(withDefaults: false);
      final api = ApiClient(
        httpClient: backend.client,
        storage: MemoryTokenStorage(),
        baseUrl: 'http://test.local/api/v1',
      );
      backend.on('GET /catalog', (_) => throw http.ClientException('socket closed'));
      await expectLater(
        api.get('/catalog', auth: false),
        throwsA(isA<ApiException>().having((e) => e.isNetwork, 'isNetwork', isTrue)),
      );
    });
  });

  group('AuthService', () {
    test('registering an existing number sends a login code instead', () async {
      final backend = FakeBackend(withDefaults: false)
        ..on('POST /auth/register', (_) => Reply.error(409, 'ACCOUNT_EXISTS', 'Exists'))
        ..on('POST /auth/login', (_) => {'otp': {'devCode': '424242'}});
      final auth = AuthService(backend.api());

      final challenge = await auth.register(
        phone: '9876543210',
        name: 'Asha',
        role: UserRole.creator,
      );

      expect(challenge.purpose, OtpPurpose.login);
      expect(challenge.devCode, '424242');
      final sent = backend.bodyOf(backend.calls('POST /auth/register').single);
      expect(sent, {'role': 'creator', 'name': 'Asha', 'phone': '+919876543210'});
    });

    test('brands register with the API role "buyer"', () async {
      final backend = FakeBackend(withDefaults: false)
        ..on('POST /auth/register', (_) => const Reply(201, {'ok': true}));
      await AuthService(backend.api()).register(
        phone: '9876543210',
        name: 'Chai Co',
        role: UserRole.buyer,
      );
      expect(backend.bodyOf(backend.requests.single)['role'], 'buyer');
    });
  });

  group('models', () {
    test('an order reads its status, money and actions', () {
      final order = Order.fromJson(
        jsonDecode(jsonEncode(orderJson('o1', status: 'draft_submitted', actions: [
          'approve',
          'request_revision',
          'something_new',
        ]))) as Map<String, dynamic>,
      );
      expect(order.status, OrderStatus.inReview);
      expect(order.totalPaise, 560000);
      expect(order.brandName, 'Chai Co');
      expect(order.actions, {OrderAction.approve, OrderAction.requestRevision});
      expect(order.serviceTitle, 'Food Reel');
    });

    test('unknown order statuses stay readable', () {
      expect(OrderStatus.fromApi('awaiting_creator_acceptance'), OrderStatus.requested);
      expect(OrderStatus.fromApi('cancelled_by_brand'), OrderStatus.cancelled);
      expect(OrderStatus.fromApi(null), OrderStatus.inProgress);
    });
  });
}
