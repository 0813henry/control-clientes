import 'package:flutter/material.dart';

import '../../domain/calculadora_cobros.dart';
import '../../domain/entidades.dart';
import '../comun/app_scope.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';
import 'dialogo_abono.dart';
import 'etiqueta_plazo.dart';
import 'lista_subtareas.dart';
import 'form_tarea_page.dart';

/// Una tarea vista desde [cliente]: solo su parte, su descuento y sus abonos.
class TarjetaTarea extends StatelessWidget {
  const TarjetaTarea({super.key, required this.cliente, required this.detalle});
  final Cliente cliente;
  final DetalleTarea detalle;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final m = app.moneda;
    final t = detalle.tarea;
    final yo = cliente.id;
    final otros = t.clientes.where((id) => id != yo).map((id) => app.cliente(id)?.nombre ?? '?');
    final (estadoTxt, estadoColor) = switch (detalle.estado) {
      EstadoPago.pagado => ('Pagado', Colores.positivo),
      EstadoPago.parcial => ('Abonado', Colores.parcial),
      EstadoPago.pendiente => ('Pendiente', Colores.negativo),
    };

    String parte(int miParte, int precio, int n) =>
        n > 1 ? '${formatoDinero(miParte, m)} de ${formatoDinero(precio, m)}' : formatoDinero(miParte, m);

    return Card(
      child: ExpansionTile(
        title: Row(children: [
          Flexible(child: Text(t.descripcion)),
          if (t.esComun) ...[
            const SizedBox(width: 6),
            const Chip(
              label: Text('Común'),
              visualDensity: VisualDensity.compact,
              avatar: Icon(Icons.group, size: 16),
            ),
          ],
        ]),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${formatoFecha(t.fecha)} · Total ${formatoDinero(detalle.total, m)}'),
          if (t.fechaLimite != null || t.realizada) EtiquetaPlazo(tarea: t, ahora: app.ahora),
          AvanceSubtareas(t),
        ]),
        trailing: Chip(
          label: Text(estadoTxt, style: TextStyle(color: estadoColor)),
          side: BorderSide(color: estadoColor),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (t.esComun)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('Compartida con: ${otros.join(', ')}',
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          ListaSubtareas(tarea: t, clienteId: yo),
          if (t.subtareas.isNotEmpty) const Divider(),
          if (t.reparto.incluye(yo))
            FilaValor('Tarea', parte(t.parteDe(yo), t.precio, t.reparto.clientes.length)),
          for (final s in t.subtareas)
            if (s.reparto.incluye(yo))
              FilaValor('  • ${s.descripcion}',
                  parte(s.parteDe(yo), s.precio, s.reparto.clientes.length)),
          if (detalle.descIndividual > 0)
            FilaValor('Descuento (${formatoDescuento(t.descuentoDe(yo), m)})',
                '- ${formatoDinero(detalle.descIndividual, m)}'),
          if (detalle.descGeneral > 0)
            FilaValor('Parte del descuento general', '- ${formatoDinero(detalle.descGeneral, m)}'),
          FilaValor('Total', formatoDinero(detalle.total, m), fuerte: true),
          for (final a in t.abonos.where((a) => a.clienteId == yo))
            Row(children: [
              Expanded(child: Text('Abono ${formatoFecha(a.fecha)}')),
              Text(formatoDinero(a.monto, m)),
              IconButton(
                tooltip: 'Eliminar abono',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () async {
                  if (await confirmar(context, 'Eliminar abono',
                      '¿Eliminar el abono de ${formatoDinero(a.monto, m)}?')) {
                    app.borrarAbono(t, a);
                  }
                },
              ),
            ]),
          FilaValor(detalle.saldo < 0 ? 'Saldo a favor' : 'Pendiente',
              formatoDinero(detalle.saldo.abs(), m),
              fuerte: true, color: estadoColor),
          OverflowBar(alignment: MainAxisAlignment.end, children: [
            TextButton.icon(
              icon: Icon(t.realizada ? Icons.undo : Icons.task_alt),
              label: Text(t.realizada ? 'Marcar pendiente' : 'Marcar realizada'),
              onPressed: () => app.marcarRealizada(t, !t.realizada),
            ),
            TextButton.icon(
              icon: const Icon(Icons.delete_outline),
              label: const Text('Eliminar'),
              onPressed: () async {
                final msg = t.esComun
                    ? '"${t.descripcion}" es común: se eliminará para todos sus clientes '
                        '(${t.clientes.length}), con sus abonos. No se puede deshacer.'
                    : '¿Eliminar "${t.descripcion}" y sus abonos? No se puede deshacer.';
                if (await confirmar(context, 'Eliminar tarea', msg)) app.borrarTarea(t);
              },
            ),
            TextButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Editar'),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => FormTareaPage(cliente: cliente, tarea: t))),
            ),
            if (detalle.saldo > 0)
              FilledButton.icon(
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Abonar'),
                onPressed: () async {
                  final a = await pedirAbono(context,
                      clienteId: yo, titulo: t.descripcion, pendiente: detalle.saldo, moneda: m);
                  if (a != null) app.agregarAbono(t, a);
                },
              ),
          ]),
        ],
      ),
    );
  }
}
