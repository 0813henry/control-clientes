import 'package:flutter/material.dart';

import '../../domain/entidades.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';

/// Resultado del diálogo: guardar o borrar (null = cancelado).
sealed class AccionMovimiento {
  const AccionMovimiento(this.movimiento);
  final Movimiento movimiento;
}

class GuardarMovimiento extends AccionMovimiento {
  const GuardarMovimiento(super.movimiento);
}

class BorrarMovimiento extends AccionMovimiento {
  const BorrarMovimiento(super.movimiento);
}

/// Crear (mv == null) o editar un ingreso/egreso manual.
Future<AccionMovimiento?> pedirMovimiento(
  BuildContext context,
  Movimiento? mv,
  String moneda,
) async {
  final form = GlobalKey<FormState>();
  // No se liberan: el diálogo aún los usa durante su animación de cierre.
  final concepto = TextEditingController(text: mv?.concepto);
  final monto = TextEditingController(
    text: mv == null ? '' : formatoNumero(mv.monto, decimalesFijos: true),
  );
  var tipo = mv?.tipo ?? TipoMovimiento.egreso;
  var fecha = mv?.fecha ?? DateTime.now();

  final r = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) => AlertDialog(
        title: Text(mv == null ? 'Nuevo movimiento' : 'Editar movimiento'),
        content: Form(
          key: form,
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<TipoMovimiento>(
                  segments: const [
                    ButtonSegment(
                      value: TipoMovimiento.ingreso,
                      label: Text('Ingreso'),
                    ),
                    ButtonSegment(
                      value: TipoMovimiento.egreso,
                      label: Text('Egreso / gasto'),
                    ),
                  ],
                  selected: {tipo},
                  onSelectionChanged: (s) => setSt(() => tipo = s.first),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: concepto,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Concepto'),
                  validator: validarTexto,
                ),
                const SizedBox(height: 12),
                CampoCantidad(
                  controller: monto,
                  label: 'Monto',
                  prefijo: moneda,
                  validator: (v) => validarCantidad(v, positivo: true),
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
          if (mv != null)
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'borrar'),
              child: const Text('Eliminar'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, 'guardar');
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );

  if (r == 'borrar') return BorrarMovimiento(mv!);
  if (r != 'guardar') return null;
  final x = mv ?? Movimiento(tipo: tipo, concepto: '', monto: 0, fecha: fecha);
  x
    ..tipo = tipo
    ..concepto = concepto.text.trim()
    ..monto = leerCantidad(monto.text)!
    ..fecha = fecha;
  return GuardarMovimiento(x);
}
