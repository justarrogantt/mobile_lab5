import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab5/data/models/city.dart';
import 'package:lab5/data/models/weather_forecast.dart';
import 'package:lab5/ui/weather/cubit/favorites_cubit.dart';
import 'package:lab5/ui/weather/cubit/weather_cubit.dart';
import 'package:lab5/ui/weather/cubit/weather_state.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final _cityController = TextEditingController();

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  void _search() {
    FocusScope.of(context).unfocus();
    context.read<WeatherCubit>().searchCities(_cityController.text);
  }

  void _selectCity(City city) {
    _cityController.text = city.name;
    FocusScope.of(context).unfocus();
    context.read<WeatherCubit>().loadForecast(city);
  }

  Future<void> _openFavorites() async {
    FocusScope.of(context).unfocus();
    final cubit = context.read<FavoritesCubit>();
    final city = await showModalBottomSheet<City>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) =>
          BlocProvider.value(value: cubit, child: const _FavoritesSheet()),
    );
    if (mounted && city != null) _selectCity(city);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Прогноз погоды'),
        actions: [
          IconButton(
            onPressed: _openFavorites,
            icon: const Icon(Icons.star_outline),
            tooltip: 'Избранные города',
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            TextField(
              controller: _cityController,
              textInputAction: TextInputAction.search,
              textCapitalization: TextCapitalization.words,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'Город',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: _search,
                  icon: const Icon(Icons.search),
                  tooltip: 'Найти город',
                ),
              ),
            ),
            const SizedBox(height: 16),
            BlocBuilder<WeatherCubit, WeatherState>(
              builder: (context, state) {
                final cubit = context.read<WeatherCubit>();
                return switch (state) {
                  WeatherInitial() => const Text('Введите название города.'),
                  WeatherLoading() => const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Загрузка',
                    ),
                  ),
                  WeatherEmpty(:final message) => Text(message),
                  WeatherCitiesFound(:final cities) => Column(
                    children: [
                      for (final city in cities)
                        ListTile(
                          title: Text(city.name),
                          subtitle: _cityRegion(city).isEmpty
                              ? null
                              : Text(_cityRegion(city)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _selectCity(city),
                        ),
                    ],
                  ),
                  WeatherLoaded(:final city, :final forecast) => _ForecastView(
                    city: city,
                    forecast: forecast,
                  ),
                  WeatherError(:final message) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(message),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: cubit.retry,
                        child: const Text('Повторить'),
                      ),
                    ],
                  ),
                };
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ForecastView extends StatelessWidget {
  final City city;
  final WeatherForecast forecast;

  const _ForecastView({required this.city, required this.forecast});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final weather = forecast.current;
    final (description, icon) = _weatherCondition(weather.weatherCode);
    final pressure = weather.pressure;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(city.name, style: theme.textTheme.titleLarge),
                    ),
                    _FavoriteButton(city: city),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(icon, size: 44),
                    Text(
                      '${weather.temperature.round()} °C',
                      style: theme.textTheme.displayLarge,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
                Text(
                  description,
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _WeatherMetric(
                          icon: Icons.water_drop_outlined,
                          label: 'Влажность',
                          value: '${weather.humidity}%',
                        ),
                        _WeatherMetric(
                          icon: Icons.air,
                          label: 'Ветер',
                          value: '${weather.windSpeed} км/ч',
                        ),
                        if (pressure != null)
                          _WeatherMetric(
                            icon: Icons.speed_outlined,
                            label: 'Давление',
                            value: '${pressure.round()} гПа',
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Прогноз на 3 дня', style: theme.textTheme.titleMedium),
        for (final day in forecast.daily)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(_weatherCondition(day.weatherCode).$2),
            title: Text(
              '${day.date.day}.${day.date.month.toString().padLeft(2, '0')}',
            ),
            subtitle: Text(
              '${_weatherCondition(day.weatherCode).$1} · '
              '${day.minTemperature.round()}…${day.maxTemperature.round()} °C',
            ),
          ),
      ],
    );
  }
}

class _WeatherMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _WeatherMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          Text(
            value,
            style: theme.textTheme.labelLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  final City city;

  const _FavoriteButton({required this.city});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FavoritesCubit, FavoritesState>(
      listenWhen: (_, state) => state.error != null && state.cities != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(state.error!)));
      },
      builder: (context, state) {
        final saved = state.contains(city);
        return IconButton(
          onPressed: state.busy || state.cities == null
              ? null
              : () => context.read<FavoritesCubit>().toggle(city),
          icon: Icon(saved ? Icons.star : Icons.star_border),
          tooltip: saved ? 'Убрать из избранного' : 'Добавить в избранное',
        );
      },
    );
  }
}

class _FavoritesSheet extends StatelessWidget {
  const _FavoritesSheet();

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.7,
      child: SafeArea(
        top: false,
        child: BlocBuilder<FavoritesCubit, FavoritesState>(
          builder: (context, state) {
            final cubit = context.read<FavoritesCubit>();
            final cities = state.cities;
            final error = state.error;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Text(
                  'Избранные города',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (state.busy) const LinearProgressIndicator(),
                if (error != null) Text(error),
                if (error != null && cities == null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: cubit.load,
                      child: const Text('Повторить'),
                    ),
                  ),
                if (cities != null && cities.isEmpty)
                  const Text(
                    'Чтобы сохранить город, нажмите на звезду в прогнозе.',
                  ),
                if (cities != null)
                  for (final city in cities)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(city.name),
                      subtitle: _cityRegion(city).isEmpty
                          ? null
                          : Text(_cityRegion(city)),
                      onTap: () => Navigator.pop(context, city),
                      trailing: IconButton(
                        onPressed: state.busy ? null : () => cubit.toggle(city),
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Удалить город ${city.name}',
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

String _cityRegion(City city) {
  final region = city.country == 'Россия' && city.admin1 == 'Челябинская'
      ? 'Челябинская область'
      : city.admin1;
  return [
    if (region.isNotEmpty) region,
    if (city.country.isNotEmpty) city.country,
  ].join(', ');
}

(String, IconData) _weatherCondition(int code) => switch (code) {
  0 => ('Ясно', Icons.wb_sunny_outlined),
  1 || 2 => ('Переменная облачность', Icons.wb_cloudy_outlined),
  3 => ('Пасмурно', Icons.cloud_outlined),
  45 || 48 => ('Туман', Icons.foggy),
  51 || 53 || 55 || 56 || 57 => ('Морось', Icons.grain),
  61 || 63 || 65 || 66 || 67 || 80 || 81 || 82 => ('Дождь', Icons.umbrella),
  71 || 73 || 75 || 77 || 85 || 86 => ('Снег', Icons.ac_unit),
  95 || 96 || 99 => ('Гроза', Icons.thunderstorm_outlined),
  _ => ('Нет описания погоды', Icons.cloud_outlined),
};
