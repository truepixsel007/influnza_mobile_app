import '../core/network/api_client.dart';
import '../core/network/json.dart';
import '../models/catalog.dart';
import '../models/support.dart';

/// Public lists the forms and filters need. Loaded once and kept, since
/// admins rarely change them.
class CatalogService {
  CatalogService(this._api);

  final ApiClient _api;
  Catalog? _catalog;
  Future<Catalog>? _loading;

  /// The catalog from the last successful load, or empty.
  Catalog get cached => _catalog ?? Catalog.empty;

  Future<Catalog> catalog({bool refresh = false}) {
    if (!refresh && _catalog != null) return Future.value(_catalog);
    return _loading ??= _api
        .get('/catalog', auth: false)
        .then((body) => _catalog = Catalog.fromJson(objectOf(body)))
        .whenComplete(() => _loading = null);
  }

  /// Cities that have listed creators, most creators first.
  Future<List<String>> cities() async {
    final body = await _api.get('/discovery/filters', auth: false);
    final json = objectOf(body);
    final cities = json.pick(['cities']);
    if (cities is! List) return const [];
    return [
      for (final city in cities)
        if (city is String)
          city
        else if (city is Map)
          '${city['city'] ?? city['name'] ?? city['value']}',
    ];
  }

  Future<ContactInfo> contact() async =>
      ContactInfo.fromJson(await _api.get('/contact', auth: false));

  Future<void> sendContactMessage({
    required String name,
    required String email,
    required String topic,
    required String message,
  }) => _api.post('/contact', auth: false, body: {
    'name': name,
    'email': email,
    'topic': topic,
    'message': message,
  });
}
