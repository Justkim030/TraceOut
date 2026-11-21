import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:stay_nest/models/catalog.dart'; // We'll define this model next
import 'package:stay_nest/services/house_service.dart'; // Re-use HouseService

part 'catalog_event.dart';
part 'catalog_state.dart';

class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  final HouseService _houseService;

  CatalogBloc(HouseService houseRepository)
      : _houseService = houseRepository,

        super(CatalogInitial()) {





    on<LoadCatalog>(_onLoadCatalog);
  }

  Future<void> _onLoadCatalog(
    LoadCatalog event,
    Emitter<CatalogState> emit,
  ) async {
    emit(CatalogLoading());
    try {
      final catalog = await _houseService.fetchCatalog();
      emit(CatalogLoaded(catalog));
    } catch (e) {
      emit(CatalogError(e.toString()));
    }
  }
}