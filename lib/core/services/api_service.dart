import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://localhost/mantenimiento_api';
  late final Dio _dio;

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _setupInterceptors();
  }

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Agregar token de autenticación
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('auth_token');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          handler.next(response);
        },
        onError: (DioException error, handler) {
          _handleError(error);
          handler.next(error);
        },
      ),
    );
  }

  void _handleError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        throw ApiException('Tiempo de conexión agotado', 408);
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode ?? 0;
        final message = error.response?.data['message'] ?? 'Error del servidor';
        throw ApiException(message, statusCode);
      case DioExceptionType.cancel:
        throw ApiException('Solicitud cancelada', 0);
      default:
        throw ApiException('Error de conexión', 0);
    }
  }

  // Autenticación
  Future<Map<String, dynamic>> login(String username, String password) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: {'usuario': username, 'password': password},
      );
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_id');
  }

  // Equipos
  Future<List<Map<String, dynamic>>> getEquipos() async {
    try {
      final response = await _dio.get('/equipos');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getEquipo(int id) async {
    try {
      final response = await _dio.get('/equipos/$id');
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> createEquipo(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post('/equipos', data: data);
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> updateEquipo(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.put('/equipos/$id', data: data);
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteEquipo(int id) async {
    try {
      await _dio.delete('/equipos/$id');
    } catch (e) {
      rethrow;
    }
  }

  // Mantenimientos
  Future<List<Map<String, dynamic>>> getMantenimientos() async {
    try {
      final response = await _dio.get('/mantenimientos');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getMantenimientosByEquipo(
    int equipoId,
  ) async {
    try {
      final response = await _dio.get('/mantenimientos/equipo/$equipoId');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> createMantenimiento(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.post('/mantenimientos', data: data);
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> updateMantenimiento(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.put('/mantenimientos/$id', data: data);
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  // Personal
  Future<List<Map<String, dynamic>>> getPersonal() async {
    try {
      final response = await _dio.get('/personal');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> createPersonal(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post('/personal', data: data);
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  // Marcas y tipos
  Future<List<Map<String, dynamic>>> getMarcas() async {
    try {
      final response = await _dio.get('/marcas');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getTipoEquipos() async {
    try {
      final response = await _dio.get('/tipo-equipos');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getEstados() async {
    try {
      final response = await _dio.get('/estados');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      rethrow;
    }
  }

  // Reportes
  Future<Map<String, dynamic>> getReporteGeneral() async {
    try {
      final response = await _dio.get('/reportes/general');
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getReporteMantenimientos({
    DateTime? fechaInicio,
    DateTime? fechaFin,
    int? equipoId,
    int? tecnicoId,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (fechaInicio != null) {
        params['fecha_inicio'] = fechaInicio.toIso8601String();
      }
      if (fechaFin != null) {
        params['fecha_fin'] = fechaFin.toIso8601String();
      }
      if (equipoId != null) params['equipo_id'] = equipoId;
      if (tecnicoId != null) params['tecnico_id'] = tecnicoId;

      final response = await _dio.get(
        '/reportes/mantenimientos',
        queryParameters: params,
      );
      return response.data;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getEstadisticas() async {
    try {
      final response = await _dio.get('/reportes/estadisticas');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      rethrow;
    }
  }

  // Sincronización
  Future<void> syncToServer(Map<String, dynamic> localData) async {
    try {
      await _dio.post('/sync/upload', data: localData);
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> syncFromServer(DateTime lastSync) async {
    try {
      final response = await _dio.get(
        '/sync/download',
        queryParameters: {'last_sync': lastSync.toIso8601String()},
      );
      return response.data;
    } catch (e) {
      rethrow;
    }
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, this.statusCode);

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}
