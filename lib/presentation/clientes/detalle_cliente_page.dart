import 'package:flutter/material.dart';

import '../../domain/calculadora_cobros.dart';
import '../../domain/entidades.dart';
import '../comun/app_scope.dart';
import '../comun/diseno.dart';
import '../comun/tarjeta_destacada.dart';
import '../comun/editor_descuento.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';
import '../tareas/form_tarea_page.dart';
import '../tareas/tarjeta_tarea.dart';
import 'form_cliente_page.dart';
import '../tema/app_tema.dart';

class DetalleClientePage extends StatelessWidget {
  const DetalleClientePage({super.key, required this.clienteId});
  final String clienteId;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = app.cliente(clienteId);
    if (c == null) {
      return const Scaffold(body: Center(child: Text('Cliente eliminado')));
    }
    final r = app.resumen(c);

    final tt = Theme.of(context).textTheme;
    final col = context.colores;
    final m = app.moneda;
    final n = r.detalles.length;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Editar cliente',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => FormClientePage(cliente: c)),
            ),
          ),
          IconButton(
            tooltip: 'Eliminar cliente',
            icon: const Icon(Icons.delete_outline),
            onPressed: () =>
                _eliminar(context, c, r.detalles.map((d) => d.tarea).toList()),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Tarea'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => FormTareaPage(cliente: c)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          Row(
            children: [
              AvatarCliente(c.nombre, radio: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.nombre, style: tt.headlineSmall),
                    if (c.telefono.isNotEmpty)
                      Row(
                        children: [
                          Icon(
                            Icons.phone_outlined,
                            size: 14,
                            color: col.neutro,
                          ),
                          const SizedBox(width: 4),
                          Text(c.telefono, style: tt.bodySmall),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (c.notas.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                c.notas,
                style: tt.bodyMedium?.copyWith(color: col.neutro),
              ),
            ),
          const SizedBox(height: 16),
          TarjetaDestacada(
            margin: EdgeInsets.zero,
            etiqueta: r.saldo > 0
                ? 'Te debe'
                : r.saldo < 0
                ? 'Saldo a su favor'
                : 'Está al día',
            valor: formatoDinero(r.saldo.abs(), m),
            avance: (r.abonado, r.total),
            avanceTexto: r.total == 0
                ? 'Sin trabajos anotados'
                : 'Abonó ${formatoDinero(r.abonado, m)} de ${formatoDinero(r.total, m)}',
          ),
          const SizedBox(height: 12),
          _ResumenCard(cliente: c, resumen: r, moneda: m),
          TituloSeccion('Trabajos', extra: n == 0 ? null : '$n'),
          if (n == 0)
            const Vacio(
              icono: Icons.assignment_outlined,
              titulo: 'Sin trabajos todavía',
              texto: 'Toca "Tarea" para anotar el primero y su precio.',
            ),
          for (final d in r.detalles)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TarjetaTarea(cliente: c, detalle: d),
            ),
        ],
      ),
    );
  }

  Future<void> _eliminar(
    BuildContext context,
    Cliente c,
    List<Tarea> tareas,
  ) async {
    final app = AppScope.of(context);
    final comunes = tareas.where((t) => t.esComun).length;
    final propias = tareas.length - comunes;
    final ok = await confirmar(
      context,
      'Eliminar cliente',
      'Se eliminará "${c.nombre}" con sus abonos y sus $propias tarea(s) propias.'
          '${comunes > 0 ? ' En sus $comunes tarea(s) comunes solo sale él: los demás clientes siguen pagando lo mismo.' : ''}'
          ' No se puede deshacer.',
    );
    if (!ok || !context.mounted) return;
    Navigator.pop(context);
    app.borrarCliente(c);
  }
}

class _ResumenCard extends StatelessWidget {
  const _ResumenCard({
    required this.cliente,
    required this.resumen,
    required this.moneda,
  });
  final Cliente cliente;
  final ResumenCliente resumen;
  final String moneda;

  @override
  Widget build(BuildContext context) {
    final r = resumen;
    final m = moneda;
    final general = cliente.descuentoGeneral;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          children: [
            FilaValor('Subtotal', formatoDinero(r.subtotal, m)),
            if (r.descIndividual > 0)
              FilaValor(
                'Descuentos por trabajo',
                '- ${formatoDinero(r.descIndividual, m)}',
              ),
            if (r.descGeneral > 0)
              FilaValor(
                'Descuento general (${formatoDescuento(general, m)})',
                '- ${formatoDinero(r.descGeneral, m)}',
              ),
            FilaValor(
              'Total a cobrar',
              formatoDinero(r.total, m),
              fuerte: true,
            ),
            const SizedBox(height: 4),
            const Divider(),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.sell_outlined, size: 18),
                label: Text(
                  general.activo
                      ? 'Descuento general: ${formatoDescuento(general, m)}'
                      : 'Agregar descuento general',
                ),
                onPressed: () => _editarDescuentoGeneral(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editarDescuentoGeneral(BuildContext context) async {
    final app = AppScope.of(context);
    final form = GlobalKey<FormState>();
    var d = cliente.descuentoGeneral;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Descuento general'),
        content: Form(
          key: form,
          child: SizedBox(
            width: 360,
            child: EditorDescuento(
              titulo:
                  'Se aplica sobre el total, después de los descuentos individuales',
              inicial: d,
              moneda: moneda,
              onChanged: (v) => d = v,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      cliente.descuentoGeneral = d;
      app.guardarCliente(cliente);
    }
  }
}
