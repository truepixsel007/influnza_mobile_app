import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/models/creator_profile.dart';
import 'package:influnza_app/models/instagram_link.dart';
import 'package:influnza_app/services/creator_service.dart';
import 'package:influnza_app/views/creator/creator_home_screen.dart';
import 'package:influnza_app/views/creator/instagram_details_screen.dart';

import 'support/fake_backend.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('the sign-in link keeps the cookie the API checks at the end', () async {
    final backend = FakeBackend()
      ..on('GET /instagram/connect', (_) => const Reply(
        200,
        {
          'authorizeUrl':
              'https://www.instagram.com/oauth/authorize?state=s1&redirect_uri='
              'https%3A%2F%2Fapi.test%2Fapi%2Fv1%2Finstagram%2Fcallback',
        },
        {'set-cookie': 'inf_ig_nonce=ab%2Bc; Path=/api/v1/instagram/callback; HttpOnly'},
      ));
    final link = await CreatorService(backend.api()).instagramConnect();
    expect(link.nonce, 'ab+c');
    expect('${link.callbackUrl}', 'https://api.test/api/v1/instagram/callback');
  });

  test('without a redirect address, the cookie belongs to the API', () {
    final link = InstagramLink(
      authorizeUrl: Uri.parse('https://api.test/mock?state=s'),
      nonce: 'n',
      apiUrl: Uri.parse('https://api.test/api/v1'),
    );
    expect('${link.callbackUrl}', 'https://api.test/api/v1/instagram/callback');
  });

  test('only the page the API ends on finishes the sign-in', () {
    InstagramConnectResult? read(String url) => InstagramConnectResult.fromUrl(Uri.parse(url));
    expect(read('https://www.instagram.com/oauth/authorize?result=connected'), isNull);
    expect(read('https://web.test/dashboard/instagram'), isNull);
    expect(read('https://web.test/dashboard/instagram?result=connected')!.connected, isTrue);
    final failed = read('http://localhost:3000/dashboard/instagram?result=error&reason=not_professional')!;
    expect(failed.connected, isFalse);
    expect(failed.message, contains('professional account'));
  });

  // The link, the redirect and the posts are as the development server sends
  // them. The keys inside `connection` are those of `/discovery/creators`, and
  // the ones inside `insights` are a guess.
  Map<String, Object?> demoStatus({bool connected = true}) => {
    'provider': 'mock',
    'connection': connected
        ? {
            'username': 'demo.creator7377',
            'name': 'Demo Creator',
            'accountType': 'MEDIA_CREATOR',
            'status': 'active',
            'followersCount': 25000,
            'mediaCount': 137,
            'engagementRateBp': 274,
            'avgLikes': 654,
            'lastSyncedAt': DateTime.now().toUtc().toIso8601String(),
          }
        : null,
    'verification': {'status': 'pending', 'method': 'instagram'},
    'recentMedia': [
      if (connected)
        for (var i = 0; i < 12; i++)
          {
            'igMediaId': 'mock-media-$i',
            'likeCount': 400 + i,
            'commentsCount': 10,
            'mediaType': i.isEven ? 'VIDEO' : 'IMAGE',
          },
    ],
    'insights': connected
        ? {'reach': 52000, 'views': 140000, 'accountsEngaged': 4100, 'totalInteractions': 9800}
        : null,
  };

  test('insights are read however they are nested', () {
    for (final insights in <Object>[
      {'period': 'days_28', 'metrics': {'reach': 5, 'total_interactions': 7}, 'fetchedAt': 'x'},
      [
        {'name': 'reach', 'total_value': {'value': 5}},
        {'name': 'total_interactions', 'value': 7},
      ],
    ]) {
      final status = InstagramStatus.fromJson({...demoStatus(), 'insights': insights});
      expect((status.reach, status.interactions, status.views), (5, 7, null));
    }
  });

  testWidgets('the demo account connects without a web page, and shows its numbers', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var connected = false;
    final backend = FakeBackend()
      ..on('GET /instagram/status', (_) => demoStatus(connected: connected))
      ..on('GET /instagram/connect', (_) => const Reply(
        200,
        {'authorizeUrl': 'http://localhost:4000/api/v1/instagram/callback?code=mock&state=s1'},
        {'set-cookie': 'inf_ig_nonce=ab%2Bc; Path=/api/v1/instagram/callback; HttpOnly'},
      ))
      ..on('GET /instagram/callback', (r) {
        connected = r.headers['Cookie'] == 'inf_ig_nonce=ab%2Bc' &&
            r.url.queryParameters['state'] == 's1' &&
            !r.followRedirects;
        return Reply(302, null, {
          'location': 'http://localhost:3000/dashboard/instagram?result='
              '${connected ? 'connected' : 'error&reason=invalid_state'}',
        });
      });
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    await tester.runAsync(() => signIn(backend, deps, 'creator'));
    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(theme: AppTheme.light, home: const CreatorHomeScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Dev mode · Demo account'), findsOneWidget);
    expect(find.text('View Details'), findsNothing);
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();

    expect(backend.calls('GET /instagram/callback').single.url.host, Uri.parse(base).host);
    // The profile keeps to the essentials.
    for (final text in [
      'Instagram connected.', '@demo.creator7377', 'Pending approval', //
      '25K', '137', '2.74%',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    for (final text in ['654', '52K', 'Recent posts', 'Disconnect', 'Update numbers']) {
      expect(find.text(text), findsNothing, reason: text);
    }

    await tester.tap(find.text('View Details'));
    await tester.pumpAndSettle();
    for (final text in [
      '@demo.creator7377', '25K', '137', '2.74%', '654', //
      '52K', '140K', '4.1K', '9.8K', 'Recent posts', 'Update numbers', 'Disconnect',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.textContaining('reviewing your account'), findsOneWidget);
    expect(find.text('Demo Creator · Creator account'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a creator disconnects Instagram from the profile, after a warning', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var connected = true;
    final backend = FakeBackend()
      ..on('GET /instagram/status', (_) => {
        'connected': connected,
        if (connected) 'account': {'username': 'asha.eats', 'followersCount': 52000},
      })
      ..on('POST /instagram/disconnect', (_) {
        connected = false;
        return const Reply(204);
      });
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    await tester.runAsync(() => signIn(backend, deps, 'creator'));
    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(theme: AppTheme.light, home: const CreatorHomeScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('@asha.eats'), findsOneWidget);
    expect(find.text('52K'), findsOneWidget);
    expect(find.text('Connected'), findsOneWidget);
    await tester.tap(find.text('View Details'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Disconnect'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(backend.calls('POST /instagram/disconnect'), isEmpty);

    await tester.tap(find.text('Disconnect'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Disconnect').last);
    await tester.pumpAndSettle();
    expect(backend.calls('POST /instagram/disconnect'), hasLength(1));
    // Nothing is left to show, so it goes back to the profile.
    expect(find.byType(InstagramDetailsScreen), findsNothing);
    expect(find.text('Connect'), findsOneWidget);
    expect(find.text('Not connected'), findsOneWidget);
  });
}
