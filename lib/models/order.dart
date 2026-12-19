import '../core/network/json.dart';
import 'catalog.dart';
import 'service_offering.dart';

/// Where an order is in its life. [fromApi] keeps unknown values readable.
enum OrderStatus {
  requested('New request', 'Waiting for the creator'),
  awaitingPayment('Awaiting payment', 'Balance due'),
  inProgress('In progress', 'Creator is working'),
  inReview('Draft in review', 'Draft to review'),
  revisionRequested('Revision requested', 'Revision requested'),
  approved('Approved', 'Waiting for the live post'),
  disputed('In dispute', 'Paused for a dispute'),
  completed('Completed', 'Completed'),
  declined('Declined', 'Declined by the creator'),
  cancelled('Cancelled', 'Cancelled');

  const OrderStatus(this.label, this.brandLabel);

  /// As the creator reads it.
  final String label;

  /// As the brand reads it.
  final String brandLabel;

  static OrderStatus fromApi(String? value) {
    final v = (value ?? '').toLowerCase();
    return switch (v) {
      'pending' ||
      'pending_acceptance' ||
      'awaiting_acceptance' ||
      'requested' ||
      'placed' ||
      'booked' => requested,
      'accepted' || 'awaiting_payment' || 'awaiting_balance' => awaitingPayment,
      'in_progress' || 'paid' || 'active' => inProgress,
      'draft_submitted' || 'in_review' || 'draft_in_review' || 'review' =>
        inReview,
      'revision_requested' || 'changes_requested' => revisionRequested,
      'approved' || 'awaiting_live' || 'posting' => approved,
      'disputed' || 'on_hold' || 'paused' => disputed,
      'completed' || 'delivered' || 'done' => completed,
      'declined' || 'rejected' => declined,
      'cancelled' || 'canceled' || 'expired' || 'refunded' => cancelled,
      _ when v.contains('acceptance') || v.contains('pending') => requested,
      _ when v.contains('review') => inReview,
      _ when v.contains('revision') => revisionRequested,
      _ when v.contains('cancel') => cancelled,
      _ when v.contains('declin') => declined,
      _ when v.contains('complete') => completed,
      _ when v.contains('payment') => awaitingPayment,
      _ => inProgress,
    };
  }

  /// Waiting for the creator to accept or decline.
  bool get isRequest => this == requested;

  bool get isClosed =>
      this == completed || this == declined || this == cancelled;

  bool get isActive => !isRequest && !isClosed;

  /// Position on the brand's paid → draft → live → done bar, 0 to 3.
  int get stage => switch (this) {
    requested || awaitingPayment || inProgress => 0,
    inReview || revisionRequested || disputed => 1,
    approved => 2,
    completed || declined || cancelled => 3,
  };
}

/// What the signed-in user may do with an order now. The API lists these in
/// `actions`, so the app never has to work out the rules itself.
enum OrderAction {
  accept('accept'),
  decline('decline'),
  payBalance('pay_balance'),
  submitDraft('submit_draft'),
  submitLiveLink('submit_live_link'),
  approve('approve'),
  requestRevision('request_revision'),
  cancel('cancel'),
  review('review'),
  dispute('dispute');

  const OrderAction(this.apiValue);

  final String apiValue;

  static OrderAction? fromApi(String value) =>
      values.where((a) => a.apiValue == value).firstOrNull;
}

class DraftFile {
  const DraftFile({
    required this.index,
    required this.name,
    this.contentType,
    this.sizeBytes,
  });

  factory DraftFile.fromJson(Json json, int position) => DraftFile(
    index: json.whole(['index'], position),
    name: json.text(['fileName', 'name', 'originalName'], 'File ${position + 1}'),
    contentType: json.str(['contentType', 'mimeType']),
    sizeBytes: json.integer(['sizeBytes', 'size']),
  );

  final int index;
  final String name;
  final String? contentType;
  final int? sizeBytes;

  bool get isVideo => contentType?.startsWith('video') ?? false;
}

class Draft {
  const Draft({
    required this.id,
    required this.files,
    this.url,
    this.note,
    this.feedback,
    this.status,
    this.submittedAt,
  });

  factory Draft.fromJson(Json json) {
    final files = json.objects(['files', 'uploads']);
    return Draft(
      id: json.text(['id', '_id']),
      files: [for (final (i, f) in files.indexed) DraftFile.fromJson(f, i)],
      url: json.str(['url', 'link']),
      note: json.str(['note']),
      feedback: json.str(['feedback', 'revisionFeedback', 'review.feedback']),
      status: json.str(['status']),
      submittedAt: json.date(['submittedAt', 'createdAt']),
    );
  }

  final String id;
  final List<DraftFile> files;
  final String? url;
  final String? note;

  /// What the brand asked to change.
  final String? feedback;
  final String? status;
  final DateTime? submittedAt;
}

class OrderEvent {
  const OrderEvent({required this.label, this.note, this.at});

