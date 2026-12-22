import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab5/data/models/city.dart';
import 'package:lab5/data/repositories/weather_repository.dart';
import 'package:lab5/ui/weather/cubit/weather_state.dart';

class WeatherCubit extends Cubit<WeatherState> {
  final WeatherRepository _repository;
  Future<void> Function()? _retry;
  int _requestId = 0;

  WeatherCubit(this._repository) : super(const WeatherInitial());

  Future<void> searchCities(String query) async {
    final name = query.trim();
    if (name.isEmpty) {
      _requestId++;
      _retry = null;
      emit(const WeatherEmpty('Введите название города.'));
      return;
    }

    await _load(() async {
      final cities = await _repository.searchCities(name);
      if (cities.isEmpty) {
        return const WeatherEmpty('Город не найден.');
      }
      return WeatherCitiesFound(cities);
    }, 'Не удалось найти город. Проверьте подключение к интернету.');
  }

  Future<void> loadForecast(City city) {
    return _load(
      () async => WeatherLoaded(city, await _repository.getForecast(city)),
      'Не удалось загрузить прогноз. Проверьте подключение к интернету.',
    );
  }

  Future<void> retry() async {
    if (state is WeatherError) {
      await _retry?.call();
    }
  }

  Future<void> _load(
    Future<WeatherState> Function() request,
    String errorMessage,
  ) async {
    final requestId = ++_requestId;
    _retry = () => _load(request, errorMessage);
    emit(const WeatherLoading());

    WeatherState result;
    try {
      result = await request();
    } on TimeoutException {
      result = const WeatherError(
        'Сервис долго не отвечает. Попробуйте ещё раз.',
      );
    } catch (_) {
      result = WeatherError(errorMessage);
    }

    if (!isClosed && requestId == _requestId) {
      emit(result);
    }
  }
}
