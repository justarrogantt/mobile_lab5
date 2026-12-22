import 'package:lab5/data/models/city.dart';
import 'package:lab5/data/models/weather_forecast.dart';

sealed class WeatherState {
  const WeatherState();
}

class WeatherInitial extends WeatherState {
  const WeatherInitial();
}

class WeatherLoading extends WeatherState {
  const WeatherLoading();
}

class WeatherCitiesFound extends WeatherState {
  final List<City> cities;

  const WeatherCitiesFound(this.cities);
}

class WeatherEmpty extends WeatherState {
  final String message;

  const WeatherEmpty(this.message);
}

class WeatherLoaded extends WeatherState {
  final City city;
  final WeatherForecast forecast;

  const WeatherLoaded(this.city, this.forecast);
}

class WeatherError extends WeatherState {
  final String message;

  const WeatherError(this.message);
}
