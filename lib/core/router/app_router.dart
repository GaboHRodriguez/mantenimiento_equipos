import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/equipos/presentation/pages/equipos_list_page.dart';
import '../../features/equipos/presentation/pages/equipo_detail_page.dart';
import '../../features/equipos/presentation/pages/equipo_form_page.dart';
import '../../features/mantenimientos/presentation/pages/mantenimientos_list_page.dart';
import '../../features/mantenimientos/presentation/pages/mantenimiento_detail_page.dart';
import '../../features/mantenimientos/presentation/pages/mantenimiento_form_page.dart';
import '../../features/personal/presentation/pages/personal_list_page.dart';
import '../../features/personal/presentation/pages/personal_form_page.dart';
import '../../features/reportes/presentation/pages/reportes_page.dart';
import '../../features/reportes/presentation/pages/reporte_detail_page.dart';
import '../../shared/presentation/pages/main_wrapper.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: true,
    routes: [
      // Splash
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashPage(),
      ),

      // Auth
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),

      // Main Navigation Shell
      ShellRoute(
        builder: (context, state, child) => MainWrapper(child: child),
        routes: [
          // Dashboard
          GoRoute(
            path: '/dashboard',
            name: 'dashboard',
            builder: (context, state) => const DashboardPage(),
          ),

          // Equipos
          GoRoute(
            path: '/equipos',
            name: 'equipos',
            builder: (context, state) => const EquiposListPage(),
            routes: [
              GoRoute(
                path: '/nuevo',
                name: 'nuevo-equipo',
                builder: (context, state) => const EquipoFormPage(),
              ),
              GoRoute(
                path: '/:equipoId',
                name: 'equipo-detail',
                builder: (context, state) {
                  final equipoId = int.parse(state.pathParameters['equipoId']!);
                  return EquipoDetailPage(equipoId: equipoId);
                },
                routes: [
                  GoRoute(
                    path: '/editar',
                    name: 'editar-equipo',
                    builder: (context, state) {
                      final equipoId = int.parse(
                        state.pathParameters['equipoId']!,
                      );
                      return EquipoFormPage(equipoId: equipoId);
                    },
                  ),
                ],
              ),
            ],
          ),

          // Mantenimientos
          GoRoute(
            path: '/mantenimientos',
            name: 'mantenimientos',
            builder: (context, state) => const MantenimientosListPage(),
            routes: [
              GoRoute(
                path: '/nuevo',
                name: 'nuevo-mantenimiento',
                builder: (context, state) {
                  final equipoId = state.uri.queryParameters['equipoId'];
                  return MantenimientoFormPage(
                    equipoId: equipoId != null ? int.parse(equipoId) : null,
                  );
                },
              ),
              GoRoute(
                path: '/:mantenimientoId',
                name: 'mantenimiento-detail',
                builder: (context, state) {
                  final mantenimientoId = int.parse(
                    state.pathParameters['mantenimientoId']!,
                  );
                  return MantenimientoDetailPage(
                    mantenimientoId: mantenimientoId,
                  );
                },
                routes: [
                  GoRoute(
                    path: '/editar',
                    name: 'editar-mantenimiento',
                    builder: (context, state) {
                      final mantenimientoId = int.parse(
                        state.pathParameters['mantenimientoId']!,
                      );
                      return MantenimientoFormPage(
                        mantenimientoId: mantenimientoId,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // Personal
          GoRoute(
            path: '/personal',
            name: 'personal',
            builder: (context, state) => const PersonalListPage(),
            routes: [
              GoRoute(
                path: '/nuevo',
                name: 'nuevo-personal',
                builder: (context, state) => const PersonalFormPage(),
              ),
              GoRoute(
                path: '/:personalId/editar',
                name: 'editar-personal',
                builder: (context, state) {
                  final personalId = int.parse(
                    state.pathParameters['personalId']!,
                  );
                  return PersonalFormPage(personalId: personalId);
                },
              ),
            ],
          ),

          // Reportes
          GoRoute(
            path: '/reportes',
            name: 'reportes',
            builder: (context, state) => const ReportesPage(),
            routes: [
              GoRoute(
                path: '/:tipoReporte',
                name: 'reporte-detail',
                builder: (context, state) {
                  final tipoReporte = state.pathParameters['tipoReporte']!;
                  return ReporteDetailPage(tipoReporte: tipoReporte);
                },
              ),
            ],
          ),
        ],
      ),

      // Error/Fallback routes
      GoRoute(
        path: '/error',
        name: 'error',
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: const Text('Error')),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text('Ha ocurrido un error: ${state.extra}'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => context.go('/dashboard'),
                  child: const Text('Volver al inicio'),
                ),
              ],
            ),
          ),
        ),
      ),
    ],

    // Redirect logic
    redirect: (context, state) {
      // TODO: Implementar lógica de autenticación
      const isLoggedIn = false; // Esta lógica se implementaría con BLoC

      // Si está en splash, permitir
      if (state.matchedLocation == '/splash') {
        return null;
      }

      // Si no está logueado y no está en login, redirigir a login
      if (!isLoggedIn && state.matchedLocation != '/login') {
        return '/login';
      }

      // Si está logueado y está en login, redirigir a dashboard
      if (isLoggedIn && state.matchedLocation == '/login') {
        return '/dashboard';
      }

      return null;
    },

    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Página no encontrada')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64),
            const SizedBox(height: 16),
            const Text('La página solicitada no fue encontrada'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go('/dashboard'),
              child: const Text('Ir al inicio'),
            ),
          ],
        ),
      ),
    ),
  );
}

// Extension para facilitar navegación
extension GoRouterExtension on GoRouter {
  String get currentLocation {
    final RouteMatch lastMatch = routerDelegate.currentConfiguration.last;
    final RouteMatchList matchList = lastMatch is ImperativeRouteMatch
        ? lastMatch.matches
        : routerDelegate.currentConfiguration;
    return matchList.uri.toString();
  }
}

// Helper para obtener parámetros de query
extension GoRouterStateExtension on GoRouterState {
  Map<String, String> get queryParams => uri.queryParameters;

  String? queryParam(String key) => queryParams[key];

  int? queryParamInt(String key) {
    final value = queryParam(key);
    return value != null ? int.tryParse(value) : null;
  }

  bool queryParamBool(String key, {bool defaultValue = false}) {
    final value = queryParam(key);
    if (value == null) return defaultValue;
    return value.toLowerCase() == 'true' || value == '1';
  }
}
