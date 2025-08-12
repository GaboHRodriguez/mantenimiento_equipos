import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    await _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  void _onNotificationTapped(NotificationResponse notificationResponse) {
    final String? payload = notificationResponse.payload;
    if (payload != null) {
      // Manejar la navegación basada en el payload
      _handleNotificationTap(payload);
    }
  }

  void _handleNotificationTap(String payload) {
    // Implementar navegación según el tipo de notificación
    // Por ejemplo, navegar a detalles de mantenimiento
  }

  // Mostrar notificación inmediata
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    NotificationPriority priority = NotificationPriority.defaultPriority,
  }) async {
    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'maintenance_channel',
          'Mantenimiento',
          channelDescription: 'Notificaciones de mantenimiento de equipos',
          importance: _getAndroidImportance(priority),
          priority: _getAndroidPriority(priority),
          showWhen: true,
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      details,
      payload: payload,
    );
  }

  // Programar notificación
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
    NotificationPriority priority = NotificationPriority.defaultPriority,
  }) async {
    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'maintenance_scheduled_channel',
          'Mantenimiento Programado',
          channelDescription: 'Recordatorios de mantenimiento programado',
          importance: _getAndroidImportance(priority),
          priority: _getAndroidPriority(priority),
          showWhen: true,
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final tz.TZDateTime scheduledDateTime = tz.TZDateTime.from(
      scheduledTime,
      tz.local,
    );

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDateTime,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  // Notificaciones específicas del dominio
  Future<void> notifyMaintenanceDue({
    required int equipoId,
    required String equipoCodigo,
    required String tipoMantenimiento,
    required DateTime fechaVencimiento,
  }) async {
    await showNotification(
      id: equipoId + 1000, // Offset para evitar conflictos
      title: 'Mantenimiento Vencido',
      body: 'El equipo $equipoCodigo tiene un $tipoMantenimiento vencido',
      payload: 'mantenimiento_vencido:$equipoId',
      priority: NotificationPriority.high,
    );
  }

  Future<void> scheduleMaintenanceReminder({
    required int equipoId,
    required String equipoCodigo,
    required String tipoMantenimiento,
    required DateTime fechaMantenimiento,
    int horasAnticipacion = 24,
  }) async {
    final reminderTime = fechaMantenimiento.subtract(
      Duration(hours: horasAnticipacion),
    );

    await scheduleNotification(
      id: equipoId + 2000,
      title: 'Recordatorio de Mantenimiento',
      body:
          'El equipo $equipoCodigo tiene un $tipoMantenimiento programado para mañana',
      scheduledTime: reminderTime,
      payload: 'mantenimiento_recordatorio:$equipoId',
      priority: NotificationPriority.high,
    );
  }

  Future<void> notifyTaskAssigned({
    required int mantenimientoId,
    required String equipoCodigo,
    required String tecnicoNombre,
  }) async {
    await showNotification(
      id: mantenimientoId + 3000,
      title: 'Nueva Tarea Asignada',
      body:
          'Se ha asignado el mantenimiento del equipo $equipoCodigo a $tecnicoNombre',
      payload: 'tarea_asignada:$mantenimientoId',
      priority: NotificationPriority.defaultPriority,
    );
  }

  Future<void> notifyMaintenanceCompleted({
    required int equipoId,
    required String equipoCodigo,
    required String tecnicoNombre,
  }) async {
    await showNotification(
      id: equipoId + 4000,
      title: 'Mantenimiento Completado',
      body: '$tecnicoNombre completó el mantenimiento del equipo $equipoCodigo',
      payload: 'mantenimiento_completado:$equipoId',
      priority: NotificationPriority.low,
    );
  }

  // Notificaciones recurrentes
  Future<void> scheduleWeeklyMaintenanceReport() async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'weekly_report_channel',
          'Reportes Semanales',
          channelDescription: 'Reportes semanales de mantenimiento',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails();

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Programar para cada lunes a las 9:00 AM
    final now = DateTime.now();
    var nextMonday = now.add(Duration(days: (8 - now.weekday) % 7));
    nextMonday = DateTime(
      nextMonday.year,
      nextMonday.month,
      nextMonday.day,
      9,
      0,
    );

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      9999, // ID único para reportes semanales
      'Reporte Semanal Disponible',
      'Tu reporte semanal de mantenimiento está listo para revisar',
      tz.TZDateTime.from(nextMonday, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: 'reporte_semanal',
    );
  }

  // Cancelar notificaciones
  Future<void> cancelNotification(int id) async {
    await _flutterLocalNotificationsPlugin.cancel(id);
  }

  Future<void> cancelAllNotifications() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
  }

  Future<void> cancelMaintenanceNotifications(int equipoId) async {
    // Cancelar todas las notificaciones relacionadas con un equipo específico
    await cancelNotification(equipoId + 1000); // Vencido
    await cancelNotification(equipoId + 2000); // Recordatorio
    await cancelNotification(equipoId + 4000); // Completado
  }

  // Helpers
  Importance _getAndroidImportance(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Importance.low;
      case NotificationPriority.high:
        return Importance.high;
      case NotificationPriority.max:
        return Importance.max;
      case NotificationPriority.defaultPriority:
      default:
        return Importance.defaultImportance;
    }
  }

  Priority _getAndroidPriority(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Priority.low;
      case NotificationPriority.high:
        return Priority.high;
      case NotificationPriority.max:
        return Priority.max;
      case NotificationPriority.defaultPriority:
      default:
        return Priority.defaultPriority;
    }
  }
}

enum NotificationPriority { low, defaultPriority, high, max }
