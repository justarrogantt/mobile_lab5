import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lab5/data/repositories/favorites_repository.dart';
import 'package:lab5/data/repositories/weather_repository.dart';
import 'package:lab5/data/services/geocoding_api_client.dart';
import 'package:lab5/data/services/weather_api_client.dart';
import 'package:lab5/main.dart';
import 'package:lab5/ui/weather/cubit/favorites_cubit.dart';
import 'package:lab5/ui/weather/cubit/weather_cubit.dart';
import 'package:lab5/ui/weather/weather_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Приложение открывает экран погоды', (tester) async {
    await tester.pumpWidget(
      MyApp(favoritesRepository: FavoritesRepository(_MemoryPreferences())),
    );

    expect(find.text('Прогноз погоды'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('Показывает подсказку и пустой результат поиска', (tester) async {
    final client = MockClient((_) async => http.Response('{}', 200));
    await _openWeather(tester, client);

    await _search(tester, ' ');
    expect(find.text('Введите название города.'), findsOneWidget);

    await _search(tester, 'Несуществующий город');
    expect(find.text('Город не найден.'), findsOneWidget);
  });

  testWidgets('Загружает прогноз после повтора запроса', (tester) async {
    tester.view.physicalSize = const Size(320, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final firstForecast = Completer<http.Response>();
    var forecastRequests = 0;
    final client = MockClient((request) async {
      if (request.url.path == '/v1/search') {
        return _cityResponse();
      }
      if (++forecastRequests == 1) {
        return firstForecast.future;
      }
      return _forecastResponse(pressure: 1021);
    });
    await _openWeather(tester, client);
    await _search(tester, 'Троицк');
    expect(find.text('Челябинская область, Россия'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Троицк'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    firstForecast.complete(http.Response('', 500));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(forecastRequests, 2);
    expect(find.text('-7 °C'), findsOneWidget);
    expect(find.text('Влажность'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('Ветер'), findsOneWidget);
    expect(find.text('12.5 км/ч'), findsOneWidget);
    expect(find.text('Давление'), findsOneWidget);
    expect(find.text('1021 гПа'), findsOneWidget);
    expect(find.text('Прогноз на 3 дня'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('24.12'),
      120,
      scrollable: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    expect(find.text('24.12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Сохраняет, открывает и удаляет избранный город', (tester) async {
    final preferences = _MemoryPreferences();
    await _openWeather(
      tester,
      MockClient((request) async {
        return request.url.path == '/v1/search'
            ? _cityResponse()
            : _forecastResponse();
      }),
      preferences: preferences,
    );
    await _search(tester, 'Троицк');
    await tester.tap(find.widgetWithText(ListTile, 'Троицк'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Добавить в избранное'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Убрать из избранного'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await _openWeather(
      tester,
      MockClient((request) async {
        expect(request.url.path, '/v1/forecast');
        expect(request.url.queryParameters['latitude'], '54.08');
        expect(request.url.queryParameters['longitude'], '61.56');
        return _forecastResponse();
      }),
      preferences: preferences,
    );

    await tester.tap(find.byTooltip('Избранные города'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Троицк'));
    await tester.pumpAndSettle();
    expect(find.text('-7 °C'), findsOneWidget);
    expect(find.text('Давление'), findsNothing);
    expect(find.byTooltip('Убрать из избранного'), findsOneWidget);

    await tester.tap(find.byTooltip('Избранные города'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Удалить город Троицк'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Троицк'), findsNothing);
    expect(await FavoritesRepository(preferences).load(), isEmpty);
  });
}

Future<void> _openWeather(
  WidgetTester tester,
  http.Client client, {
  SharedPreferencesAsync? preferences,
}) async {
  addTearDown(client.close);
  await tester.pumpWidget(
    MaterialApp(
      home: BlocProvider(
        create: (_) => WeatherCubit(
          WeatherRepository(
            GeocodingApiClient(client),
            WeatherApiClient(client),
          ),
        ),
        child: BlocProvider(
          create: (_) => FavoritesCubit(
            FavoritesRepository(preferences ?? _MemoryPreferences()),
          )..load(),
          child: const WeatherScreen(),
        ),
      ),
    ),
  );
}

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.tap(find.byTooltip('Найти город'));
  await tester.pumpAndSettle();
}

http.Response _jsonResponse(Map<String, Object> data) {
  return http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
}

http.Response _cityResponse() => _jsonResponse({
  'results': [
    {
      'name': 'Троицк',
      'latitude': 54.08,
      'longitude': 61.56,
      'country': 'Россия',
      'admin1': 'Челябинская',
    },
  ],
});

http.Response _forecastResponse({int? pressure}) => _jsonResponse({
  'current': {
    'temperature_2m': -7,
    'weather_code': 73,
    'relative_humidity_2m': 80,
    'wind_speed_10m': 12.5,
    'surface_pressure': ?pressure,
  },
  'daily': {
    'time': ['2026-12-22', '2026-12-23', '2026-12-24'],
    'temperature_2m_min': [-9, -12, -14],
    'temperature_2m_max': [-2, -3, -7],
    'weather_code': [73, 3, 0],
  },
});

class _MemoryPreferences extends Fake implements SharedPreferencesAsync {
  final _data = <String, List<String>>{};

  @override
  Future<List<String>?> getStringList(String key) async => _data[key];

  @override
  Future<void> setStringList(String key, List<String> value) async {
    _data[key] = List.of(value);
  }
}
