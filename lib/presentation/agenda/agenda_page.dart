import 'package:flutter/material.dart';

import '../../domain/entidades.dart';
import '../comun/app_scope.dart';
import '../comun/diseno.dart';
import '../tema/app_tema.dart';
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
    final grupos = <EstadoPlazo, List<Tarea>>{
      for (final e in EstadoPlazo.values) e: [],
    };
    for (final t in app.tareas) {
      grupos[estadoPlazo(t, ahora)]!.add(t);
    }
    int porLimite(Tarea a, Tarea b) => a.fechaLimite!.compareTo(b.fechaLimite!);
    grupos[EstadoPlazo.vencida]!.sort(porLimite);
    grupos[EstadoPlazo.urgente]!.sort(porLimite);
    grupos[EstadoPlazo.aTiempo]!.sort(porLimite);
    grupos[EstadoPlazo.sinPlazo]!.sort((a, b) => b.fecha.compareTo(a.fecha));
    grupos[EstadoPlazo.realizada]!.sort((a, b) => b.fecha.compareTo(a.fecha));

    final col = context.colores;
    final secciones = [
      ('Vencidas', col.negativo, grupos[EstadoPlazo.vencida]!),
      ('Vencen pronto', col.parcial, grupos[EstadoPlazo.urgente]!),
      (
        'Próximas',
        Theme.of(context).colorScheme.primary,
        grupos[EstadoPlazo.aTiempo]!,
      ),
      ('Sin fecha límite', col.neutro, grupos[EstadoPlazo.sinPlazo]!),
      if (verRealizadas)
        ('Realizadas', col.positivo, grupos[EstadoPlazo.realizada]!),
    ];
    final pendientes =
        app.tareas.length - grupos[EstadoPlazo.realizada]!.length;
    final hechas = grupos[EstadoPlazo.realizada]!.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda'),
        actions: [
          if (hechas > 0)
            FilterChip(
              label: Text('Realizadas ($hechas)'),
              selected: verRealizadas,
              onSelected: (v) => setState(() => verRealizadas = v),
            ),
          const SizedBox(width: 16),
        ],
      ),
      body: app.tareas.isEmpty
          ? const Center(
              child: Vacio(
                icono: Icons.event_available_outlined,
                titulo: 'Nada por entregar',
                texto:
                    'Las tareas que crees en la ficha de cada cliente aparecen aquí, ordenadas por fecha límite.',
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
                  child: Text(
                    pendientes == 0
                        ? 'Todo entregado.'
                        : pendientes == 1
                        ? 'Tienes 1 tarea por entregar.'
                        : 'Tienes $pendientes tareas por entregar.',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: col.neutro),
                  ),
                ),
                for (final (titulo, color, lista) in secciones)
                  if (lista.isNotEmpty) ...[
                    TituloSeccion(
                      titulo,
                      extra: '${lista.length}',
                      color: color,
                    ),
                    Grupo(
                      sangria: 60,
                      children: [
                        for (final t in lista)
                          _FilaTarea(tarea: t, ahora: ahora),
                      ],
                    ),
                  ],
              ],
            ),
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
    final tt = Theme.of(context).textTheme;
    final t = tarea;
    final clientes = [
      for (final id in t.clientes) app.cliente(id),
    ].whereType<Cliente>().toList();
    return InkWell(
      onTap: clientes.isEmpty
          ? null
          : () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    FormTareaPage(cliente: clientes.first, tarea: t),
              ),
            ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 10, 16, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: t.realizada,
              semanticLabel: 'Realizada',
              onChanged: (v) => app.marcarRealizada(t, v ?? false),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.descripcion,
                      style: tt.titleMedium?.copyWith(
                        decoration: t.realizada
                            ? TextDecoration.lineThrough
                            : null,
                        color: t.realizada ? context.colores.neutro : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      clientes.map((c) => c.nombre).join(', '),
                      style: tt.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        EtiquetaPlazo(tarea: t, ahora: ahora),
                        AvanceSubtareas(t),
                      ],
                    ),
                    // Subtareas visibles mientras la tarea está pendiente.
                    if (t.subtareas.isNotEmpty && !t.realizada) ...[
                      const SizedBox(height: 4),
                      ListaSubtareas(tarea: t),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
