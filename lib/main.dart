import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;

import 'core/database/database.dart';
import 'core/services/api_service.dart';
import 'core/services/notification_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/equipos/presentation/bloc/equipos_bloc.dart';
import 'features/mantenimientos/presentation/bloc/mantenimientos_bloc.dart';
import 'features/personal/presentation/bloc/personal_bloc.dart';
import 'features/reportes/presentation/bloc/reportes_bloc.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Configurar orientación
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Inicializar timezone
  tz.initializeTimeZones();

  // Inicializar base de datos
  final database = AppDatabase();

  // Inicializar servicios
  final apiService = ApiService();
  final notificationService = NotificationService();
  await notificationService.initialize();

  runApp(
    MyApp(
      database: database,
      apiService: apiService,
      notificationService: notificationService,
    ),
  );
}

class MyApp extends StatelessWidget {
  final AppDatabase database;
  final ApiService apiService;
  final NotificationService notificationService;

  const MyApp({
    super.key,
    required this.database,
    required this.apiService,
    required this.notificationService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              AuthBloc(apiService: apiService, database: database)
                ..add(const AuthCheckRequested()),
        ),
        BlocProvider(
          create: (context) =>
              EquiposBloc(apiService: apiService, database: database)
                ..add(const EquiposLoadRequested()),
        ),
        BlocProvider(
          create: (context) => MantenimientosBloc(
            apiService: apiService,
            database: database,
            notificationService: notificationService,
          ),
        ),
        BlocProvider(
          create: (context) =>
              PersonalBloc(apiService: apiService, database: database)
                ..add(const PersonalLoadRequested()),
        ),
        BlocProvider(
          create: (context) =>
              ReportesBloc(apiService: apiService, database: database),
        ),
      ],
      child: MaterialApp.router(
        title: 'Mantenimiento de Equipos',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        routerConfig: AppRouter.router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
