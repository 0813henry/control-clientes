import 'entidades.dart';
import 'gastos.dart';

enum OrigenLinea {
  movimiento, // ingreso/egreso manual, editable desde Finanzas
  abono, // cobro de una tarea (se gestiona desde el cliente)
  gasto, // pago de un gasto fijo o cuota (se gestiona desde Gastos)
}

class LineaFinanciera {
  LineaFinanciera(
    this.fecha,
    this.concepto,
    this.monto,
    this.ingreso,
    this.origen, {
    this.movimiento,
  });
  final DateTime fecha;
  final String concepto;
  final int monto;
  final bool ingreso;
  final OrigenLinea origen;
  final Movimiento? movimiento; // solo si origen == movimiento
}

/// Gasto fijo o cuota que aún falta pagar en el mes.
class GastoPendiente {
  GastoPendiente(this.gasto, this.monto);
  final Gasto gasto;
  final int monto;
}

class ResumenFinanciero {
  ResumenFinanciero(this.lineas, [this.pendientes = const []]);
  final List<LineaFinanciera> lineas;
  final List<GastoPendiente> pendientes;

  int get porPagar => pendientes.fold(0, (s, p) => s + p.monto);

  /// Cómo queda el mes si se pagan todos los gastos pendientes.
  int get balanceProyectado => balance - porPagar;

  int _suma(bool Function(LineaFinanciera) f) =>
      lineas.where(f).fold(0, (s, l) => s + l.monto);
  int get cobros => _suma((l) => l.origen == OrigenLinea.abono);
  int get otrosIngresos =>
      _suma((l) => l.ingreso && l.origen == OrigenLinea.movimiento);
  int get gastosProgramados => _suma((l) => l.origen == OrigenLinea.gasto);
  int get otrosEgresos =>
      _suma((l) => !l.ingreso && l.origen == OrigenLinea.movimiento);
  int get egresos => gastosProgramados + otrosEgresos;
  int get balance => cobros + otrosIngresos - egresos;

  /// Abonos de tareas (ingresos) + pagos de gastos (egresos) + movimientos manuales del mes.
  factory ResumenFinanciero.delMes(DateTime mes, Datos d) {
    bool enMes(DateTime f) => f.year == mes.year && f.month == mes.month;
    final nombres = {for (final c in d.clientes) c.id: c.nombre};
    return ResumenFinanciero(
      [
        for (final m in d.movimientos)
          if (enMes(m.fecha))
            LineaFinanciera(
              m.fecha,
              m.concepto,
              m.monto,
              m.tipo == TipoMovimiento.ingreso,
              OrigenLinea.movimiento,
              movimiento: m,
            ),
        for (final t in d.tareas)
          for (final a in t.abonos)
            if (enMes(a.fecha))
              LineaFinanciera(
                a.fecha,
                'Cobro: ${nombres[a.clienteId] ?? '?'} · ${t.descripcion}',
                a.monto,
                true,
                OrigenLinea.abono,
              ),
        for (final g in d.gastos)
          for (final p in g.pagos)
            if (enMes(p.fecha))
              LineaFinanciera(
                p.fecha,
                '${g is GastoCuotas ? 'Cuota' : 'Gasto fijo'}: ${g.concepto}',
                p.monto,
                false,
                OrigenLinea.gasto,
              ),
      ]..sort((a, b) => b.fecha.compareTo(a.fecha)),
      [
        for (final g in d.gastos)
          if (g.pendienteEnMes(mes) > 0)
            GastoPendiente(g, g.pendienteEnMes(mes)),
      ],
    );
  }
}
