/// Tolerant readers for API responses.
///
/// The Postman collection documents requests but not every response field,
/// so each reader accepts a few likely names for a field and never throws on
/// a missing or oddly typed value. Every model's `fromJson` goes through
/// these, which keeps any renaming to one place.
typedef Json = Map<String, dynamic>;

extension JsonRead on Json {
  /// The first of [keys] present with a non-null value. A key may be a path
  /// such as `creator.name`.
  Object? pick(List<String> keys) {
    for (final key in keys) {
      final value = _path(key);
      if (value != null) return value;
    }
    return null;
  }

  Object? _path(String key) {
    if (!key.contains('.')) return this[key];
    Object? current = this;
    for (final part in key.split('.')) {
      if (current is! Map) return null;
      current = current[part];
    }
    return current;
  }

  String? str(List<String> keys) {
    final value = pick(keys);
    if (value == null) return null;
    if (value is String) return value.isEmpty ? null : value;
    if (value is num || value is bool) return '$value';
    return null;
  }

  String text(List<String> keys, [String fallback = '']) =>
      str(keys) ?? fallback;

  int? integer(List<String> keys) => asInt(pick(keys));

  int whole(List<String> keys, [int fallback = 0]) =>
      integer(keys) ?? fallback;

  double? decimal(List<String> keys) => asDouble(pick(keys));

  bool flag(List<String> keys, [bool fallback = false]) {
    final value = pick(keys);
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) return value == 'true' || value == '1';
    return fallback;
  }

  DateTime? date(List<String> keys) => asDate(pick(keys));

  Json? obj(List<String> keys) {
    final value = pick(keys);
    return value is Map ? value.cast<String, dynamic>() : null;
  }

  List<Json> objects(List<String> keys) => asObjects(pick(keys));

  List<String> strings(List<String> keys) {
    final value = pick(keys);
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is String && item.isNotEmpty)
          item
        else if (item is Map)
          ?(item['name'] ?? item['label'] ?? item['slug'])?.toString(),
    ];
  }
}

int? asInt(Object? value) => switch (value) {
  int() => value,
  num() => value.round(),
  String() => int.tryParse(value) ?? double.tryParse(value)?.round(),
  _ => null,
};

double? asDouble(Object? value) => switch (value) {
  num() => value.toDouble(),
  String() => double.tryParse(value),
  _ => null,
};

DateTime? asDate(Object? value) => switch (value) {
  String() => DateTime.tryParse(value)?.toLocal(),
  int() => DateTime.fromMillisecondsSinceEpoch(value).toLocal(),
  _ => null,
};

List<Json> asObjects(Object? value) => value is List
    ? [
        for (final item in value)
          if (item is Map) item.cast<String, dynamic>(),
      ]
    : const [];

/// A list response's items, whatever envelope the endpoint uses.
List<Json> listOf(Object? body, [List<String> keys = const []]) {
  if (body is List) return asObjects(body);
  if (body is! Map) return const [];
  final json = body.cast<String, dynamic>();
  for (final key in [...keys, 'data', 'items', 'results']) {
    final value = json[key];
    if (value is List) return asObjects(value);
  }
  return const [];
}

/// A single-object response, unwrapped from `{ "<key>": {...} }` when the
/// endpoint wraps it.
Json objectOf(Object? body, [List<String> keys = const []]) {
  if (body is! Map) return const {};
  final json = body.cast<String, dynamic>();
  for (final key in [...keys, 'data']) {
    final value = json[key];
    if (value is Map) return value.cast<String, dynamic>();
  }
  return json;
}
