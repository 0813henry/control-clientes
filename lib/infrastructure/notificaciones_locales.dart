import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/recordatorios.dart';

/// Avisos del sistema (Android y Windows) con flutter_local_notifications.
/// Funcionan con la app cerrada y, en Android, sobreviven a un reinicio.
class NotificacionesLocales implements ServicioRecordatorios, ControlAvisos {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _listo = false;
  bool _exactas = false;
  Future<void> _cola = Future.value();

  static bool get soportado => Platform.isAndroid || Platform.isWindows;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  static const _detalles = NotificationDetails(
    android: AndroidNotificationDetails(
      'plazos',
      'Plazos de tareas',
      channelDescription:
          'Recordatorios antes de la fecha límite de cada tarea',
      importance: Importance.high,
      priority: Priority.high,
    ),
    windows: WindowsNotificationDetails(),
  );

  Future<void> iniciar() async {
    if (!soportado) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        windows: WindowsInitializationSettings(
          appName: 'Control de clientes',
          appUserModelId: 'Nata.ControlClientes',
          guid: '6f0a8c3e-2b41-4d7e-9a55-3c1e8b7d2f90',
        ),
      ),
    );
    // Android 13+: pide permiso para mostrar notificaciones (diálogo del sistema, una vez).
    await _android?.requestNotificationsPermission();
    _exactas = await _android?.canScheduleExactNotifications() ?? false;
    _listo = true;
  }

  /// Android 12+: las alarmas exactas requieren que el usuario las permita
  /// en Ajustes del sistema. Sin ese permiso los avisos llegan, pero pueden
  /// retrasarse unos minutos cuando el teléfono está en reposo.
  @override
  bool get avisosExactos => !Platform.isAndroid || _exactas;

  @override
  Future<bool> pedirAvisosExactos() async {
    await _android?.requestExactAlarmsPermission();
    _exactas = await _android?.canScheduleExactNotifications() ?? false;
    return _exactas;
  }

  @override
  Future<void> reprogramar(List<Recordatorio> recordatorios) {
    if (!_listo) return Future.value();
    // En cola: si llegan cambios seguidos, se aplican en orden y sin mezclarse.
    return _cola = _cola
        .then((_) => _aplicar(recordatorios))
        .catchError((_) {});
  }

  Future<void> _aplicar(List<Recordatorio> recordatorios) async {
    await _plugin.cancelAllPendingNotifications();
    final ahora = DateTime.now();
    for (var i = 0; i < recordatorios.length; i++) {
      final r = recordatorios[i];
      if (!r.cuando.isAfter(ahora)) continue;
      await _plugin.zonedSchedule(
        id: i,
        title: r.titulo,
        body: r.cuerpo,
        // Instante absoluto en UTC: correcto sea cual sea la zona horaria del equipo.
        scheduledDate: tz.TZDateTime.from(r.cuando, tz.UTC),
        notificationDetails: _detalles,
        androidScheduleMode: _exactas
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
