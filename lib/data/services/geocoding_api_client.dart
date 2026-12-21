import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:lab5/data/models/city.dart';

class GeocodingApiClient {
  final http.Client _client;

  GeocodingApiClient(this._client);

  Future<List<City>> searchCities(String query) async {
    final name = query.trim();
    if (name.isEmpty) return [];

    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': name,
      'count': '5',
      'language': 'ru',
      'format': 'json',
    });

    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Ошибка поиска города: HTTP ${response.statusCode}');
    }

    final json =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

    final results = json['results'] as List<dynamic>? ?? [];

    return results
        .map((item) => City.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
