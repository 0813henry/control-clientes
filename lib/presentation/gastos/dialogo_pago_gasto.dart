import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/gastos.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';

/// Registra un pago de [gasto] en [mes]. En cuotas permite pagar la cuota
/// exacta o un abono de cualquier monto. Devuelve null si se cancela.
Future<PagoGasto?> pedirPagoGasto(
  BuildContext context, {
  required Gasto gasto,
  required DateTime mes,
  required String moneda,
}) async {
  final form = GlobalKey<FormState>();
  final hoy = DateTime.now();
  final ultimoDia = DateTime(mes.year, mes.month + 1, 0).day;
  var fecha = mes.year == hoy.year && mes.month == hoy.month
      ? hoy
      : DateTime(mes.year, mes.month, min(hoy.day, ultimoDia));

  final cuotas = gasto is GastoCuotas ? gasto : null;
  final pendienteMes = gasto.pendienteEnMes(mes);
  final sugerido = switch (gasto) {
    GastoCuotas() => min(gasto.cuota, gasto.restante),
    // Si el mes ya está pagado se sugiere el monto completo (pago adelantado).
    GastoFijo() => pendienteMes > 0 ? pendienteMes : gasto.montoMensual,
  };
  var esCuota = cuotas != null;
  // No se libera: el diálogo aún lo usa durante su animación de cierre.
  final ctrl = TextEditingController(
    text: formatoNumero(sugerido, decimalesFijos: true),
  );

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) => AlertDialog(
        title: Text('Pagar: ${gasto.concepto}'),
        content: Form(
          key: form,
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cuotas != null) ...[
                  Text('Falta: ${formatoDinero(cuotas.restante, moneda)}'),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: true,
                        label: Text(
                          'Cuota ${formatoDinero(min(cuotas.cuota, cuotas.restante), moneda)}',
                        ),
                      ),
                      const ButtonSegment(value: false, label: Text('Abono')),
                    ],
                    selected: {esCuota},
                    onSelectionChanged: (s) => setSt(() {
                      esCuota = s.first;
                      ctrl.text = esCuota
                          ? formatoNumero(sugerido, decimalesFijos: true)
                          : '';
                    }),
                  ),
                  const SizedBox(height: 12),
                ],
                CampoCantidad(
                  controller: ctrl,
                  label: 'Monto',
                  prefijo: moneda,
                  autofocus: !esCuota,
                  validator: (v) => validarCantidad(
                    v,
                    positivo: true,
                    maximo: cuotas?.restante,
                    msgMax: 'Es más de lo que falta por pagar',
                  ),
                ),
                const SizedBox(height: 12),
                CampoFecha(
                  fecha: fecha,
                  onChanged: (f) => setSt(() => fecha = f),
                ),
              ],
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
            child: const Text('Registrar pago'),
          ),
        ],
      ),
    ),
  );
  return ok == true
      ? PagoGasto(monto: leerCantidad(ctrl.text)!, fecha: fecha)
      : null;
}
