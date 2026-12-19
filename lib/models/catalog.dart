import '../core/network/json.dart';

/// A content niche, such as Fashion. Niches are managed by admins, so the
/// app loads them from `/catalog` instead of hard-coding them.
class Niche {
  const Niche({required this.id, required this.slug, required this.name});

  factory Niche.fromJson(Json json) {
    final name = json.text(['name', 'label', 'title']);
    return Niche(
      id: json.text(['id', '_id']),
      slug: json.text(['slug'], _slugify(name)),
      name: name,
    );
  }

  final String id;
  final String slug;
  final String name;

  String get label => name;

  @override
  bool operator ==(Object other) =>
      other is Niche &&
      (id.isNotEmpty && other.id == id || other.slug == slug);

  @override
  int get hashCode => slug.hashCode;
}

/// A kind of service, such as a Reel. Prices are in paise.
class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.slug,
    required this.name,
    this.minPricePaise,
    this.maxPricePaise,
    this.requiresPosting = true,
  });

  factory ServiceCategory.fromJson(Json json) {
    final name = json.text(['name', 'label', 'title']);
    return ServiceCategory(
      id: json.text(['id', '_id']),
      slug: json.text(['slug'], _slugify(name)),
      name: name,
      minPricePaise: json.integer(['minPricePaise', 'priceMinPaise']),
      maxPricePaise: json.integer(['maxPricePaise', 'priceMaxPaise']),
      requiresPosting: json.flag(['requiresPosting'], true),
    );
  }

  final String id;
  final String slug;
  final String name;
  final int? minPricePaise;
  final int? maxPricePaise;

  /// True when the creator posts the content on Instagram.
  final bool requiresPosting;

  @override
  bool operator ==(Object other) =>
      other is ServiceCategory &&
      (id.isNotEmpty && other.id == id || other.slug == slug);

  @override
  int get hashCode => slug.hashCode;
}

/// Everything `/catalog` returns: active niches and service categories, and
/// the languages and states creators and brands pick from.
class Catalog {
  const Catalog({
    this.niches = const [],
    this.categories = const [],
    this.languages = const [],
    this.states = const [],
  });

  factory Catalog.fromJson(Json json) => Catalog(
    niches: json.objects(['niches']).map(Niche.fromJson).toList(),
    categories: json
        .objects(['serviceCategories', 'categories'])
        .map(ServiceCategory.fromJson)
        .toList(),
    languages: json.strings(['languages']),
    states: json.strings(['states']),
  );

  static const empty = Catalog();

  final List<Niche> niches;
  final List<ServiceCategory> categories;
  final List<String> languages;
  final List<String> states;

  Niche? nicheById(String id) =>
      niches.where((n) => n.id == id || n.slug == id).firstOrNull;

  ServiceCategory? categoryById(String id) =>
      categories.where((c) => c.id == id || c.slug == id).firstOrNull;
}

String _slugify(String name) =>
    name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');

/// A [Niche] from the many shapes the API may use for one: an object, an
/// id, or a name.
Niche? nicheFrom(Object? value) => switch (value) {
  Map() => Niche.fromJson(value.cast<String, dynamic>()),
  String() when value.isNotEmpty => Niche(
    id: value,
    slug: _slugify(value),
    name: value,
  ),
  _ => null,
};

/// A [ServiceCategory] from an object, or a bare id, slug or name.
ServiceCategory? categoryFrom(Object? value) => switch (value) {
  Map() => ServiceCategory.fromJson(value.cast<String, dynamic>()),
  String() when value.isNotEmpty => ServiceCategory(
    id: value,
    slug: _slugify(value),
    name: value,
  ),
  _ => null,
};
