import 'package:lab5/data/models/city.dart';
import 'package:lab5/data/models/weather_forecast.dart';
import 'package:lab5/data/services/geocoding_api_client.dart';
import 'package:lab5/data/services/weather_api_client.dart';

class WeatherRepository {
  final GeocodingApiClient _geocodingApiClient;
  final WeatherApiClient _weatherApiClient;

  WeatherRepository(this._geocodingApiClient, this._weatherApiClient);

  Future<List<City>> searchCities(String query) {
    return _geocodingApiClient.searchCities(query);
  }

  Future<WeatherForecast> getForecast(City city) {
    return _weatherApiClient.fetchForecast(
      latitude: city.latitude,
      longitude: city.longitude,
    );
  }
}
