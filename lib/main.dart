import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:lab5/data/repositories/favorites_repository.dart';
import 'package:lab5/data/repositories/weather_repository.dart';
import 'package:lab5/data/services/geocoding_api_client.dart';
import 'package:lab5/data/services/weather_api_client.dart';
import 'package:lab5/ui/weather/cubit/favorites_cubit.dart';
import 'package:lab5/ui/weather/cubit/weather_cubit.dart';
import 'package:lab5/ui/weather/weather_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  final FavoritesRepository? favoritesRepository;

  const MyApp({super.key, this.favoritesRepository});

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(seedColor: Colors.deepPurple);

    return MaterialApp(
      title: 'Прогноз погоды',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colors,
        appBarTheme: AppBarThemeData(
          backgroundColor: colors.surfaceContainer,
          foregroundColor: colors.onSurface,
        ),
      ),
      home: RepositoryProvider<http.Client>(
        create: (_) => http.Client(),
        dispose: (client) => client.close(),
        child: BlocProvider(
          create: (context) {
            final client = context.read<http.Client>();
            return WeatherCubit(
              WeatherRepository(
                GeocodingApiClient(client),
                WeatherApiClient(client),
              ),
            );
          },
          child: BlocProvider(
            create: (_) =>
                FavoritesCubit(favoritesRepository ?? FavoritesRepository())
                  ..load(),
            child: const WeatherScreen(),
          ),
        ),
      ),
    );
  }
}
