import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:lab5/data/models/daily_forecast.dart';
import 'package:lab5/data/models/weather.dart';
import 'package:lab5/data/models/weather_forecast.dart';

class WeatherApiClient {
  final http.Client _client;

  WeatherApiClient(this._client);

  Future<WeatherForecast> fetchForecast({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current':
          'temperature_2m,weather_code,relative_humidity_2m,'
          'wind_speed_10m,surface_pressure',
      'daily': 'temperature_2m_min,temperature_2m_max,weather_code',
      'timezone': 'auto',
      'forecast_days': '3',
    });

    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Ошибка загрузки прогноза: HTTP ${response.statusCode}');
    }

    final json =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final current = json['current'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;

    final dates = daily['time'] as List<dynamic>;
    final minTemperatures = daily['temperature_2m_min'] as List<dynamic>;
    final maxTemperatures = daily['temperature_2m_max'] as List<dynamic>;
    final weatherCodes = daily['weather_code'] as List<dynamic>;

    if (dates.length < 3 ||
        minTemperatures.length != dates.length ||
        maxTemperatures.length != dates.length ||
        weatherCodes.length != dates.length) {
      throw const FormatException('Сервис вернул неполный прогноз');
    }

    return WeatherForecast(
      current: Weather(
        temperature: (current['temperature_2m'] as num).toDouble(),
        weatherCode: (current['weather_code'] as num).toInt(),
        humidity: (current['relative_humidity_2m'] as num).toInt(),
        windSpeed: (current['wind_speed_10m'] as num).toDouble(),
        pressure: (current['surface_pressure'] as num?)?.toDouble(),
      ),
      daily: [
        for (var i = 0; i < dates.length; i++)
          DailyForecast(
            date: DateTime.parse(dates[i] as String),
            minTemperature: (minTemperatures[i] as num).toDouble(),
            maxTemperature: (maxTemperatures[i] as num).toDouble(),
            weatherCode: (weatherCodes[i] as num).toInt(),
          ),
      ],
    );
  }
}
