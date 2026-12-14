import 'package:flutter/widgets.dart';

import '../../application/app_controller.dart';
import '../../domain/recordatorios.dart';

/// Pone el AppController a disposición de las pantallas y las redibuja
/// cuando cambia (InheritedNotifier, sin paquetes extra).
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    this.avisos,
    required super.child,
  }) : super(notifier: controller);

  /// null = la plataforma no tiene notificaciones.
  final ControlAvisos? avisos;

  static AppController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static ControlAvisos? avisosOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.avisos;
}
