import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/database.dart';
import '../../../../core/services/api_service.dart';

// Events
abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class AuthLoginRequested extends AuthEvent {
  final String username;
  final String password;

  const AuthLoginRequested({required this.username, required this.password});

  @override
  List<Object?> get props => [username, password];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthUserUpdated extends AuthEvent {
  final PersonalEntity user;

  const AuthUserUpdated(this.user);

  @override
  List<Object?> get props => [user];
}

// States
abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  final PersonalEntity user;

  const AuthAuthenticated(this.user);

  @override
  List<Object?> get props => [user];
}

class AuthUnauthenticated extends AuthState {}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}

// BLoC
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final ApiService apiService;
  final AppDatabase database;

  AuthBloc({required this.apiService, required this.database})
      : super(AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthLoginRequested>(_onAuthLoginRequested);
    on<AuthLogoutRequested>(_onAuthLogoutRequested);
    on<AuthUserUpdated>(_onAuthUserUpdated);
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      emit(AuthLoading());

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final userId = prefs.getInt('user_id');

      if (token != null && userId != null) {
        // Verificar si el usuario existe en la base de datos local
        final user = await database.getPersonalById(userId);

        if (user != null && user.activo) {
          emit(AuthAuthenticated(user));
        } else {
          // Si no existe localmente, limpiar datos y desautenticar
          await _clearAuthData();
          emit(AuthUnauthenticated());
        }
      } else {
        emit(AuthUnauthenticated());
      }
    } catch (e) {
      emit(AuthError('Error verificando autenticación: ${e.toString()}'));
    }
  }

  Future<void> _onAuthLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      emit(AuthLoading());

      // Primero intentar login local
      final localUser = await database.loginUser(
        event.username,
        event.password,
      );

      if (localUser != null && localUser.activo) {
        await _saveAuthData(localUser.id, 'local_token');
        emit(AuthAuthenticated(localUser));
      } else {
        // Si no existe localmente, intentar con el servidor
        try {
          final response = await apiService.login(
            event.username,
            event.password,
          );

          if (response['success'] == true && response['user'] != null) {
            final userData = response['user'];
            final user = await _saveUserToLocal(userData);
            await _saveAuthData(user.id, response['token']);
            emit(AuthAuthenticated(user));
          } else {
            emit(const AuthError('Credenciales inválidas'));
          }
        } catch (apiError) {
          emit(
            const AuthError(
                'Error de conexión. Verifique su conexión a internet.'),
          );
        }
      }
    } catch (e) {
      emit(AuthError('Error durante el login: ${e.toString()}'));
    }
  }

  Future<void> _onAuthLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      emit(AuthLoading());
      await _clearAuthData();
      await apiService.logout();
      emit(AuthUnauthenticated());
    } catch (e) {
      // Incluso si hay error, cerrar sesión localmente
      await _clearAuthData();
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onAuthUserUpdated(
    AuthUserUpdated event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthAuthenticated(event.user));
  }

  Future<PersonalEntity> _saveUserToLocal(Map<String, dynamic> userData) async {
    final user = PersonalCompanion.insert(
      nombre: userData['nombre'] ?? '',
      apellido: userData['apellido'] ?? '',
      legajo: userData['legajo'] ?? '',
      cargo: userData['cargo'] ?? '',
      correo: userData['correo'],
      telefono: userData['telefono'],
      permisos: userData['permisos'] ?? 0,
      usuario: userData['usuario'] ?? '',
      pass: userData['pass'] ?? '',
      activo: userData['activo'] ?? true,
    );

    final id = await database.insertPersonal(user);
    final savedUser = await database.getPersonalById(id);
    return savedUser!;
  }

  Future<void> _saveAuthData(int userId, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_id', userId);
    await prefs.setString('auth_token', token);
    await prefs.setInt('last_login', DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> _clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.remove('auth_token');
    await prefs.remove('last_login');
  }

  // Getters para el estado actual
  PersonalEntity? get currentUser {
    final state = this.state;
    if (state is AuthAuthenticated) {
      return state.user;
    }
    return null;
  }

  bool get isAuthenticated => state is AuthAuthenticated;

  bool get isAdmin => currentUser?.permisos == 1;

  bool get canManageEquipos => isAdmin || currentUser?.permisos == 2;

  bool get canManagePersonal => isAdmin;

  bool get canViewReports =>
      isAdmin || currentUser?.permisos == 2 || currentUser?.permisos == 3;
}
