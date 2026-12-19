import '../core/network/json.dart';

/// Why a brand or creator opens a dispute. `not_delivered` is the
/// collection's example; the others follow the same naming.
enum DisputeReason {
  notDelivered('not_delivered', 'Not delivered'),
  qualityIssue('quality_issue', 'Not what was agreed'),
  paymentIssue('payment_issue', 'Payment problem'),
  other('other', 'Something else');

  const DisputeReason(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class DisputeMessage {
  const DisputeMessage({required this.author, required this.text, this.links = const [], this.at});

  factory DisputeMessage.fromJson(Json json) => DisputeMessage(
    author: json.text([
      'authorName',
      'author.name',
      'senderName',
      'authorRole',
      'from',
      'role',
    ], 'Message'),
    text: json.text(['text', 'message', 'body']),
    links: json.strings(['links']),
    at: json.date(['createdAt', 'at']),
  );

  final String author;
  final String text;
  final List<String> links;
  final DateTime? at;
}

class Dispute {
  const Dispute({
    required this.id,
    required this.status,
    required this.reason,
    required this.description,
    this.messages = const [],
    this.resolution,
    this.openedAt,
  });

  static Dispute? fromJson(Object? body) {
    if (body is! Map) return null;
    final root = body.cast<String, dynamic>();
    final json = root.obj(['dispute']) ?? root;
    if (json.str(['id', '_id']) == null) return null;
    return Dispute(
      id: json.text(['id', '_id']),
      status: json.text(['status'], 'open'),
      reason: json.text(['reason']).replaceAll('_', ' '),
      description: json.text(['description']),
      messages: json.objects(['messages']).map(DisputeMessage.fromJson).toList(),
      resolution: json.str(['resolution', 'resolutionNote', 'outcome']),
      openedAt: json.date(['createdAt', 'openedAt']),
    );
  }

  final String id;
  final String status;
  final String reason;
  final String description;
  final List<DisputeMessage> messages;
  final String? resolution;
  final DateTime? openedAt;

  bool get isOpen => status == 'open' || status == 'in_review' || status == 'pending';
}

/// A payment receipt, shown as labelled lines.
class Receipt {
  const Receipt({required this.title, required this.lines, this.totalPaise, this.issuedAt});

  factory Receipt.fromJson(Object? body) {
    final root = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final json = root.obj(['receipt']) ?? root;
    final items = json.objects(['items', 'lines', 'orders']);
    return Receipt(
      title: json.text(['number', 'receiptNumber', 'id'], 'Receipt'),
      issuedAt: json.date(['issuedAt', 'paidAt', 'createdAt']),
      totalPaise: json.integer(['totalPaise', 'amountPaise', 'paidPaise']),
      lines: [
        for (final item in items)
          (
            item.text(['description', 'title', 'service.title', 'serviceTitle', 'reference'], 'Item'),
            item.whole(['amountPaise', 'pricePaise', 'bookingAmountPaise', 'totalPaise']),
          ),
      ],
    );
  }

  final String title;
  final DateTime? issuedAt;
  final int? totalPaise;
  final List<(String, int)> lines;
}

class ContactTopic {
  const ContactTopic(this.value, this.label);

  final String value;
  final String label;
}

/// From `GET /contact`.
class ContactInfo {
  const ContactInfo({this.legalName, this.address, this.email, this.topics = const []});

  factory ContactInfo.fromJson(Object? body) {
    final json = body is Map ? body.cast<String, dynamic>() : const <String, dynamic>{};
    final business = json.obj(['business', 'contact']) ?? json;
    final topics = json.pick(['topics']);
    return ContactInfo(
      legalName: business.str(['legalName', 'name']),
      address: business.str(['address']),
      email: business.str(['email']),
      topics: [
        if (topics is List)
          for (final topic in topics)
            if (topic is String)
              ContactTopic(topic, topic[0].toUpperCase() + topic.substring(1))
            else if (topic is Map)
              ContactTopic(
                '${topic['value'] ?? topic['id'] ?? topic['key']}',
                '${topic['label'] ?? topic['name'] ?? topic['value']}',
              ),
      ],
    );
  }

  final String? legalName;
  final String? address;
  final String? email;
  final List<ContactTopic> topics;
}
