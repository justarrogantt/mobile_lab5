import 'package:lab5/data/models/daily_forecast.dart';
import 'package:lab5/data/models/weather.dart';

class WeatherForecast {
  final Weather current;
  final List<DailyForecast> daily;

  const WeatherForecast({required this.current, required this.daily});
}
