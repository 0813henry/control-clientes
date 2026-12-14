import 'package:flutter/material.dart';

import '../../domain/gastos.dart';
import '../comun/app_scope.dart';
import '../comun/diseno.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';
import 'dialogo_pago_gasto.dart';
import 'form_gasto_page.dart';
import '../tema/app_tema.dart';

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

    final tt = Theme.of(context).textTheme;
    final col = context.colores;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        if (visibles.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Pagado este mes', style: tt.bodySmall),
                            Monto(formatoDinero(pagado, m), grande: true),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Falta por pagar', style: tt.bodySmall),
                            Monto(
                              formatoDinero(pendiente, m),
                              grande: true,
                              color: pendiente > 0 ? col.parcial : col.positivo,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  BarraAvance(hecho: pagado, total: pagado + pendiente),
                ],
              ),
            ),
          ),
        if (visibles.isEmpty)
          const Vacio(
            icono: Icons.event_repeat_outlined,
            titulo: 'Sin gastos este mes',
            texto:
                'Toca "Gasto" para anotar uno fijo (como el internet) o una deuda en cuotas.',
          ),
        if (fijos.isNotEmpty) ...[
          const TituloSeccion('Gastos fijos mensuales'),
          Grupo(
            children: [
              for (final g in fijos) _TarjetaGasto(gasto: g, mes: mes),
            ],
          ),
        ],
        if (cuotas.isNotEmpty) ...[
          const TituloSeccion('En cuotas'),
          Grupo(
            children: [
              for (final g in cuotas) _TarjetaGasto(gasto: g, mes: mes),
            ],
          ),
        ],
        if (ocultos > 0)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '$ocultos gasto(s) no aplican este mes (desactivados, terminados o aún no empiezan).',
              style: tt.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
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
        ? ('Al día', context.colores.positivo)
        : pagadoMes > 0
        ? ('Abonado', context.colores.parcial)
        : ('Pendiente', context.colores.negativo);

    final subtitulo = switch (g) {
      GastoFijo() =>
        'Mensual ${formatoDinero(g.montoMensual, m)}'
            '${g.activo ? '' : ', desactivado'}',
      GastoCuotas() =>
        g.terminado
            ? 'Pagado completo: ${formatoDinero(g.total, m)}'
            : 'Cuota de ${formatoDinero(g.cuota, m)}, ${g.cuotasPagadas} de ${g.numeroCuotas} pagadas',
    };

    final tt = Theme.of(context).textTheme;
    return ExpansionTile(
      title: Row(
        children: [
          Expanded(child: Text(g.concepto, style: tt.titleMedium)),
          const SizedBox(width: 8),
          Pastilla(estado, color: color),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(subtitulo, style: tt.bodySmall),
          if (g is GastoCuotas) ...[
            const SizedBox(height: 8),
            BarraAvance(hecho: g.pagado, total: g.total, alto: 4),
          ],
        ],
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (g is GastoCuotas) ...[
          FilaValor('Total', formatoDinero(g.total, m)),
          FilaValor('Pagado', formatoDinero(g.pagado, m)),
          FilaValor('Falta', formatoDinero(g.restante, m), fuerte: true),
        ],
        FilaValor('Pagado este mes', formatoDinero(pagadoMes, m)),
        if (pendiente > 0)
          FilaValor(
            'Falta este mes',
            formatoDinero(pendiente, m),
            fuerte: true,
            color: color,
          ),
        const Divider(),
        Text('Pagos', style: Theme.of(context).textTheme.labelLarge),
        if (g.pagos.isEmpty) const Text('Aún no hay pagos.'),
        for (final p in [
          ...g.pagos,
        ]..sort((a, b) => b.fecha.compareTo(a.fecha)))
          Row(
            children: [
              Expanded(child: Text(formatoFecha(p.fecha))),
              Text(formatoDinero(p.monto, m)),
              IconButton(
                tooltip: 'Eliminar pago',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () async {
                  if (await confirmar(
                    context,
                    'Eliminar pago',
                    '¿Eliminar el pago de ${formatoDinero(p.monto, m)} del ${formatoFecha(p.fecha)}?',
                  )) {
                    app.borrarPagoGasto(g, p);
                  }
                },
              ),
            ],
          ),
        OverflowBar(
          alignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Editar'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => FormGastoPage(gasto: g)),
              ),
            ),
            if (!(g is GastoCuotas && g.terminado))
              FilledButton.icon(
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Pagar'),
                onPressed: () async {
                  final p = await pedirPagoGasto(
                    context,
                    gasto: g,
                    mes: mes,
                    moneda: m,
                  );
                  if (p != null) app.pagarGasto(g, p);
                },
              ),
          ],
        ),
      ],
    );
  }
}
