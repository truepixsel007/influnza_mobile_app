import '../core/network/json.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.type,
    this.createdAt,
    this.read = false,
    this.orderId,
    this.campaignId,
  });

  factory AppNotification.fromJson(Json json) => AppNotification(
    id: json.text(['id', '_id']),
    title: json.text(['title', 'subject', 'heading'], 'Update'),
    body: json.text(['body', 'message', 'text']),
    type: json.str(['type', 'event']),
    createdAt: json.date(['createdAt', 'sentAt']),
    read: json.pick(['readAt']) != null || json.flag(['read', 'isRead']),
    orderId: json.str(['orderId', 'data.orderId', 'order.id', 'meta.orderId']),
    campaignId: json.str([
      'campaignId',
      'data.campaignId',
      'campaign.id',
      'meta.campaignId',
    ]),
  );

  final String id;
  final String title;
  final String body;
  final String? type;
  final DateTime? createdAt;
  final bool read;
  final String? orderId;
  final String? campaignId;

  AppNotification markedRead() => AppNotification(
    id: id,
    title: title,
    body: body,
    type: type,
    createdAt: createdAt,
    read: true,
    orderId: orderId,
    campaignId: campaignId,
  );
}
