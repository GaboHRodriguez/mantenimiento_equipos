import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/database/database.dart';
import '../../../../core/services/api_service.dart';

// Events
abstract class EquiposEvent extends Equatable {
  const EquiposEvent();

  @override
  List<Object?> get props => [];
}

class EquiposLoadRequested extends EquiposEvent {
  const EquiposLoadRequested();
}

class EquiposFilterChanged extends EquiposEvent {
  final String? searchQuery;
  final int? estadoFilter;
  final int? tipoFilter;

  const EquiposFilterChanged({
    this.searchQuery,
    this.estadoFilter,
    this.tipoFilter,
  });

  @override
  List<Object?> get props => [searchQuery, estadoFilter, tipoFilter];
}

class EquipoCreateRequested extends EquiposEvent {
  final Map<String, dynamic> equipoData;

  const EquipoCreateRequested(this.equipoData);

  @override
  List<Object?> get props => [equipoData];
}

class EquipoUpdateRequested extends EquiposEvent {
  final int equipoId;
  final Map<String, dynamic> equipoData;

  const EquipoUpdateRequested(this.equipoId, this.equipoData);

  @override
  List<Object?> get props => [equipoId, equipoData];
}

class EquipoDeleteRequested extends EquiposEvent {
  final int equipoId;

  const EquipoDeleteRequested(this.equipoId);

  @override
  List<Object?> get props => [equipoId];
}

class EquipoEstadoChanged extends EquiposEvent {
  final int equipoId;
  final int nuevoEstado;

  const EquipoEstadoChanged(this.equipoId, this.nuevoEstado);

  @override
  List<Object?> get props => [equipoId, nuevoEstado];
}

class EquiposSyncRequested extends EquiposEvent {
  const EquiposSyncRequested();
}

// States
abstract class EquiposState extends Equatable {
  const EquiposState();

  @override
  List<Object?> get props => [];
}

class EquiposInitial extends EquiposState {}

class EquiposLoading extends EquiposState {}

class EquiposLoaded extends EquiposState {
  final List<EquipoEntity> equipos;
  final List<EquipoEntity> filteredEquipos;
  final String? searchQuery;
  final int? estadoFilter;
  final int? tipoFilter;

  const EquiposLoaded({
    required this.equipos,
    required this.filteredEquipos,
    this.searchQuery,
    this.estadoFilter,
    this.tipoFilter,
  });

  @override
  List<Object?> get props => [
    equipos,
    filteredEquipos,
    searchQuery,
    estadoFilter,
    tipoFilter,
  ];

  EquiposLoaded copyWith({
    List<EquipoEntity>? equipos,
    List<EquipoEntity>? filteredEquipos,
    String? searchQuery,
    int? estadoFilter,
    int? tipoFilter,
  }) {
    return EquiposLoaded(
      equipos: equipos ?? this.equipos,
      filteredEquipos: filteredEquipos ?? this.filteredEquipos,
      searchQuery: searchQuery ?? this.searchQuery,
      estadoFilter: estadoFilter ?? this.estadoFilter,
      tipoFilter: tipoFilter ?? this.tipoFilter,
    );
  }
}

class EquiposError extends EquiposState {
  final String message;

  const EquiposError(this.message);

  @override
  List<Object?> get props => [message];
}

class EquipoOperationSuccess extends EquiposState {
  final String message;

  const EquipoOperationSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

// BLoC
class EquiposBloc extends Bloc<EquiposEvent, EquiposState> {
  final ApiService apiService;
  final AppDatabase database;

  EquiposBloc({required this.apiService, required this.database})
    : super(EquiposInitial()) {
    on<EquiposLoadRequested>(_onEquiposLoadRequested);
    on<EquiposFilterChanged>(_onEquiposFilterChanged);
    on<EquipoCreateRequested>(_onEquipoCreateRequested);
    on<EquipoUpdateRequested>(_onEquipoUpdateRequested);
    on<EquipoDeleteRequested>(_onEquipoDeleteRequested);
    on<EquipoEstadoChanged>(_onEquipoEstadoChanged);
    on<EquiposSyncRequested>(_onEquiposSyncRequested);
  }

