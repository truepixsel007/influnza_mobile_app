import 'package:flutter_test/flutter_test.dart';
import 'package:influnza_app/core/utils/formatters.dart';
import 'package:influnza_app/core/utils/validators.dart';
import 'package:influnza_app/models/campaign_application.dart';
import 'package:influnza_app/models/catalog.dart';
import 'package:influnza_app/models/order.dart';
import 'package:influnza_app/models/user_role.dart';
import 'package:influnza_app/services/auth_service.dart';
import 'package:influnza_app/viewmodels/base_view_model.dart';
import 'package:influnza_app/viewmodels/buyer_campaigns_view_model.dart';
import 'package:influnza_app/viewmodels/buyer_view_model.dart';
import 'package:influnza_app/viewmodels/creator_campaigns_view_model.dart';
import 'package:influnza_app/viewmodels/creator_view_model.dart';
import 'package:influnza_app/viewmodels/login_view_model.dart';
import 'package:influnza_app/viewmodels/otp_view_model.dart';
import 'package:influnza_app/viewmodels/requirement_form_view_model.dart';

import 'support/fake_backend.dart';

void main() {
  test('money and validators', () {
    expect(money(560000), '₹5,600');
    expect(money(560050), '₹5,600.50');
    expect(moneyRange(300000, 800000), '₹3,000–₹8,000');
    expect(Validators.mobile('98765 43210'), isNull);
    expect(Validators.mobile('12345'), isNotNull);
    expect(Validators.postLink('https://instagram.com/reel/x'), isNull);
    expect(Validators.postLink('instagram.com'), isNotNull);
  });

  test('login sends a code; a wrong OTP shows the API message, a right one signs in', () async {
    final backend = FakeBackend(withDefaults: false);
    backend
      ..on('POST /auth/login', (_) => {'otp': {'devCode': '123456'}})
      ..on('POST /auth/verify-otp', (r) {
        if (backend.bodyOf(r)['code'] != '123456') {
          return Reply.error(400, 'INVALID_OTP', 'That code is wrong.');
        }
        return {'accessToken': 'a', 'user': userJson('creator')};
      });
    final deps = backend.dependencies();
    final login = LoginViewModel(deps.auth);

    expect(await login.sendOtp('12345'), isNull);
    expect(login.error, isNotNull);
    final sent = await login.sendOtp('98765 43210');
    expect(sent, isNotNull);
    expect(backend.bodyOf(backend.calls('POST /auth/login').single), {
      'phone': '+919876543210',
    });

    final otp = OtpViewModel(deps.auth, sent!);
    addTearDown(otp.dispose);
    expect(otp.demoCode, '123456');
    otp.updateCode('000000');
    expect(await otp.verify(), isFalse);
    expect(otp.error, 'That code is wrong.');
    otp.updateCode('123456');
    expect(await otp.verify(), isTrue);
    expect((otp.result! as SignedIn).user.role, UserRole.creator);
  });

  test('a creator accepts a request and it moves to Active', () async {
    final backend = FakeBackend()
      ..on('GET /orders', (_) => {'items': [orderJson('o1')]})
      ..on('POST /orders/o1/accept', (_) => {
        'order': orderJson('o1', status: 'in_progress', actions: ['submit_draft']),
      });
    final deps = backend.dependencies();
    await signIn(backend, deps, 'creator');
    final vm = CreatorViewModel(deps.creator, deps.orders);
    addTearDown(vm.dispose);

    await vm.load();
    expect(vm.status, LoadStatus.ready);
    expect(vm.requests.single.id, 'o1');

    expect(await vm.respond('o1', accept: true), isNull);
    expect(vm.requests, isEmpty);
    expect(vm.bookingsIn(BookingTab.active).single.status, OrderStatus.inProgress);
    expect(vm.awaitingDraft.single.id, 'o1');
  });

  test('a failed action returns the API message and leaves the order', () async {
    final backend = FakeBackend()
      ..on('GET /orders', (_) => {'items': [orderJson('o1')]})
      ..on('POST /orders/o1/accept', (_) => Reply.error(
        409,
        'ORDER_EXPIRED',
        'This request has expired.',
      ));
    final deps = backend.dependencies();
    await signIn(backend, deps, 'creator');
    final vm = CreatorViewModel(deps.creator, deps.orders);
    addTearDown(vm.dispose);
    await vm.load();

    expect(await vm.respond('o1', accept: true), 'This request has expired.');
    expect(vm.requests.single.id, 'o1');
    expect(vm.isBusy('o1'), isFalse);
  });

  test('creator load failure is shown with a retry', () async {
    final backend = FakeBackend()
      ..on('GET /creators/me', (_) => Reply.error(500, 'INTERNAL', 'Server error'));
    final deps = backend.dependencies();
    await signIn(backend, deps, 'creator');
    final vm = CreatorViewModel(deps.creator, deps.orders);
    addTearDown(vm.dispose);
    await vm.load();
    expect(vm.status, LoadStatus.failed);
    expect(vm.error, 'Server error');
  });

  test('unlisted creators see why campaigns are hidden', () async {
    final backend = FakeBackend()
      ..on('GET /campaigns/open', (_) => Reply.error(
        403,
        'CREATOR_NOT_LISTED',
        'Finish your profile first.',
      ));
    final deps = backend.dependencies();
    await signIn(backend, deps, 'creator');
    final vm = CreatorCampaignsViewModel(deps.campaigns);
    addTearDown(vm.dispose);
    await vm.load();
    expect(vm.status, LoadStatus.ready);
    expect(vm.notListed, isTrue);
  });

  test('a creator applies with a quote in paise', () async {
    final backend = FakeBackend();
    backend.on('POST /campaigns/open/cp1/applications', (r) => Reply(
        201,
        {'application': {...backend.bodyOf(r), 'id': 'ap1', 'status': 'pending'}},
      ));
    final deps = backend.dependencies();
    await signIn(backend, deps, 'creator');
    final vm = CreatorCampaignsViewModel(deps.campaigns);
    addTearDown(vm.dispose);
    await vm.load();
    final campaign = vm.results.single;

    final error = await vm.apply(
      campaign,
      const ApplicationOffer(
        pitch: 'I make food Reels for local cafes every week.',
        pricePaise: 450000,
        deliveryDays: 4,
        revisionsIncluded: 1,
      ),
    );

    expect(error, isNull);
    final sent = backend.bodyOf(backend.calls('POST /campaigns/open/cp1/applications').single);
    expect(sent['pricePaise'], 450000);
    expect(sent['deliveryDays'], 4);
    expect(vm.applicationFor('cp1')!.status, ApplicationStatus.pending);
    expect(vm.suggested, isEmpty);
  });

  test('a brand shortlists, then hires through the mock gateway', () async {
    final backend = FakeBackend()
      ..on('GET /campaigns/mine', (_) => {'items': [campaignJson('cp1')]})
      ..on('GET /campaigns/mine/cp1', (_) => {
        'campaign': campaignJson('cp1'),
        'applications': [applicationJson('ap1')],
      })
      ..on('PATCH /campaigns/applications/ap1', (_) => {'ok': true})
      ..on('POST /campaigns/applications/ap1/hire', (_) => {
        'payment': {'id': 'pay1', 'amountPaise': 252000},
        'gateway': {'provider': 'mock', 'orderId': 'order_mock_1'},
      })
      ..on('POST /checkout/pay1/mock-pay', (_) => {
        'payment': {'status': 'paid'},
        'orders': [orderJson('o7', status: 'in_progress', actions: [])],
      });
    final deps = backend.dependencies();
    await signIn(backend, deps, 'buyer');
    final vm = BuyerCampaignsViewModel(deps.campaigns, deps.payments);
    addTearDown(vm.dispose);
    await vm.load();
    await vm.loadDetail('cp1');
    final application = vm.applicationsFor('cp1').single;

    expect(await vm.decide(application, ApplicationStatus.shortlisted), isNull);
    expect(
      backend.bodyOf(backend.calls('PATCH /campaigns/applications/ap1').single),
      {'status': 'shortlisted'},
    );
    expect(vm.applicationsFor('cp1', ApplicationStatus.shortlisted), hasLength(1));

    backend.on('GET /campaigns/mine/cp1', (_) => {
      'campaign': campaignJson('cp1'),
      'applications': [applicationJson('ap1', status: 'hired')],
    });
    final result = await vm.hire(vm.applicationsFor('cp1').single);
    expect(result.isPaid, isTrue);
    expect(result.orders.single.id, 'o7');
    expect(vm.applicationsFor('cp1', ApplicationStatus.hired), hasLength(1));
  });

  test('the requirement form checks fields and sends paise and ids', () async {
    final catalog = Catalog.fromJson(catalogJson);
    CampaignBriefCheck? sent;
    final form = RequirementFormViewModel(
      (brief) async {
        sent = CampaignBriefCheck(brief.toJson());
        throw const _Stop();
      },
      catalog: catalog,
    );
    addTearDown(form.dispose);

    expect(await form.submit(), isNull);
    expect(form.firstInvalid, RequirementField.title);
    expect(form.errorOf(RequirementField.category), isNotNull);

    form
      ..title = 'Winter menu Reels'
      ..description = 'Short Reels showing our winter menu to people in Mohali.'
      ..category = catalog.categories.first
      ..budgetMin = '3000'
      ..budgetMax = '2000'
      ..applyBy = DateTime.now().add(const Duration(days: 3));
    expect(await form.submit(), isNull);
    expect(form.firstInvalid, RequirementField.budget);

    form
      ..budgetMax = '8000'
      ..toggleNiche(catalog.niches.first)
      ..creatorsNeeded = 3;
    await expectLater(form.submit(), throwsA(isA<_Stop>()));
    expect(sent!.json['budgetMinPaise'], 300000);
    expect(sent!.json['budgetMaxPaise'], 800000);
    expect(sent!.json['categoryId'], catalog.categories.first.id);
    expect(sent!.json['nicheIds'], [catalog.niches.first.id]);
    expect(sent!.json['creatorsNeeded'], 3);
  });

  test('brand search sends filters as query parameters and pages', () async {
    var page = 0;
    final backend = FakeBackend()
      ..on('GET /discovery/creators', (r) {
        page = int.parse(r.url.queryParameters['page'] ?? '1');
        return {
          'items': [listing('cr$page')],
          'total': 2,
          'hasMore': page == 1,
        };
      });
    final deps = backend.dependencies();
    final vm = BuyerViewModel(
      deps.buyer,
      deps.catalog,
      deps.orders,
      isSignedIn: () => false,
    );
    addTearDown(vm.dispose);
    await vm.load();
    await vm.search();
    expect(vm.results, hasLength(1));
    expect(vm.hasMore, isTrue);

    await vm.loadMore();
    expect(vm.results.map((c) => c.id), ['cr1', 'cr2']);
    expect(vm.hasMore, isFalse);

    vm.updateFilter(vm.filter.withNiche(vm.niches.first));
    await Future<void>.delayed(Duration.zero);
    final query = backend.calls('GET /discovery/creators').last.url.queryParameters;
    expect(query['niche'], 'food');
    expect(query.containsKey('q'), isFalse, reason: 'empty values are left out');
  });
}

class CampaignBriefCheck {
  CampaignBriefCheck(this.json);

  final Map<String, dynamic> json;
}

class _Stop implements Exception {
  const _Stop();
}
