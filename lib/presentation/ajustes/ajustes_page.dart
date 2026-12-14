import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../domain/entidades.dart';
import '../comun/app_scope.dart';
import '../comun/diseno.dart';
import '../comun/widgets.dart';

class AjustesPage extends StatelessWidget {
  const AjustesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const TituloSeccion('Apariencia'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<PreferenciaTema>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: PreferenciaTema.sistema,
                    label: Text('Sistema'),
                    icon: Icon(Icons.brightness_auto_outlined),
                  ),
                  ButtonSegment(
                    value: PreferenciaTema.claro,
                    label: Text('Claro'),
                    icon: Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: PreferenciaTema.oscuro,
                    label: Text('Oscuro'),
                    icon: Icon(Icons.dark_mode_outlined),
                  ),
                ],
                selected: {app.tema},
                onSelectionChanged: (s) => app.cambiarTema(s.first),
              ),
            ),
          ),
          const TituloSeccion('General'),
          Grupo(
            sangria: 56,
            children: [
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Símbolo de moneda'),
                trailing: Text(
                  app.moneda,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                onTap: () => _moneda(context),
              ),
              const _TileAvisos(),
            ],
          ),
          const TituloSeccion('Respaldo'),
          Grupo(
            sangria: 56,
            children: [
              ListTile(
                leading: const Icon(Icons.file_upload_outlined),
                title: const Text('Exportar respaldo'),
                subtitle: const Text(
                  'Guarda todos los datos en un archivo .json',
                ),
                onTap: () => _exportar(context),
              ),
              ListTile(
                leading: const Icon(Icons.restore),
                title: const Text('Importar respaldo'),
                subtitle: const Text(
                  'Reemplaza los datos actuales por los del archivo',
                ),
                onTap: () => _importar(context),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
            child: Text(
              'Los datos se guardan automáticamente en este dispositivo. '
              'Si desinstalas la app o borras sus datos, se pierden. '
              'Exporta un respaldo de vez en cuando y guárdalo fuera del teléfono.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _moneda(BuildContext context) async {
    final app = AppScope.of(context);
    final ctrl = TextEditingController(text: app.moneda);
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Símbolo de moneda'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 5,
          decoration: const InputDecoration(hintText: r'Ej: $, Bs, €, COP'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (r != null && r.isNotEmpty) app.cambiarMoneda(r);
  }

  Future<void> _exportar(BuildContext context) async {
    final app = AppScope.of(context);
    final hoy = DateTime.now();
    final nombre =
        'respaldo-clientes-${hoy.year}-${hoy.month.toString().padLeft(2, '0')}-'
        '${hoy.day.toString().padLeft(2, '0')}.json';
    try {
      final uri = await FilePicker.saveFile(
        fileName: nombre,
        bytes: Uint8List.fromList(utf8.encode(app.exportar())),
        mimeType: 'application/json',
        dialogTitle: 'Guardar respaldo',
      );
      if (uri != null && context.mounted) aviso(context, 'Respaldo guardado');
    } catch (e) {
      if (context.mounted) aviso(context, 'No se pudo exportar: $e');
    }
  }

  Future<void> _importar(BuildContext context) async {
    final app = AppScope.of(context);
    try {
      final f = await FilePicker.pickFile(dialogTitle: 'Elegir respaldo');
      if (f == null || !context.mounted) return;
      final texto = utf8.decode(await f.readAsBytes());
      if (!context.mounted) return;
      final ok = await confirmar(
        context,
        'Importar respaldo',
        'Se reemplazarán TODOS los datos actuales por los del archivo "${f.name}". '
            'Te conviene exportar un respaldo antes.',
        accion: 'Reemplazar',
      );
      if (!ok) return;
      await app.importar(texto);
      if (context.mounted) aviso(context, 'Respaldo importado');
    } catch (e) {
      if (context.mounted) aviso(context, 'Archivo no válido: $e');
    }
  }
}

/// Estado de los recordatorios de fecha límite.
class _TileAvisos extends StatefulWidget {
  const _TileAvisos();
  @override
  State<_TileAvisos> createState() => _TileAvisosState();
}

class _TileAvisosState extends State<_TileAvisos> {
  @override
  Widget build(BuildContext context) {
    final avisos = AppScope.avisosOf(context);
    if (avisos == null) {
      return const ListTile(
        leading: Icon(Icons.notifications_off_outlined),
        title: Text('Recordatorios'),
        subtitle: Text('No disponibles en este dispositivo'),
      );
    }
    final exactos = avisos.avisosExactos;
    return ListTile(
      leading: Icon(
        exactos
            ? Icons.notifications_active_outlined
            : Icons.notification_important_outlined,
      ),
      title: const Text('Recordatorios de fecha límite'),
      subtitle: Text(
        exactos
            ? 'Activos: 3, 2 y 1 día antes, y 5 y 3 horas antes'
            : 'Activos, pero pueden llegar con retraso. Toca para permitir avisos a la hora exacta.',
      ),
      onTap: exactos
          ? null
          : () async {
              await avisos.pedirAvisosExactos();
              if (mounted) setState(() {});
              // Reprograma con el nuevo modo.
              if (context.mounted) AppScope.of(context).reprogramarAvisos();
            },
    );
  }
}