  Future<void> _onEquiposLoadRequested(
    EquiposLoadRequested event,
    Emitter<EquiposState> emit,
  ) async {
    try {
      emit(EquiposLoading());

      // Cargar desde base de datos local
      final equipos = await database.getAllEquipos();

      emit(EquiposLoaded(equipos: equipos, filteredEquipos: equipos));

      // Intentar sincronizar con el servidor en background
      _syncWithServer();
    } catch (e) {
      emit(EquiposError('Error cargando equipos: ${e.toString()}'));
    }
  }

  Future<void> _onEquiposFilterChanged(
    EquiposFilterChanged event,
    Emitter<EquiposState> emit,
  ) async {
    final currentState = state;
    if (currentState is! EquiposLoaded) return;

    final filteredEquipos = _applyFilters(
      currentState.equipos,
      searchQuery: event.searchQuery,
      estadoFilter: event.estadoFilter,
      tipoFilter: event.tipoFilter,
    );

    emit(
      currentState.copyWith(
        filteredEquipos: filteredEquipos,
        searchQuery: event.searchQuery,
        estadoFilter: event.estadoFilter,
        tipoFilter: event.tipoFilter,
      ),
    );
  }

  Future<void> _onEquipoCreateRequested(
    EquipoCreateRequested event,
    Emitter<EquiposState> emit,
  ) async {
    try {
      final currentState = state;
      if (currentState is EquiposLoaded) {
        emit(EquiposLoading());
      }

      // Crear en base de datos local
      final equipo = EquiposCompanion.insert(
        codigo: event.equipoData['codigo'] ?? '',
        estado: event.equipoData['estado'] ?? 1,
        marca: event.equipoData['marca'] ?? 1,
        anio: event.equipoData['anio'] ?? DateTime.now().year,
        dominio: event.equipoData['dominio'],
        fechaCompra: event.equipoData['fechaCompra'],
        nchasis: event.equipoData['nchasis'],
        nmotor: event.equipoData['nmotor'],
        valCompra: event.equipoData['valCompra'],
        seguro: event.equipoData['seguro'],
        vtoSeguro: event.equipoData['vtoSeguro'],
        origen: event.equipoData['origen'],
      );

      await database.insertEquipo(equipo);

      // Intentar crear en servidor
      try {
        await apiService.createEquipo(event.equipoData);
      } catch (apiError) {
        // Si falla la sincronización con servidor, continuar con datos locales
        print('Error sincronizando con servidor: $apiError');
      }

      // Recargar equipos
      final equipos = await database.getAllEquipos();
      emit(EquiposLoaded(equipos: equipos, filteredEquipos: equipos));

      emit(const EquipoOperationSuccess('Equipo creado exitosamente'));
    } catch (e) {
      emit(EquiposError('Error creando equipo: ${e.toString()}'));
    }
  }

  Future<void> _onEquipoUpdateRequested(
    EquipoUpdateRequested event,
    Emitter<EquiposState> emit,
  ) async {
    try {
      final currentState = state;
      if (currentState is EquiposLoaded) {
        emit(EquiposLoading());
      }

      // Actualizar en base de datos local
      final equipo = EquiposCompanion(
        id: Value(event.equipoId),
        codigo: Value(event.equipoData['codigo'] ?? ''),
        estado: Value(event.equipoData['estado'] ?? 1),
        marca: Value(event.equipoData['marca'] ?? 1),
        anio: Value(event.equipoData['anio'] ?? DateTime.now().year),
        dominio: Value(event.equipoData['dominio']),
        fechaCompra: Value(event.equipoData['fechaCompra']),
        nchasis: Value(event.equipoData['nchasis']),
        nmotor: Value(event.equipoData['nmotor']),
        valCompra: Value(event.equipoData['valCompra']),
        seguro: Value(event.equipoData['seguro']),
        vtoSeguro: Value(event.equipoData['vtoSeguro']),
        origen: Value(event.equipoData['origen']),
      );

      await database.updateEquipo(equipo);

      // Intentar actualizar en servidor
      try {
        await apiService.updateEquipo(event.equipoId, event.equipoData);
      } catch (apiError) {
        print('Error sincronizando con servidor: $apiError');
      }

      // Recargar equipos
      final equipos = await database.getAllEquipos();
      emit(EquiposLoaded(equipos: equipos, filteredEquipos: equipos));

      emit(const EquipoOperationSuccess('Equipo actualizado exitosamente'));
    } catch (e) {
      emit(EquiposError('Error actualizando equipo: ${e.toString()}'));
    }
  }