  factory OrderEvent.fromJson(Json json) {
    final type = json.text(['type', 'event', 'status', 'action']);
    return OrderEvent(
      label: json.str(['label', 'title', 'message', 'description']) ??
          _humanize(type),
      note: json.str(['note', 'feedback', 'details']),
      at: json.date(['at', 'createdAt', 'timestamp', 'date']),
    );
  }

  final String label;
  final String? note;
  final DateTime? at;
}

String _humanize(String key) {
  final words = key.replaceAll(RegExp('[_.-]+'), ' ').trim();
  return words.isEmpty
      ? 'Update'
      : words[0].toUpperCase() + words.substring(1).toLowerCase();
}

/// An order, as the brand who placed it or the creator who received it sees
/// it. Amounts are in paise: brands see listed prices with the platform fee
/// built in, creators see their own price.
class Order {
  const Order({
    required this.id,
    required this.reference,
    required this.status,
    required this.serviceTitle,
    required this.category,
    required this.brandName,
    required this.creatorName,
    required this.totalPaise,
    this.creatorId,
    this.serviceId,
    this.bookingPaise,
    this.balancePaise,
    this.requiresPosting = true,
    this.revisionsIncluded,
    this.revisionsUsed,
    this.requirements,
    this.links = const [],
    this.drafts = const [],
    this.timeline = const [],
    this.actions = const {},
    this.liveUrl,
    this.createdAt,
    this.respondBy,
    this.payBy,
    this.deliverBy,
    this.postBy,
    this.late = false,
    this.paymentId,
    this.balancePaymentId,
    this.refundPaise,
    this.lateCancelRefundPaise,
    this.hasReview = false,
    this.hasDispute = false,
    this.campaignTitle,
  });

  factory Order.fromJson(Json json) {
    final service = json.obj(['service', 'serviceSnapshot', 'item']) ??
        const <String, dynamic>{};
    final category =
        categoryFrom(service.pick(['category', 'serviceCategory'])) ??
        categoryFrom(json.pick(['category', 'serviceCategory'])) ??
        const ServiceCategory(id: '', slug: 'service', name: 'Service');
    final brief = json.obj(['brief']) ?? const <String, dynamic>{};
    final status = OrderStatus.fromApi(json.str(['status']));
    return Order(
      id: json.text(['id', '_id']),
      reference: json.text(['number', 'orderNumber', 'reference', 'code', 'id']),
      status: status,
      serviceTitle: service.str(['title', 'name']) ??
          json.text(['serviceTitle', 'title'], category.name),
      category: category,
      serviceId: service.str(['id', '_id']) ?? json.str(['serviceId']),
      brandName: json.text([
        'brand.name',
        'brand.businessName',
        'buyer.name',
        'brandName',
        'buyerName',
      ], 'Brand'),
      creatorName: json.text([
        'creator.name',
        'creator.displayName',
        'creatorName',
      ], 'Creator'),
      creatorId: json.str(['creator.id', 'creatorId']),
      totalPaise: json.whole([
        'totalPaise',
        'pricePaise',
        'listedPricePaise',
        'amountPaise',
        'creatorPricePaise',
      ]),
      bookingPaise: json.integer(['bookingAmountPaise', 'bookingPaise', 'paidPaise']),
      balancePaise: json.integer(['balancePaise', 'balanceDuePaise']),
      requiresPosting: service.flag(['requiresPosting'], json.flag(['requiresPosting'], true)),
      revisionsIncluded: service.integer(['revisionsIncluded']) ??
          json.integer(['revisionsIncluded']),
      revisionsUsed: json.integer(['revisionsUsed', 'revisionCount']),
      requirements: brief.str(['requirements', 'text']) ?? json.str(['requirements']),
      links: brief.strings(['links']),
      drafts: json.objects(['drafts']).map(Draft.fromJson).toList(),
      timeline: json
          .objects(['timeline', 'events', 'history'])
          .map(OrderEvent.fromJson)
          .toList(),
      actions: {
        for (final action in json.strings(['actions', 'availableActions']))
          ?OrderAction.fromApi(action),
      },
      liveUrl: json.str(['liveUrl', 'livePostUrl', 'live.url']),
      createdAt: json.date(['createdAt', 'bookedAt', 'placedAt']),
      respondBy: json.date(['acceptBy', 'respondBy', 'acceptDeadline', 'expiresAt']),
      payBy: json.date(['payBy', 'balanceDueAt']),
      deliverBy: json.date(['deliverBy', 'deliveryDueAt', 'dueAt', 'deliveryDate']),
      postBy: json.date(['postBy', 'postingDueAt', 'liveBy']),
      late: json.flag(['late', 'isLate']),
      paymentId: json.str(['paymentId', 'bookingPaymentId', 'payment.id']),
      balancePaymentId: json.str(['balancePaymentId', 'balancePayment.id']),
      refundPaise: json.integer(['refund.amountPaise', 'refundPaise', 'refundedPaise']),
      lateCancelRefundPaise: json.integer(['lateCancelRefundPaise']),
      hasReview: json.pick(['review']) != null || json.flag(['reviewed', 'hasReview']),
      hasDispute: json.pick(['dispute']) != null ||
          json.flag(['disputed', 'hasDispute', 'dispute.open']) ||
          status == OrderStatus.disputed,
      campaignTitle: json.str(['campaign.title', 'campaignTitle']),
    );
  }

