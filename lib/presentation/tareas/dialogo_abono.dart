import 'package:flutter/material.dart';

import '../../domain/entidades.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';

/// Pide monto y fecha de un abono. Devuelve null si se cancela.
Future<Abono?> pedirAbono(
  BuildContext context, {
  required String clienteId,
  required String titulo,
  required int pendiente,
  required String moneda,
}) async {
  final form = GlobalKey<FormState>();
  // No se libera: el diálogo aún lo usa durante su animación de cierre.
  final ctrl = TextEditingController(
    text: formatoNumero(pendiente, decimalesFijos: true),
  );
  var fecha = DateTime.now();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) => AlertDialog(
        title: Text('Abono: $titulo'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Pendiente: ${formatoDinero(pendiente, moneda)}'),
              const SizedBox(height: 12),
              CampoCantidad(
                controller: ctrl,
                label: 'Monto',
                prefijo: moneda,
                autofocus: true,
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Registrar'),
          ),
        ],
      ),
    ),
  );
  return ok == true
      ? Abono(
          clienteId: clienteId,
          monto: leerCantidad(ctrl.text)!,
          fecha: fecha,
        )
      : null;
}
