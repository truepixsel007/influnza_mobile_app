import '../core/network/json.dart';
import 'catalog.dart';

/// The look of a service category. Categories come from the API; this only
/// picks an icon for the ones the app knows, and [other] for the rest.
enum ServiceType {
  reel('Reel'),
  story('Story'),
  post('Post'),
  collaboration('Collaboration'),
  combo('Combo'),
  other('Service');

  const ServiceType(this.label);

  final String label;

  static ServiceType fromSlug(String slug) {
    final text = slug.toLowerCase();
    if (text.contains('reel') || text.contains('video')) return reel;
    if (text.contains('stor')) return story;
    if (text.contains('combo') || text.contains('bundle')) return combo;
    if (text.contains('collab') || text.contains('ugc')) return collaboration;
    if (text.contains('post') || text.contains('carousel')) return post;
    return other;
  }
}

enum ServiceStatus {
  active('Active'),
  paused('Paused'),
  archived('Archived');

  const ServiceStatus(this.label);

  final String label;

  static ServiceStatus fromApi(String? value) => switch (value) {
    'paused' => paused,
    'archived' => archived,
    _ => active,
  };
}

/// One line of a creator's service menu. All amounts are in paise.
///
/// To the creator, [pricePaise] is their own price. To brands, the API sends
/// the listed price instead, with the platform fee already in it.
class ServiceOffering {
  const ServiceOffering({
    required this.id,
    required this.category,
    required this.title,
    required this.pricePaise,
    this.description = '',
    this.deliveryDays,
    this.revisionsIncluded,
    this.status = ServiceStatus.active,
  });

  factory ServiceOffering.fromJson(Json json) {
    final category =
        categoryFrom(json.pick(['category', 'serviceCategory'])) ??
        categoryFrom(json.pick(['categoryId', 'categorySlug'])) ??
        const ServiceCategory(id: '', slug: 'service', name: 'Service');
    return ServiceOffering(
      id: json.text(['id', '_id', 'serviceId']),
      category: category,
      title: json.text(['title', 'name'], category.name),
      description: json.text(['description']),
      pricePaise: json.whole([
        'pricePaise',
        'listedPricePaise',
        'priceListedPaise',
        'price',
      ]),
      deliveryDays: json.integer(['deliveryDays']),
      revisionsIncluded: json.integer(['revisionsIncluded', 'revisions']),
      status: ServiceStatus.fromApi(json.str(['status'])),
    );
  }

  final String id;
  final ServiceCategory category;
  final String title;
  final String description;
  final int pricePaise;
  final int? deliveryDays;
  final int? revisionsIncluded;
  final ServiceStatus status;

  ServiceType get type => ServiceType.fromSlug(category.slug);
  bool get isActive => status == ServiceStatus.active;
}

/// What a creator fills in to add or change a service. Prices are in paise.
class ServiceDraft {
  const ServiceDraft({
    required this.categoryId,
    required this.title,
    required this.description,
    required this.pricePaise,
    required this.deliveryDays,
    required this.revisionsIncluded,
  });

  final String categoryId;
  final String title;
  final String description;
  final int pricePaise;
  final int deliveryDays;
  final int revisionsIncluded;

  Json toJson() => {
    'categoryId': categoryId,
    'title': title,
    'description': description,
    'pricePaise': pricePaise,
    'deliveryDays': deliveryDays,
    'revisionsIncluded': revisionsIncluded,
  };
}
