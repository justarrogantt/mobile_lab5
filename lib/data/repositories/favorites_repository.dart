import 'dart:convert';

import 'package:lab5/data/models/city.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesRepository {
  static const _key = 'favorite_cities';
  final SharedPreferencesAsync _preferences;

  FavoritesRepository([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  Future<List<City>> load() async {
    final savedCities = await _preferences.getStringList(_key) ?? [];
    return [
      for (final savedCity in savedCities)
        City.fromJson(jsonDecode(savedCity) as Map<String, dynamic>),
    ];
  }

  Future<void> save(List<City> cities) {
    return _preferences.setStringList(_key, [
      for (final city in cities) jsonEncode(city.toJson()),
    ]);
  }
}