  Future<void> _onEquipoDeleteRequested(
    EquipoDeleteRequested event,
    Emitter<EquiposState> emit,
  ) async {
    try {
      final currentState = state;
      if (currentState is EquiposLoaded) {
        emit(EquiposLoading());
      }

      // Verificar si el equipo tiene mantenimientos asociados
      final mantenimientos = await database.getMantenimientosByEquipo(
        event.equipoId,
      );
      if (mantenimientos.isNotEmpty) {
        emit(
          const EquiposError(
            'No se puede eliminar el equipo: tiene mantenimientos asociados',
          ),
        );
        return;
      }

      // Eliminar de base de datos local
      await database.deleteEquipo(event.equipoId);

      // Intentar eliminar del servidor
      try {
        await apiService.deleteEquipo(event.equipoId);
      } catch (apiError) {
        print('Error sincronizando con servidor: $apiError');
      }

      // Recargar equipos
      final equipos = await database.getAllEquipos();
      emit(EquiposLoaded(equipos: equipos, filteredEquipos: equipos));

      emit(const EquipoOperationSuccess('Equipo eliminado exitosamente'));
    } catch (e) {
      emit(EquiposError('Error eliminando equipo: ${e.toString()}'));
    }
  }

  Future<void> _onEquipoEstadoChanged(
    EquipoEstadoChanged event,
    Emitter<EquiposState> emit,
  ) async {
    try {
      // Actualizar estado del equipo
      final equipo = EquiposCompanion(
        id: Value(event.equipoId),
        estado: Value(event.nuevoEstado),
      );

      await database.updateEquipo(equipo);

      // Intentar actualizar en servidor
      try {
        await apiService.updateEquipo(event.equipoId, {
          'estado': event.nuevoEstado,
        });
      } catch (apiError) {
        print('Error sincronizando con servidor: $apiError');
      }

      // Recargar equipos si está en estado cargado
      final currentState = state;
      if (currentState is EquiposLoaded) {
        final equipos = await database.getAllEquipos();
        final filteredEquipos = _applyFilters(
          equipos,
          searchQuery: currentState.searchQuery,
          estadoFilter: currentState.estadoFilter,
          tipoFilter: currentState.tipoFilter,
        );

        emit(
          currentState.copyWith(
            equipos: equipos,
            filteredEquipos: filteredEquipos,
          ),
        );
      }

      emit(const EquipoOperationSuccess('Estado actualizado exitosamente'));
    } catch (e) {
      emit(EquiposError('Error actualizando estado: ${e.toString()}'));
    }
  }

  Future<void> _onEquiposSyncRequested(
    EquiposSyncRequested event,
    Emitter<EquiposState> emit,
  ) async {
    try {
      await _syncWithServer();

      // Recargar equipos después de sincronizar
      final equipos = await database.getAllEquipos();
      emit(EquiposLoaded(equipos: equipos, filteredEquipos: equipos));

      emit(const EquipoOperationSuccess('Sincronización completada'));
    } catch (e) {
      emit(EquiposError('Error en sincronización: ${e.toString()}'));
    }
  }

