import 'package:flutter/material.dart';

import '../../domain/entidades.dart';
import '../comun/formato.dart';
import '../tema/app_tema.dart';

/// Estado de entrega de una tarea: realizada, vencida, urgente (< 1 día) o a tiempo.
enum EstadoPlazo { realizada, vencida, urgente, aTiempo, sinPlazo }

EstadoPlazo estadoPlazo(Tarea t, DateTime ahora) {
  final l = t.fechaLimite;
  if (t.realizada) return EstadoPlazo.realizada;
  if (l == null) return EstadoPlazo.sinPlazo;
  if (!l.isAfter(ahora)) return EstadoPlazo.vencida;
  if (l.difference(ahora) <= const Duration(days: 1)) {
    return EstadoPlazo.urgente;
  }
  return EstadoPlazo.aTiempo;
}

/// Texto + icono del plazo, con color según urgencia.
class EtiquetaPlazo extends StatelessWidget {
  const EtiquetaPlazo({super.key, required this.tarea, required this.ahora});
  final Tarea tarea;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final l = tarea.fechaLimite;
    final (icono, color, texto) = switch (estadoPlazo(tarea, ahora)) {
      EstadoPlazo.realizada => (
        Icons.check_circle,
        context.colores.positivo,
        'Realizada',
      ),
      EstadoPlazo.sinPlazo => (
        Icons.radio_button_unchecked,
        context.colores.neutro,
        'Sin fecha límite',
      ),
      EstadoPlazo.vencida => (
        Icons.error,
        context.colores.negativo,
        formatoRestante(l!, ahora),
      ),
      EstadoPlazo.urgente => (
        Icons.alarm,
        context.colores.parcial,
        'Vence ${formatoRestante(l!, ahora)}',
      ),
      EstadoPlazo.aTiempo => (
        Icons.event,
        context.colores.neutro,
        'Vence ${formatoRestante(l!, ahora)}',
      ),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 16, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            l != null && !tarea.realizada
                ? '$texto, ${formatoFechaHora(l)}'
                : texto,
            style: TextStyle(color: color, fontSize: 12),
          ),
        ),
      ],
    );
  }
}
