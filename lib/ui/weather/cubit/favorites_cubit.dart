import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab5/data/models/city.dart';
import 'package:lab5/data/repositories/favorites_repository.dart';

class FavoritesState {
  final List<City>? cities;
  final bool busy;
  final String? error;

  const FavoritesState({this.cities, this.busy = false, this.error});

  bool contains(City city) {
    return cities?.any((savedCity) => _sameLocation(savedCity, city)) ?? false;
  }
}

class FavoritesCubit extends Cubit<FavoritesState> {
  final FavoritesRepository _repository;

  FavoritesCubit(this._repository) : super(const FavoritesState());

  Future<void> load() async {
    if (state.busy || state.cities != null) return;
    emit(const FavoritesState(busy: true));

    try {
      final cities = await _repository.load();
      if (!isClosed) emit(FavoritesState(cities: List.unmodifiable(cities)));
    } catch (_) {
      if (!isClosed) {
        emit(const FavoritesState(error: 'Не удалось открыть избранное.'));
      }
    }
  }

  Future<void> toggle(City city) async {
    final cities = state.cities;
    if (cities == null || state.busy) return;

    final updated = state.contains(city)
        ? cities.where((savedCity) => !_sameLocation(savedCity, city)).toList()
        : [...cities, city];

    emit(FavoritesState(cities: cities, busy: true));
    try {
      await _repository.save(updated);
      if (!isClosed) emit(FavoritesState(cities: List.unmodifiable(updated)));
    } catch (_) {
      if (!isClosed) {
        emit(
          FavoritesState(
            cities: cities,
            error: 'Не удалось сохранить изменения.',
          ),
        );
      }
    }
  }
}

bool _sameLocation(City first, City second) {
  return first.latitude == second.latitude &&
      first.longitude == second.longitude;
}