  List<EquipoEntity> _applyFilters(
    List<EquipoEntity> equipos, {
    String? searchQuery,
    int? estadoFilter,
    int? tipoFilter,
  }) {
    var filtered = equipos;

    // Filtrar por búsqueda
    if (searchQuery != null && searchQuery.isNotEmpty) {
      filtered = filtered.where((equipo) {
        return equipo.codigo.toLowerCase().contains(
              searchQuery.toLowerCase(),
            ) ||
            (equipo.dominio?.toLowerCase().contains(
                  searchQuery.toLowerCase(),
                ) ??
                false);
      }).toList();
    }

    // Filtrar por estado
    if (estadoFilter != null) {
      filtered = filtered
          .where((equipo) => equipo.estado == estadoFilter)
          .toList();
    }

    // Filtrar por tipo (requiere join con marcas)
    if (tipoFilter != null) {
      // TODO: Implementar filtro por tipo de equipo
    }

    return filtered;
  }

  Future<void> _syncWithServer() async {
    try {
      // Obtener equipos del servidor
      final serverEquipos = await apiService.getEquipos();

      // Actualizar base de datos local con datos del servidor
      for (final equipoData in serverEquipos) {
        final existingEquipo = await database.getEquipoById(equipoData['id']);

        if (existingEquipo == null) {
          // Insertar nuevo equipo
          final equipo = EquiposCompanion.insert(
            codigo: equipoData['codigo'] ?? '',
            estado: equipoData['estado'] ?? 1,
            marca: equipoData['marca'] ?? 1,
            anio: equipoData['anio'] ?? DateTime.now().year,
            dominio: equipoData['dominio'],
            fechaCompra: equipoData['fechaCompra'] != null
                ? DateTime.parse(equipoData['fechaCompra'])
                : null,
            nchasis: equipoData['nchasis'],
            nmotor: equipoData['nmotor'],
            valCompra: equipoData['valCompra']?.toDouble(),
            seguro: equipoData['seguro'],
            vtoSeguro: equipoData['vtoSeguro'] != null
                ? DateTime.parse(equipoData['vtoSeguro'])
                : null,
            origen: equipoData['origen'],
          );

          await database.insertEquipo(equipo);
        } else {
          // Actualizar equipo existente
          final equipo = EquiposCompanion(
            id: Value(equipoData['id']),
            codigo: Value(equipoData['codigo'] ?? ''),
            estado: Value(equipoData['estado'] ?? 1),
            marca: Value(equipoData['marca'] ?? 1),
            anio: Value(equipoData['anio'] ?? DateTime.now().year),
            dominio: Value(equipoData['dominio']),
            fechaCompra: Value(
              equipoData['fechaCompra'] != null
                  ? DateTime.parse(equipoData['fechaCompra'])
                  : null,
            ),
            nchasis: Value(equipoData['nchasis']),
            nmotor: Value(equipoData['nmotor']),
            valCompra: Value(equipoData['valCompra']?.toDouble()),
            seguro: Value(equipoData['seguro']),
            vtoSeguro: Value(
              equipoData['vtoSeguro'] != null
                  ? DateTime.parse(equipoData['vtoSeguro'])
                  : null,
            ),
            origen: Value(equipoData['origen']),
          );

          await database.updateEquipo(equipo);
        }
      }
    } catch (e) {
      // Error de sincronización - continuar con datos locales
      print('Error en sincronización: $e');
      rethrow;
    }
  }

  // Métodos de utilidad
  Future<EquipoEntity?> getEquipoById(int id) async {
    return await database.getEquipoById(id);
  }

  Future<List<EquipoEntity>> getEquiposByEstado(int estado) async {
    return await database.getEquiposByEstado(estado);
  }

  List<EquipoEntity> get equiposOperativos {
    final currentState = state;
    if (currentState is EquiposLoaded) {
      return currentState.equipos.where((e) => e.estado == 1).toList();
    }
    return [];
  }

  List<EquipoEntity> get equiposEnMantenimiento {
    final currentState = state;
    if (currentState is EquiposLoaded) {
      return currentState.equipos.where((e) => e.estado == 2).toList();
    }
    return [];
  }

  List<EquipoEntity> get equiposFueraServicio {
    final currentState = state;
    if (currentState is EquiposLoaded) {
      return currentState.equipos.where((e) => e.estado == 0).toList();
    }
    return [];
  }
}
