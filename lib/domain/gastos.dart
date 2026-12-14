import 'dart:math';

import 'entidades.dart' show nuevoId;

class PagoGasto {
  PagoGasto({String? id, required this.monto, required this.fecha})
    : id = id ?? nuevoId();
  final String id;
  final int monto;
  final DateTime fecha;
}

/// Gasto que se repite o se paga por partes. Cada pago cuenta como egreso del mes.
sealed class Gasto {
  Gasto({String? id, required this.concepto, List<PagoGasto>? pagos})
    : id = id ?? nuevoId(),
      pagos = pagos ?? [];

  final String id;
  String concepto;
  final List<PagoGasto> pagos;

  int get pagado => pagos.fold(0, (s, p) => s + p.monto);

  int pagadoEnMes(DateTime mes) => pagos
      .where((p) => p.fecha.year == mes.year && p.fecha.month == mes.month)
      .fold(0, (s, p) => s + p.monto);

  /// Lo que se sugiere pagar en ese mes (0 = nada pendiente).
  int pendienteEnMes(DateTime mes);

  /// Si se muestra en la lista de ese mes.
  bool visibleEn(DateTime mes);
}

/// Gasto fijo mensual: arriendo, luz, internet...
class GastoFijo extends Gasto {
  GastoFijo({
    super.id,
    required super.concepto,
    required this.montoMensual,
    required this.desde,
    this.activo = true,
    super.pagos,
  });

  int montoMensual;

  /// Primer mes en que aplica.
  DateTime desde;

  /// false = ya no se paga (se canceló), pero se conserva su historial.
  bool activo;

  bool _aplicaEn(DateTime mes) =>
      activo &&
      !DateTime(
        mes.year,
        mes.month,
      ).isBefore(DateTime(desde.year, desde.month));

  @override
  int pendienteEnMes(DateTime mes) =>
      _aplicaEn(mes) ? max(0, montoMensual - pagadoEnMes(mes)) : 0;

  @override
  bool visibleEn(DateTime mes) => _aplicaEn(mes) || pagadoEnMes(mes) > 0;
}

/// Deuda o compra a plazos: total dividido en un número de cuotas.
/// Se puede pagar la cuota exacta o abonos de cualquier monto.
class GastoCuotas extends Gasto {
  GastoCuotas({
    super.id,
    required super.concepto,
    required this.total,
    required this.numeroCuotas,
    required this.desde,
    super.pagos,
  });

  int total;
  int numeroCuotas;
  DateTime desde;

  /// Redondeada hacia arriba: en [numeroCuotas] pagos se cubre el total.
  int get cuota =>
      numeroCuotas <= 0 ? total : (total + numeroCuotas - 1) ~/ numeroCuotas;
  int get restante => max(0, total - pagado);
  bool get terminado => restante == 0;

  /// Cuotas completas cubiertas con lo pagado.
  int get cuotasPagadas =>
      cuota == 0 ? numeroCuotas : min(numeroCuotas, pagado ~/ cuota);

  @override
  int pendienteEnMes(DateTime mes) =>
      terminado ||
          DateTime(
            mes.year,
            mes.month,
          ).isBefore(DateTime(desde.year, desde.month))
      ? 0
      : max(0, min(cuota, restante) - pagadoEnMes(mes));

  @override
  bool visibleEn(DateTime mes) =>
      pagadoEnMes(mes) > 0 ||
      (!terminado &&
          !DateTime(
            mes.year,
            mes.month,
          ).isBefore(DateTime(desde.year, desde.month)));
}
