class Weather {
  final double temperature;
  final int weatherCode;
  final int humidity;
  final double windSpeed;
  final double? pressure;

  const Weather({
    required this.temperature,
    required this.weatherCode,
    required this.humidity,
    required this.windSpeed,
    this.pressure,
  });
}
