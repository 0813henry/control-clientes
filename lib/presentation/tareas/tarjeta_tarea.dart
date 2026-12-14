import 'package:flutter/material.dart';

import '../../domain/calculadora_cobros.dart';
import '../../domain/entidades.dart';
import '../comun/app_scope.dart';
import '../comun/diseno.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';
import 'dialogo_abono.dart';
import 'etiqueta_plazo.dart';
import 'lista_subtareas.dart';
import 'form_tarea_page.dart';
import '../tema/app_tema.dart';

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
    final otros = t.clientes
        .where((id) => id != yo)
        .map((id) => app.cliente(id)?.nombre ?? '?');
    final (estadoTxt, estadoColor) = switch (detalle.estado) {
      EstadoPago.pagado => ('Pagado', context.colores.positivo),
      EstadoPago.parcial => ('Abonado', context.colores.parcial),
      EstadoPago.pendiente => ('Pendiente', context.colores.negativo),
    };

    String parte(int miParte, int precio, int n) => n > 1
        ? '${formatoDinero(miParte, m)} de ${formatoDinero(precio, m)}'
        : formatoDinero(miParte, m);

    final tt = Theme.of(context).textTheme;
    final col = context.colores;
    final hecho = t.realizada;

    return Card(
      child: ExpansionTile(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    t.descripcion,
                    style: tt.titleMedium?.copyWith(
                      decoration: hecho ? TextDecoration.lineThrough : null,
                      color: hecho ? col.neutro : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Pastilla(estadoTxt, color: estadoColor),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.event_outlined, size: 15, color: col.neutro),
                    const SizedBox(width: 4),
                    Text(formatoFecha(t.fecha), style: tt.bodySmall),
                  ],
                ),
                if (t.esComun)
                  Pastilla(
                    'Común',
                    color: col.neutro,
                    icono: Icons.group_outlined,
                  ),
                if (t.fechaLimite != null || t.realizada)
                  EtiquetaPlazo(tarea: t, ahora: app.ahora),
                AvanceSubtareas(t),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Monto(
                  formatoDinero(detalle.saldo.abs(), m),
                  color: detalle.saldo > 0 ? null : col.positivo,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    detalle.saldo > 0
                        ? 'pendiente de ${formatoDinero(detalle.total, m)}'
                        : detalle.saldo < 0
                        ? 'a su favor'
                        : 'pagado de ${formatoDinero(detalle.total, m)}',
                    style: tt.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(),
          const SizedBox(height: 8),
          if (t.esComun)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'Compartida con: ${otros.join(', ')}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ListaSubtareas(tarea: t, clienteId: yo),
          if (t.subtareas.isNotEmpty) const SizedBox(height: 12),
          if (t.reparto.incluye(yo))
            FilaValor(
              'Tarea',
              parte(t.parteDe(yo), t.precio, t.reparto.clientes.length),
            ),
          for (final s in t.subtareas)
            if (s.reparto.incluye(yo))
              FilaValor(
                '  • ${s.descripcion}',
                parte(s.parteDe(yo), s.precio, s.reparto.clientes.length),
              ),
          if (detalle.descIndividual > 0)
            FilaValor(
              'Descuento (${formatoDescuento(t.descuentoDe(yo), m)})',
              '- ${formatoDinero(detalle.descIndividual, m)}',
            ),
          if (detalle.descGeneral > 0)
            FilaValor(
              'Parte del descuento general',
              '- ${formatoDinero(detalle.descGeneral, m)}',
            ),
          FilaValor('Total', formatoDinero(detalle.total, m), fuerte: true),
          for (final a in t.abonos.where((a) => a.clienteId == yo))
            Row(
              children: [
                Icon(Icons.south_west, size: 16, color: col.positivo),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Abono del ${formatoFecha(a.fecha)}',
                    style: tt.bodyMedium,
                  ),
                ),
                Text(
                  formatoDinero(a.monto, m),
                  style: tt.bodyMedium?.copyWith(
                    color: col.positivo,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                IconButton(
                  tooltip: 'Eliminar abono',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () async {
                    if (await confirmar(
                      context,
                      'Eliminar abono',
                      '¿Eliminar el abono de ${formatoDinero(a.monto, m)}?',
                    )) {
                      app.borrarAbono(t, a);
                    }
                  },
                ),
              ],
            ),
          FilaValor(
            detalle.saldo < 0 ? 'Saldo a favor' : 'Pendiente',
            formatoDinero(detalle.saldo.abs(), m),
            fuerte: true,
            color: estadoColor,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: t.realizada ? 'Marcar pendiente' : 'Marcar realizada',
                icon: Icon(t.realizada ? Icons.undo : Icons.task_alt),
                onPressed: () => app.marcarRealizada(t, !t.realizada),
              ),
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FormTareaPage(cliente: cliente, tarea: t),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Eliminar',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final msg = t.esComun
                      ? '"${t.descripcion}" es común: se eliminará para todos sus clientes '
                            '(${t.clientes.length}), con sus abonos. No se puede deshacer.'
                      : '¿Eliminar "${t.descripcion}" y sus abonos? No se puede deshacer.';
                  if (await confirmar(context, 'Eliminar tarea', msg)) {
                    app.borrarTarea(t);
                  }
                },
              ),
              const Spacer(),
              if (detalle.saldo > 0)
                FilledButton.icon(
                  icon: const Icon(Icons.payments_outlined, size: 18),
                  label: const Text('Abonar'),
                  onPressed: () async {
                    final a = await pedirAbono(
                      context,
                      clienteId: yo,
                      titulo: t.descripcion,
                      pendiente: detalle.saldo,
                      moneda: m,
                    );
                    if (a != null) app.agregarAbono(t, a);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
