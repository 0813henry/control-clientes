import 'package:flutter/material.dart';

import '../../domain/gastos.dart';
import '../comun/app_scope.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';
import 'dialogo_pago_gasto.dart';
import 'form_gasto_page.dart';

/// Gastos fijos y en cuotas del [mes], con lo que falta pagar.
class GastosTab extends StatelessWidget {
  const GastosTab({super.key, required this.mes});
  final DateTime mes;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final m = app.moneda;
    final visibles = app.gastos.where((g) => g.visibleEn(mes)).toList();
    final fijos = visibles.whereType<GastoFijo>().toList();
    final cuotas = visibles.whereType<GastoCuotas>().toList();
    final pendiente = visibles.fold(0, (s, g) => s + g.pendienteEnMes(mes));
    final pagado = visibles.fold(0, (s, g) => s + g.pagadoEnMes(mes));
    final ocultos = app.gastos.length - visibles.length;

    return ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 88), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            FilaValor('Pagado este mes', formatoDinero(pagado, m), color: Colores.positivo),
            FilaValor('Falta por pagar este mes', formatoDinero(pendiente, m),
                fuerte: true, color: pendiente > 0 ? Colores.negativo : Colores.positivo),
          ]),
        ),
      ),
      if (visibles.isEmpty)
        const Padding(
          padding: EdgeInsets.all(32),
          child: Text('Sin gastos este mes.\nToca "Gasto" para agregar uno fijo o en cuotas.',
              textAlign: TextAlign.center),
        ),
      if (fijos.isNotEmpty) _Titulo('Gastos fijos mensuales'),
      for (final g in fijos) _TarjetaGasto(gasto: g, mes: mes),
      if (cuotas.isNotEmpty) _Titulo('En cuotas'),
      for (final g in cuotas) _TarjetaGasto(gasto: g, mes: mes),
      if (ocultos > 0)
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
              '$ocultos gasto(s) no aplican este mes (desactivados, terminados o aún no empiezan).',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center),
        ),
    ]);
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
        child: Text(texto, style: Theme.of(context).textTheme.titleSmall),
      );
}

class _TarjetaGasto extends StatelessWidget {
  const _TarjetaGasto({required this.gasto, required this.mes});
  final Gasto gasto;
  final DateTime mes;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final m = app.moneda;
    final g = gasto;
    final pendiente = g.pendienteEnMes(mes);
    final pagadoMes = g.pagadoEnMes(mes);
    final (estado, color) = pendiente == 0
        ? ('Al día', Colores.positivo)
        : pagadoMes > 0
            ? ('Abonado', Colores.parcial)
            : ('Pendiente', Colores.negativo);

    final subtitulo = switch (g) {
      GastoFijo() => 'Mensual ${formatoDinero(g.montoMensual, m)}'
          '${g.activo ? '' : ' · desactivado'}',
      GastoCuotas() => g.terminado
          ? 'Pagado completo · ${formatoDinero(g.total, m)}'
          : 'Cuota ${formatoDinero(g.cuota, m)} · ${g.cuotasPagadas}/${g.numeroCuotas} cuotas',
    };

    return Card(
      child: ExpansionTile(
        title: Text(g.concepto),
        subtitle: Text(subtitulo),
        trailing: Chip(
          label: Text(estado, style: TextStyle(color: color)),
          side: BorderSide(color: color),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (g is GastoCuotas) ...[
            LinearProgressIndicator(value: g.total == 0 ? 1 : g.pagado / g.total),
            const SizedBox(height: 8),
            FilaValor('Total', formatoDinero(g.total, m)),
            FilaValor('Pagado', formatoDinero(g.pagado, m)),
            FilaValor('Falta', formatoDinero(g.restante, m), fuerte: true),
          ],
          FilaValor('Pagado este mes', formatoDinero(pagadoMes, m)),
          if (pendiente > 0)
            FilaValor('Falta este mes', formatoDinero(pendiente, m), fuerte: true, color: color),
          const Divider(),
          Text('Pagos', style: Theme.of(context).textTheme.labelLarge),
          if (g.pagos.isEmpty) const Text('Aún no hay pagos.'),
          for (final p in [...g.pagos]..sort((a, b) => b.fecha.compareTo(a.fecha)))
            Row(children: [
              Expanded(child: Text(formatoFecha(p.fecha))),
              Text(formatoDinero(p.monto, m)),
              IconButton(
                tooltip: 'Eliminar pago',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () async {
                  if (await confirmar(context, 'Eliminar pago',
                      '¿Eliminar el pago de ${formatoDinero(p.monto, m)} del ${formatoFecha(p.fecha)}?')) {
                    app.borrarPagoGasto(g, p);
                  }
                },
              ),
            ]),
          OverflowBar(alignment: MainAxisAlignment.end, children: [
            TextButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Editar'),
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => FormGastoPage(gasto: g))),
            ),
            if (!(g is GastoCuotas && g.terminado))
              FilledButton.icon(
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Pagar'),
                onPressed: () async {
                  final p = await pedirPagoGasto(context, gasto: g, mes: mes, moneda: m);
                  if (p != null) app.pagarGasto(g, p);
                },
              ),
          ]),
        ],
      ),
    );
  }
}
