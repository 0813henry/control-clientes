import 'package:flutter/material.dart';

import '../../domain/calculadora_cobros.dart';
import '../../domain/entidades.dart';
import '../comun/app_scope.dart';
import '../comun/editor_descuento.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';
import '../tareas/form_tarea_page.dart';
import '../tareas/tarjeta_tarea.dart';
import 'form_cliente_page.dart';

class DetalleClientePage extends StatelessWidget {
  const DetalleClientePage({super.key, required this.clienteId});
  final String clienteId;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = app.cliente(clienteId);
    if (c == null) return const Scaffold(body: Center(child: Text('Cliente eliminado')));
    final r = app.resumen(c);

    return Scaffold(
      appBar: AppBar(
        title: Text(c.nombre),
        actions: [
          IconButton(
            tooltip: 'Editar cliente',
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => FormClientePage(cliente: c))),
          ),
          IconButton(
            tooltip: 'Eliminar cliente',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _eliminar(context, c, r.detalles.map((d) => d.tarea).toList()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Tarea'),
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => FormTareaPage(cliente: c))),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 88), children: [
        if (c.telefono.isNotEmpty || c.notas.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text([c.telefono, c.notas].where((s) => s.isNotEmpty).join('\n')),
          ),
        _ResumenCard(cliente: c, resumen: r, moneda: app.moneda),
        const SizedBox(height: 8),
        if (r.detalles.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Text('Sin tareas. Toca "Tarea" para agregar una.', textAlign: TextAlign.center),
          ),
        for (final d in r.detalles) TarjetaTarea(cliente: c, detalle: d),
      ]),
    );
  }

  Future<void> _eliminar(BuildContext context, Cliente c, List<Tarea> tareas) async {
    final app = AppScope.of(context);
    final comunes = tareas.where((t) => t.esComun).length;
    final propias = tareas.length - comunes;
    final ok = await confirmar(
        context,
        'Eliminar cliente',
        'Se eliminará "${c.nombre}" con sus abonos y sus $propias tarea(s) propias.'
            '${comunes > 0 ? ' En sus $comunes tarea(s) comunes solo sale él: los demás clientes siguen pagando lo mismo.' : ''}'
            ' No se puede deshacer.');
    if (!ok || !context.mounted) return;
    Navigator.pop(context);
    app.borrarCliente(c);
  }
}

class _ResumenCard extends StatelessWidget {
  const _ResumenCard({required this.cliente, required this.resumen, required this.moneda});
  final Cliente cliente;
  final ResumenCliente resumen;
  final String moneda;

  @override
  Widget build(BuildContext context) {
    final r = resumen;
    final m = moneda;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          FilaValor('Subtotal', formatoDinero(r.subtotal, m)),
          FilaValor('Descuentos individuales', '- ${formatoDinero(r.descIndividual, m)}'),
          FilaValor('Descuento general (${formatoDescuento(cliente.descuentoGeneral, m)})',
              '- ${formatoDinero(r.descGeneral, m)}'),
          const Divider(),
          FilaValor('Total a cobrar', formatoDinero(r.total, m), fuerte: true),
          FilaValor('Abonado', formatoDinero(r.abonado, m)),
          FilaValor(r.saldo < 0 ? 'Saldo a favor del cliente' : 'Pendiente',
              formatoDinero(r.saldo.abs(), m),
              fuerte: true, color: r.saldo > 0 ? Colores.negativo : Colores.positivo),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.discount_outlined),
              label: const Text('Descuento general'),
              onPressed: () => _editarDescuentoGeneral(context),
            ),
          ),
        ]),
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
              titulo: 'Se aplica sobre el total, después de los descuentos individuales',
              inicial: d,
              moneda: moneda,
              onChanged: (v) => d = v,
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: const Text('Aplicar')),
        ],
      ),
    );
    if (ok == true) {
      cliente.descuentoGeneral = d;
      app.guardarCliente(cliente);
    }
  }
}
