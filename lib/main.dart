import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'application/app_controller.dart';
import 'data/repositorio_archivo.dart';
import 'infrastructure/notificaciones_locales.dart';
import 'presentation/app.dart';
import 'presentation/comun/app_scope.dart';

/// Composition root: aquí, y solo aquí, se eligen las implementaciones concretas.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dir = await getApplicationSupportDirectory();
  final repo = RepositorioArchivo(
    File('${dir.path}${Platform.pathSeparator}datos.json'),
  );

  NotificacionesLocales? avisos;
  if (NotificacionesLocales.soportado) {
    try {
      avisos = NotificacionesLocales();
      await avisos.iniciar();
    } catch (e) {
      avisos = null; // la app funciona igual, solo sin notificaciones
      debugPrint('Notificaciones no disponibles: $e');
    }
  }

  final controller = AppController(repo, recordatorios: avisos);
  await controller.cargar();
  runApp(AppScope(controller: controller, avisos: avisos, child: const App()));
}
