import 'package:flutter/material.dart';

import '../../domain/entidades.dart';
import '../comun/app_scope.dart';
import '../tareas/etiqueta_plazo.dart';
import '../tareas/form_tarea_page.dart';
import '../tareas/lista_subtareas.dart';

/// Vista general de todas las tareas de todos los clientes, por plazo de entrega.
class AgendaPage extends StatefulWidget {
  const AgendaPage({super.key});
  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  bool verRealizadas = false;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final ahora = app.ahora;
    final grupos = <EstadoPlazo, List<Tarea>>{for (final e in EstadoPlazo.values) e: []};
    for (final t in app.tareas) {
      grupos[estadoPlazo(t, ahora)]!.add(t);
    }
    int porLimite(Tarea a, Tarea b) => a.fechaLimite!.compareTo(b.fechaLimite!);
    grupos[EstadoPlazo.vencida]!.sort(porLimite);
    grupos[EstadoPlazo.urgente]!.sort(porLimite);
    grupos[EstadoPlazo.aTiempo]!.sort(porLimite);
    grupos[EstadoPlazo.sinPlazo]!.sort((a, b) => b.fecha.compareTo(a.fecha));
    grupos[EstadoPlazo.realizada]!.sort((a, b) => b.fecha.compareTo(a.fecha));

    final secciones = [
      ('Vencidas', grupos[EstadoPlazo.vencida]!),
      ('Vencen en menos de 24 horas', grupos[EstadoPlazo.urgente]!),
      ('Próximas', grupos[EstadoPlazo.aTiempo]!),
      ('Sin fecha límite', grupos[EstadoPlazo.sinPlazo]!),
      if (verRealizadas) ('Realizadas', grupos[EstadoPlazo.realizada]!),
    ];
    final pendientes = app.tareas.length - grupos[EstadoPlazo.realizada]!.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda'),
        actions: [
          FilterChip(
            label: Text('Realizadas (${grupos[EstadoPlazo.realizada]!.length})'),
            selected: verRealizadas,
            onSelected: (v) => setState(() => verRealizadas = v),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: app.tareas.isEmpty
          ? const Center(
              child: Text('Aún no hay tareas.\nCréalas desde la ficha de cada cliente.',
                  textAlign: TextAlign.center))
          : ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              ListTile(
                title: Text('$pendientes tarea(s) por realizar'),
                subtitle: Text('${grupos[EstadoPlazo.vencida]!.length} vencida(s) · '
                    '${grupos[EstadoPlazo.urgente]!.length} vencen hoy o mañana'),
              ),
              for (final (titulo, lista) in secciones)
                if (lista.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text('$titulo (${lista.length})',
                        style: Theme.of(context).textTheme.titleSmall),
                  ),
                  for (final t in lista) _FilaTarea(tarea: t, ahora: ahora),
                ],
            ]),
    );
  }
}

class _FilaTarea extends StatelessWidget {
  const _FilaTarea({required this.tarea, required this.ahora});
  final Tarea tarea;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final t = tarea;
    final clientes = [for (final id in t.clientes) app.cliente(id)].whereType<Cliente>().toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ListTile(
        leading: Checkbox(
          value: t.realizada,
          semanticLabel: 'Realizada',
          onChanged: (v) => app.marcarRealizada(t, v ?? false),
        ),
        title: Text(t.descripcion,
            style: t.realizada ? const TextStyle(decoration: TextDecoration.lineThrough) : null),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(clientes.map((c) => c.nombre).join(', ')),
          EtiquetaPlazo(tarea: t, ahora: ahora),
          AvanceSubtareas(t),
        ]),
        isThreeLine: true,
        onTap: clientes.isEmpty
            ? null
            : () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => FormTareaPage(cliente: clientes.first, tarea: t))),
      ),
      // Subtareas visibles mientras la tarea está pendiente.
      if (t.subtareas.isNotEmpty && !t.realizada)
        Padding(
          padding: const EdgeInsets.fromLTRB(72, 0, 16, 8),
          child: ListaSubtareas(tarea: t),
        ),
    ]);
  }
}
