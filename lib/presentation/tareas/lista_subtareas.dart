import 'package:flutter/material.dart';

import '../../domain/entidades.dart';
import '../comun/app_scope.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';

/// Subtareas de una tarea con casilla para marcarlas como listas.
/// Si se da [clienteId], muestra también lo que ese cliente paga de cada una.
class ListaSubtareas extends StatelessWidget {
  const ListaSubtareas({super.key, required this.tarea, this.clienteId});
  final Tarea tarea;
  final String? clienteId;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = tarea;
    if (t.subtareas.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text('Subtareas (${t.subtareasListas}/${t.subtareas.length} listas)',
            style: Theme.of(context).textTheme.labelLarge),
      ),
      for (final s in t.subtareas)
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: s.realizada,
          onChanged: (v) => app.marcarSubtarea(s, v ?? false),
          title: Text(s.descripcion,
              style: s.realizada
                  ? const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey)
                  : null),
          subtitle: Text(s.reparto.clientes.map((id) => app.cliente(id)?.nombre ?? '?').join(', ')),
          secondary: clienteId == null
              ? null
              : Text(
                  s.reparto.incluye(clienteId!)
                      ? formatoDinero(s.parteDe(clienteId!), app.moneda)
                      : 'No participa',
                  style: TextStyle(
                      color: s.reparto.incluye(clienteId!) ? null : Colors.grey, fontSize: 12),
                ),
        ),
    ]);
  }
}

/// "2/3" con icono, para mostrar el avance en una línea.
class AvanceSubtareas extends StatelessWidget {
  const AvanceSubtareas(this.tarea, {super.key});
  final Tarea tarea;

  @override
  Widget build(BuildContext context) {
    final t = tarea;
    if (t.subtareas.isEmpty) return const SizedBox.shrink();
    final completas = t.subtareasListas == t.subtareas.length;
    final color = completas ? Colores.positivo : Colors.blueGrey;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.checklist, size: 16, color: color),
      const SizedBox(width: 4),
      Text('Subtareas ${t.subtareasListas}/${t.subtareas.length}',
          style: TextStyle(color: color, fontSize: 12)),
    ]);
  }
}
