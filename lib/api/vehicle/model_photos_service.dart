import 'vehicle_api_client.dart';

/// Photos libres de droits d'un MODÈLE (ex. « Peugeot 308 ») sur
/// Wikimedia Commons. Gratuit, sans clé. Sert de plan B quand aucune photo
/// du véhicule précis n'existe : l'écran l'indique clairement.
class ModelPhotosService {
  final VehicleApiClient _client;

  ModelPhotosService(this._client);

  static const _endpoint = 'https://commons.wikimedia.org/w/api.php';

  Future<List<String>> search(String query, {int limit = 8}) async {
    final uri = Uri.parse(_endpoint).replace(queryParameters: {
      'action': 'query',
      'format': 'json',
      'generator': 'search',
      'gsrnamespace': '6', // fichiers
      'gsrsearch': '$query filetype:bitmap',
      'gsrlimit': '$limit',
      'prop': 'imageinfo',
      'iiprop': 'url|mime',
      'iiurlwidth': '800',
    });
    final json = await _client.getJson(uri,
        headers: {'User-Agent': 'CarAudit365/1.0 (application mobile)'});
    final pages = (json is Map && json['query'] is Map)
        ? (json['query'] as Map)['pages']
        : null;
    if (pages is! Map) return const [];

    final entries = pages.values.whereType<Map>().toList()
      ..sort((a, b) =>
          ((a['index'] as num?) ?? 0).compareTo((b['index'] as num?) ?? 0));
    final urls = <String>[];
    for (final p in entries) {
      final info = p['imageinfo'];
      if (info is! List || info.isEmpty || info.first is! Map) continue;
      final i = info.first as Map;
      final mime = '${i['mime'] ?? ''}';
      if (!mime.startsWith('image/jpeg') && !mime.startsWith('image/png')) {
        continue;
      }
      final url = i['thumburl'] ?? i['url'];
      if (url is String && url.startsWith('https://')) urls.add(url);
    }
    return urls;
  }
}
