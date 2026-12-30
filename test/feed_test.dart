import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/app_scope.dart';
import 'package:influnza_app/core/theme/app_theme.dart';
import 'package:influnza_app/models/feed.dart';
import 'package:influnza_app/viewmodels/base_view_model.dart';
import 'package:influnza_app/viewmodels/feed_view_model.dart';
import 'package:influnza_app/views/buyer/buyer_home_screen.dart';
import 'package:influnza_app/views/buyer/creator_detail_screen.dart';
import 'package:influnza_app/views/creator/creator_home_screen.dart';
import 'package:influnza_app/views/feed/creator_post_card.dart';

import 'support/fake_backend.dart';

/// `/feed` is not on the development server yet, so its shape here is a guess.
Map<String, dynamic> campaignItem(String id, {String brand = 'b1', bool liked = false}) => {
  'type': 'campaign',
  'campaign': {
    ...campaignJson(id),
    'brand': {'id': brand, 'name': 'Brand $brand'},
  },
  'engagement': {'likes': 4, 'comments': 1, 'liked': liked, 'saved': false},
  'following': false,
};

final media = {
  'recentMedia': [
    {'igMediaId': 'm0', 'likeCount': 400, 'commentsCount': 10, 'mediaType': 'VIDEO'},
  ],
};

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<(AppDependencies, FeedViewModel)> feed(FakeBackend backend, String role) async {
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    await signIn(backend, deps, role);
    final viewModel = FeedViewModel(
      deps.feed,
      forCreator: role == 'creator',
      isSignedIn: () => deps.session.isSignedIn,
    );
    addTearDown(viewModel.dispose);
    return (deps, viewModel);
  }

  test('a creator’s feed is brands’ campaigns, page after page', () async {
    final backend = FakeBackend()
      ..on('GET /feed', (r) => r.url.queryParameters['cursor'] == null
          ? {'data': [campaignItem('cp1'), campaignItem('cp2', brand: 'b2')], 'nextCursor': 'c2'}
          : {'data': [campaignItem('cp2', brand: 'b2'), campaignItem('cp3')], 'nextCursor': null});
    final (_, viewModel) = await feed(backend, 'creator');
    await viewModel.load();

    expect(viewModel.isSocial, isTrue);
    expect(viewModel.posts, everyElement(isA<CampaignPost>()));
    expect(viewModel.accounts.map((a) => a.name), ['Brand b1', 'Brand b2']);
    expect(viewModel.posts.first.likes, 4);

    await viewModel.loadMore();
    expect(viewModel.posts.map((p) => p.id), ['cp1', 'cp2', 'cp3']);
    await viewModel.loadMore();
    expect(backend.calls('GET /feed'), hasLength(2));

    viewModel.pickAccount(viewModel.accounts.last);
    expect(viewModel.posts.map((p) => p.id), ['cp2']);
  });

  test('a brand’s feed is creators with their posts', () async {
    final backend = FakeBackend()
      ..on('GET /feed', (_) => {
        'data': [
          {'type': 'creator', 'creator': {...listing('cr1'), 'userId': 'u9'}, ...media},
        ],
      });
    final (_, viewModel) = await feed(backend, 'buyer');
    await viewModel.load();
    final post = viewModel.posts.single as CreatorPost;
    expect(post.creator.id, 'cr1');
    expect(post.ownerId, 'u9');
    expect(post.media.single.likes, 400);
    expect(backend.calls('GET /discovery/creators/cr1'), isEmpty);
  });

  test('likes and follows show at once, and are taken back when refused', () async {
    var refuse = false;
    Object? answer(_) => refuse ? Reply.error(500, 'X', 'Not now.') : const Reply(204);
    final backend = FakeBackend()
      ..on('GET /feed', (_) => {'data': [campaignItem('cp1'), campaignItem('cp2')]})
      ..on('PUT /engagement/campaign/cp1/like', answer)
      ..on('DELETE /engagement/campaign/cp1/like', answer)
      ..on('PUT /follows/b1', answer);
    final (_, viewModel) = await feed(backend, 'creator');
    await viewModel.load();

    expect(await viewModel.toggleLiked(viewModel.posts.first), isNull);
    expect((viewModel.posts.first.isLiked, viewModel.posts.first.likes), (true, 5));
    expect(await viewModel.toggleFollowing(viewModel.posts.first), isNull);
    expect(viewModel.posts.map((p) => p.isFollowing), [true, true]);

    refuse = true;
    expect(await viewModel.toggleLiked(viewModel.posts.first), 'Not now.');
    expect((viewModel.posts.first.isLiked, viewModel.posts.first.likes), (true, 5));
  });

  test('without /feed, brands get listed creators with their posts', () async {
    final backend = FakeBackend()
      ..on('GET /discovery/creators', (r) => {
        'data': [listing('cr${r.url.queryParameters['page']}')],
        'pagination': {'page': 1, 'limit': 8, 'total': 2, 'totalPages': 2},
      })
      ..on('GET /discovery/creators/cr1', (_) => {'creator': listing('cr1'), ...media});
    final (_, viewModel) = await feed(backend, 'buyer');
    await viewModel.load();
    expect(viewModel.isSocial, isFalse);
    expect((viewModel.posts.single as CreatorPost).media, hasLength(1));

    // cr2's profile does not load; the creator still shows.
    await viewModel.loadMore();
    expect(viewModel.posts.map((p) => p.id), ['cr1', 'cr2']);
    expect(backend.calls('GET /feed'), hasLength(1));
  });

  test('a creator who is not listed is told so', () async {
    final backend = FakeBackend()
      ..on('GET /campaigns/open', (_) => Reply.error(403, 'CREATOR_NOT_LISTED', 'No.'));
    final (_, viewModel) = await feed(backend, 'creator');
    await viewModel.load();
    expect(viewModel.status, LoadStatus.ready);
    expect(viewModel.notListed, isTrue);
  });

  Future<void> open(WidgetTester tester, FakeBackend backend, String? role, Widget screen) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deps = backend.dependencies();
    addTearDown(deps.dispose);
    if (role != null) await tester.runAsync(() => signIn(backend, deps, role));
    await tester.pumpWidget(AppScope(
      dependencies: deps,
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('the first tab opens on creators for a guest brand', (tester) async {
    final backend = FakeBackend();
    await open(tester, backend, null, const BuyerHomeScreen());
    expect(backend.calls('GET /feed'), isEmpty);
    expect(find.byType(CreatorPostCard), findsWidgets);
    await tester.tap(find.text('View profile').first);
    await tester.pumpAndSettle();
    expect(find.byType(CreatorDetailScreen), findsOneWidget);
  });

  testWidgets('a brand’s feed shows creators as the database has them', (tester) async {
    // As the development server sends it.
    final creator = {
      'id': 'cr9',
      'name': 'mukul jha',
      'bio': 'Lorem Ipsum',
      'city': 'Gurugram',
      'state': 'Haryana',
      'niches': [
        {'slug': 'fashion', 'name': 'Fashion'},
      ],
      'instagram': {
        'source': 'instagram',
        'username': 'demo.creator3462',
        'followersCount': 30000,
        'engagementRateBp': 228,
      },
      'startingPricePaise': 180000,
      'serviceCategories': [
        {'slug': 'reel', 'name': 'Instagram Reel'},
      ],
      'rating': {'average': 4, 'count': 1},
    };
    final backend = FakeBackend()
      ..on('GET /discovery/creators', (_) => {'data': [creator]})
      ..on('GET /discovery/creators/cr9', (_) => {
        'creator': creator,
        'services': <Object>[],
        'recentMedia': [
          {
            'igMediaId': 'mock-media-0',
            'caption': 'Sample post 1',
            'commentsCount': 41,
            'likeCount': 537,
            'mediaProductType': 'REELS',
            'mediaType': 'VIDEO',
          },
        ],
      });
    await open(tester, backend, null, const BuyerHomeScreen());
    // Over their picture in the row, and on their post.
    expect(find.text('mukul jha'), findsNWidgets(2));
    expect(find.text('Fashion creator'), findsNothing);
    for (final text in [
      'Gurugram, Haryana · 30K followers', '2.28% engagement', '4.0 (1)', //
      'Instagram Reel', 'From ₹1,800', 'Sample post 1', '537', '41',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.textContaining('demo.creator3462'), findsNothing);

    await tester.tap(find.text('View profile'));
    await tester.pumpAndSettle();
    expect(find.text('mukul jha'), findsWidgets);
  });

  testWidgets('the first tab opens on brands for a creator', (tester) async {
    final backend = FakeBackend()
      ..on('GET /feed', (_) => {'data': [campaignItem('cp1')]});
    await open(tester, backend, 'creator', const CreatorHomeScreen());
    expect(find.text('Brand b1'), findsNWidgets(2));
    expect(find.text('Winter menu Reels'), findsOneWidget);
    for (final label in ['4 likes', '1 comment']) {
      expect(
        find.byWidgetPredicate((w) => w is Text && w.semanticsLabel == label),
        findsOneWidget,
      );
    }
    expect(find.byType(CreatorPostCard), findsNothing);

    await tester.tap(find.text('Overview'));
    await tester.pumpAndSettle();
    expect(find.text('Campaigns for you'), findsOneWidget);
  });
}