  final String id;

  /// What people call the order, such as `INF-1042`.
  final String reference;
  final OrderStatus status;
  final String serviceTitle;
  final ServiceCategory category;
  final String? serviceId;
  final String brandName;
  final String creatorName;
  final String? creatorId;
  final int totalPaise;
  final int? bookingPaise;
  final int? balancePaise;
  final bool requiresPosting;
  final int? revisionsIncluded;
  final int? revisionsUsed;
  final String? requirements;
  final List<String> links;
  final List<Draft> drafts;
  final List<OrderEvent> timeline;

  /// Empty in lists; filled when one order is loaded.
  final Set<OrderAction> actions;
  final String? liveUrl;
  final DateTime? createdAt;
  final DateTime? respondBy;
  final DateTime? payBy;
  final DateTime? deliverBy;
  final DateTime? postBy;

  /// The creator missed the delivery or posting date.
  final bool late;
  final String? paymentId;
  final String? balancePaymentId;
  final int? refundPaise;
  final int? lateCancelRefundPaise;
  final bool hasReview;
  final bool hasDispute;
  final String? campaignTitle;

  ServiceType get type => ServiceType.fromSlug(category.slug);

  Draft? get latestDraft => drafts.lastOrNull;

  /// The next date that matters, for list rows.
  DateTime? get dueDate => switch (status) {
    OrderStatus.requested => respondBy,
    OrderStatus.awaitingPayment => payBy ?? deliverBy,
    OrderStatus.approved => postBy ?? deliverBy,
    _ => deliverBy ?? postBy,
  };

  /// What the brand should do next, or what they are waiting for.
  String get brandNextStep => switch (status) {
    OrderStatus.requested => 'Waiting for the creator to accept',
    OrderStatus.awaitingPayment => 'Pay the balance to start the work',
    OrderStatus.inProgress => late ? 'The creator is late' : 'Creator is working on it',
    OrderStatus.inReview => 'A draft is waiting for your review',
    OrderStatus.revisionRequested => 'Creator is making your changes',
    OrderStatus.approved => 'Waiting for the creator to post',
    OrderStatus.disputed => 'Paused while our team looks into it',
    OrderStatus.completed => hasReview ? 'Delivered' : 'Delivered. Rate the creator',
    OrderStatus.declined => 'The creator declined. Your booking is refunded',
    OrderStatus.cancelled => 'Cancelled',
  };

  /// What the creator should do next.
  String get creatorNextStep => switch (status) {
    OrderStatus.requested => 'Accept or decline',
    OrderStatus.awaitingPayment => 'Waiting for the brand to pay the balance',
    OrderStatus.inProgress => 'Submit your draft',
    OrderStatus.inReview => 'The brand is reviewing your draft',
    OrderStatus.revisionRequested => 'Make the changes and send a new draft',
    OrderStatus.approved =>
      requiresPosting ? 'Post it and share the live link' : 'Approved',
    OrderStatus.disputed => 'Paused while our team looks into it',
    OrderStatus.completed => 'Completed',
    OrderStatus.declined => 'Declined',
    OrderStatus.cancelled => 'Cancelled',
  };

  /// Actions from the API, or ones that follow from the status in a list
  /// where the API sent none.
  Set<OrderAction> get likelyActions {
    if (actions.isNotEmpty) return actions;
    return switch (status) {
      OrderStatus.requested => {OrderAction.accept, OrderAction.decline},
      OrderStatus.inProgress ||
      OrderStatus.revisionRequested => {OrderAction.submitDraft},
      OrderStatus.inReview => {OrderAction.approve, OrderAction.requestRevision},
      OrderStatus.awaitingPayment => {OrderAction.payBalance},
      OrderStatus.approved when requiresPosting => {OrderAction.submitLiveLink},
      _ => const {},
    };
  }
}

/// A page of orders, with how many are in each status.
class OrderPage {
  const OrderPage({required this.orders, this.counts = const {}});

  factory OrderPage.fromJson(Object? body) => OrderPage(
    orders: listOf(body, ['orders']).map(Order.fromJson).toList(),
    counts: {
      if (body is Map && body['counts'] is Map)
        for (final MapEntry(:key, :value) in (body['counts'] as Map).entries)
          '$key': asInt(value) ?? 0,
    },
  );

  final List<Order> orders;
  final Map<String, int> counts;
}

/// A file a creator is attaching to a draft.
class DraftUpload {
  const DraftUpload({
    required this.fileName,
    required this.contentType,
    required this.bytes,
  });

  final String fileName;
  final String contentType;
  final List<int> bytes;
}
