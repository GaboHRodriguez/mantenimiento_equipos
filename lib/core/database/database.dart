import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

// Tablas
@DataClassName('EquipoEntity')
class Equipos extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get codigo => text().withLength(min: 1, max: 50)();
  TextColumn get dominio => text().nullable()();
  IntColumn get estado => integer()();
  DateTimeColumn get fechaCompra => dateTime().nullable()();
  IntColumn get marca => integer()();
  TextColumn get nchasis => text().nullable()();
  TextColumn get nmotor => text().nullable()();
  IntColumn get anio => integer()();
  RealColumn get valCompra => real().nullable()();
  TextColumn get seguro => text().nullable()();
  DateTimeColumn get vtoSeguro => dateTime().nullable()();
  IntColumn get origen => integer().nullable()();
}

@DataClassName('MarcaEntity')
class Marcas extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get marca => text().withLength(min: 1, max: 50)();
  TextColumn get modelo => text().withLength(min: 1, max: 50)();
  IntColumn get tipoEquipo => integer()();
  IntColumn get potencia => integer()();
  IntColumn get capacidad => integer()();
  IntColumn get traccion => integer().nullable()();
}

@DataClassName('MantenimientoEntity')
class Mantenimientos extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get idEquipo => integer().named('id_equipo')();
  IntColumn get idPrioridad => integer().named('id_prioridad')();
  IntColumn get tipoMantenimiento => integer().named('tipo_mantenimiento')();
  TextColumn get detalle => text().nullable()();
  DateTimeColumn get fechaIngreso => dateTime().nullable()();
  TextColumn get frecuencia => text().withLength(min: 1, max: 25)();
  IntColumn get estadoMant => integer().named('estado_mant')();
  DateTimeColumn get fechaProgramada => dateTime().nullable()();
  IntColumn get tecnicoAsignado => integer().nullable()();
  DateTimeColumn get fechaFinalizacion => dateTime().nullable()();
}

@DataClassName('PersonalEntity')
class Personal extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nombre => text().withLength(min: 1, max: 50)();
  TextColumn get apellido => text().withLength(min: 1, max: 50)();
  TextColumn get legajo => text().withLength(min: 1, max: 50)();
  TextColumn get cargo => text().withLength(min: 1, max: 50)();
  TextColumn get correo => text().nullable()();
  TextColumn get telefono => text().nullable()();
  IntColumn get permisos => integer()();
  TextColumn get usuario => text().withLength(min: 1, max: 50)();
  TextColumn get pass => text().withLength(min: 1, max: 255)();
  BoolColumn get activo => boolean().withDefault(const Constant(true))();
}

@DataClassName('TipoEquipoEntity')
class TipoEquipos extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get tipo => text().withLength(min: 1, max: 50)();
}

@DataClassName('EstadoEntity')
class Estados extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nombre => text().withLength(min: 1, max: 255)();
}

@DataClassName('PrioridadEntity')
class Prioridades extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nombre => text().withLength(min: 1, max: 20)();
}

@DataClassName('TipoMantenimientoEntity')
class TipoMantenimientos extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nombre => text().withLength(min: 1, max: 25)();
}

@DataClassName('EstadoMantenimientoEntity')
class EstadoMantenimientos extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get estado => text().withLength(min: 1, max: 15)();
}

@DataClassName('ParteEntity')
class ParteDiario extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get equipo => integer()();
  DateTimeColumn get fecha => dateTime()();
  IntColumn get horometroInicial => integer()();
  IntColumn get horometroFinal => integer()();
  IntColumn get ltsCombustible => integer()();
  IntColumn get obra => integer()();
  IntColumn get operario => integer()();
  TextColumn get trabajosRealizados => text()();
  TextColumn get observaciones => text().nullable()();
}

// Database
@DriftDatabase(
  tables: [
    Equipos,
    Marcas,
    Mantenimientos,
    Personal,
    TipoEquipos,
    Estados,
    Prioridades,
    TipoMantenimientos,
    EstadoMantenimientos,
    ParteDiario,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'mantenimiento_db');
  }

  // Queries para equipos
  Future<List<EquipoEntity>> getAllEquipos() => select(equipos).get();

  Future<EquipoEntity?> getEquipoById(int id) =>
      (select(equipos)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<EquipoEntity>> getEquiposByEstado(int estadoId) =>
      (select(equipos)..where((t) => t.estado.equals(estadoId))).get();

  // Queries para mantenimientos
  Future<List<MantenimientoEntity>> getAllMantenimientos() =>
      select(mantenimientos).get();

  Future<List<MantenimientoEntity>> getMantenimientosByEquipo(int equipoId) =>
      (select(mantenimientos)..where((t) => t.idEquipo.equals(equipoId))).get();

  Future<List<MantenimientoEntity>> getMantenimientosPendientes() =>
      (select(mantenimientos)..where((t) => t.estadoMant.equals(1))).get();

  Future<List<MantenimientoEntity>> getMantenimientosProgramados() =>
      (select(mantenimientos)..where((t) => t.estadoMant.equals(2))).get();

  // Queries para personal
  Future<List<PersonalEntity>> getAllPersonal() =>
      (select(personal)..where((t) => t.activo.equals(true))).get();

  Future<PersonalEntity?> getPersonalById(int id) =>
      (select(personal)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<PersonalEntity?> loginUser(String usuario, String password) =>
      (select(personal)
            ..where((t) => t.usuario.equals(usuario) & t.pass.equals(password)))
          .getSingleOrNull();

  // CRUD Operations
  Future<int> insertEquipo(EquiposCompanion equipo) =>
      into(equipos).insert(equipo);

  Future<bool> updateEquipo(EquiposCompanion equipo) =>
      update(equipos).replace(equipo);

  Future<int> deleteEquipo(int id) =>
      (delete(equipos)..where((t) => t.id.equals(id))).go();

  Future<int> insertMantenimiento(MantenimientosCompanion mantenimiento) =>
      into(mantenimientos).insert(mantenimiento);

  Future<bool> updateMantenimiento(MantenimientosCompanion mantenimiento) =>
      update(mantenimientos).replace(mantenimiento);

  Future<int> insertPersonal(PersonalCompanion person) =>
      into(personal).insert(person);

  Future<bool> updatePersonal(PersonalCompanion person) =>
      update(personal).replace(person);

  // Reportes y estadísticas
  Future<List<Map<String, Object?>>> getMantenimientosPorMes() {
    return customSelect('''
      SELECT 
        DATE_TRUNC('month', fecha_ingreso) as mes,
        COUNT(*) as total
      FROM mantenimientos 
      WHERE fecha_ingreso IS NOT NULL
      GROUP BY DATE_TRUNC('month', fecha_ingreso)
      ORDER BY mes DESC
    ''').get();
  }

  Future<List<Map<String, Object?>>> getEquiposPorEstado() {
    return customSelect('''
      SELECT 
        e.nombre as estado,
        COUNT(eq.id) as total
      FROM estados e
      LEFT JOIN equipos eq ON e.id = eq.estado
      GROUP BY e.id, e.nombre
    ''').get();
  }

  Future<List<Map<String, Object?>>> getMantenimientosPorTecnico() {
    return customSelect('''
      SELECT 
        p.nombre || ' ' || p.apellido as tecnico,
        COUNT(m.id) as total
      FROM personal p
      LEFT JOIN mantenimientos m ON p.id = m.tecnico_asignado
      WHERE p.activo = 1
      GROUP BY p.id, p.nombre, p.apellido
      ORDER BY total DESC
    ''').get();
  }
}
