import 'package:control_clientes/domain/calculadora_cobros.dart';
import 'package:control_clientes/domain/descuento.dart';
import 'package:control_clientes/domain/entidades.dart';
import 'package:control_clientes/domain/gastos.dart';
import 'package:control_clientes/domain/reparto.dart';
import 'package:control_clientes/domain/resumen_financiero.dart';
import 'package:flutter_test/flutter_test.dart';

Tarea tarea(int precio, {Reparto reparto = const RepartoIgual(['c']), Map<String, Descuento>? desc}) =>
    Tarea(descripcion: 'x', precio: precio, reparto: reparto, fecha: DateTime(2026), descuentos: desc);

Abono abono(int monto, {String c = 'c', DateTime? f}) =>
    Abono(clienteId: c, monto: monto, fecha: f ?? DateTime(2026));

void main() {
  const calc = CalculadoraCobros();
  final ana = Cliente(id: 'c', nombre: 'Ana');

  group('CalculadoraCobros', () {
    test('individual primero, general sobre lo ya descontado', () {
      // A=100 con 10% -> 90; B=50; neto 140; general 20% -> 28; total 112.
      final c = Cliente(id: 'c', nombre: 'Ana', descuentoGeneral: const DescuentoPorcentaje(2000));
      final r = calc.resumir(c, [
        tarea(10000, desc: {'c': const DescuentoPorcentaje(1000)}),
        tarea(5000),
      ]);
      expect(r.subtotal, 15000);
      expect(r.descIndividual, 1000);
      expect(r.descGeneral, 2800);
      expect(r.total, 11200);
    });

    test('general por cantidad se reparte sin perder centavos', () {
      final c = Cliente(id: 'c', nombre: 'Ana', descuentoGeneral: const DescuentoMonto(1000));
      final r = calc.resumir(c, [tarea(3333), tarea(3333), tarea(3334)]);
      expect(r.total, 9000);
      expect(r.detalles.fold(0, (s, d) => s + d.descGeneral), 1000);
      for (final d in r.detalles) {
        expect(d.descGeneral, inInclusiveRange(0, d.neto));
      }
    });

    test('sin tareas no falla', () {
      final c = Cliente(id: 'c', nombre: 'Ana', descuentoGeneral: const DescuentoMonto(1000));
      expect(calc.resumir(c, []).total, 0);
    });

    test('abonos cambian el estado', () {
      final t = tarea(10000);
      EstadoPago estado() => calc.resumir(ana, [t]).detalles.single.estado;
      expect(estado(), EstadoPago.pendiente);
      t.abonos.add(abono(4000));
      expect(estado(), EstadoPago.parcial);
      expect(calc.resumir(ana, [t]).saldo, 6000);
      t.abonos.add(abono(6000));
      expect(estado(), EstadoPago.pagado);
    });
  });

  group('Tareas comunes y subtareas', () {
    final luis = Cliente(id: 'l', nombre: 'Luis');

    test('reparto igual: los centavos sobrantes no se pierden', () {
      final p = const RepartoIgual(['a', 'b', 'c']).partes(1000);
      expect(p.values.fold(0, (s, v) => s + v), 1000);
      expect(p, {'a': 334, 'b': 333, 'c': 333});
    });

    test('precio propio + subtareas, cada una con sus clientes', () {
      // Tarea 100 entre Ana y Luis (50/50); subtarea 30 solo Ana; subtarea 40 manual 10/30.
      final t = tarea(10000, reparto: const RepartoIgual(['c', 'l']))
        ..subtareas.addAll([
          Subtarea(descripcion: 'Extra', precio: 3000, reparto: const RepartoIgual(['c'])),
          Subtarea(
              descripcion: 'Impresión',
              precio: 4000,
              reparto: const RepartoManual({'c': 1000, 'l': 3000})),
        ]);
      expect(t.esComun, isTrue);
      expect(t.brutoDe('c'), 5000 + 3000 + 1000);
      expect(t.brutoDe('l'), 5000 + 3000);
      // Lo de todos suma el precio completo de la tarea + subtareas.
      expect(t.brutoDe('c') + t.brutoDe('l'), 10000 + 3000 + 4000);
    });

    test('descuento y abonos son de cada cliente por aparte', () {
      final t = tarea(10000,
          reparto: const RepartoIgual(['c', 'l']), desc: {'c': const DescuentoPorcentaje(5000)})
        ..abonos.add(abono(2000, c: 'l'));
      final rAna = calc.resumir(ana, [t]).detalles.single;
      final rLuis = calc.resumir(luis, [t]).detalles.single;
      expect(rAna.total, 2500); // 5000 - 50 %
      expect(rAna.abonado, 0);
      expect(rLuis.total, 5000);
      expect(rLuis.saldo, 3000);
    });

    test('subtarea compartida con alguien que no está en la tarea', () {
      final t = tarea(10000)
        ..subtareas.add(Subtarea(
            descripcion: 'Copias', precio: 2000, reparto: const RepartoIgual(['c', 'l'])));
      expect(calc.resumir(luis, [t]).total, 1000);
      expect(calc.resumir(ana, [t]).total, 11000);
    });

    test('quitar un cliente no cambia lo que pagan los demás', () {
      final t = tarea(9000, reparto: const RepartoIgual(['a', 'b', 'c']))
        ..subtareas.add(
            Subtarea(descripcion: 's', precio: 3000, reparto: const RepartoIgual(['a', 'c'])))
        ..abonos.add(abono(100, c: 'c'));
      final antesA = t.brutoDe('a'), antesB = t.brutoDe('b');
      t.quitarClienteDeTodo('c');
      expect(t.brutoDe('a'), antesA);
      expect(t.brutoDe('b'), antesB);
      expect(t.participa('c'), isFalse);
      expect(t.abonos, isEmpty);
      expect(t.precio, 6000);
    });
  });

  group('Gastos', () {
    test('cuotas: cuota redondeada hacia arriba, abonos y fin', () {
      final g = GastoCuotas(concepto: 'Moto', total: 10000, numeroCuotas: 3, desde: DateTime(2026, 1));
      expect(g.cuota, 3334);
      expect(g.pendienteEnMes(DateTime(2026, 1)), 3334);
      g.pagos.add(PagoGasto(monto: 3334, fecha: DateTime(2026, 1, 5)));
      expect(g.pendienteEnMes(DateTime(2026, 1)), 0);
      expect(g.cuotasPagadas, 1);
      g.pagos.add(PagoGasto(monto: 1000, fecha: DateTime(2026, 2, 5))); // abono
      expect(g.restante, 10000 - 4334);
      expect(g.pendienteEnMes(DateTime(2026, 2)), 2334);
      g.pagos.add(PagoGasto(monto: g.restante, fecha: DateTime(2026, 3, 1)));
      expect(g.terminado, isTrue);
      expect(g.visibleEn(DateTime(2026, 4)), isFalse);
      expect(g.pendienteEnMes(DateTime(2026, 4)), 0);
    });

    test('fijo: no aplica antes de empezar ni desactivado', () {
      final g = GastoFijo(concepto: 'Luz', montoMensual: 5000, desde: DateTime(2026, 3, 15));
      expect(g.pendienteEnMes(DateTime(2026, 2)), 0);
      expect(g.pendienteEnMes(DateTime(2026, 3)), 5000);
      g.pagos.add(PagoGasto(monto: 2000, fecha: DateTime(2026, 3, 20)));
      expect(g.pendienteEnMes(DateTime(2026, 3)), 3000);
      g.activo = false;
      expect(g.pendienteEnMes(DateTime(2026, 4)), 0);
      expect(g.visibleEn(DateTime(2026, 3)), isTrue); // conserva su historial
      expect(g.visibleEn(DateTime(2026, 4)), isFalse);
    });
  });

  test('un descuento nunca supera la base', () {
    expect(const DescuentoMonto(99999).sobre(500), 500);
    expect(const DescuentoPorcentaje(10000).sobre(500), 500);
    expect(const SinDescuento().sobre(500), 0);
  });

  test('ResumenFinanciero: abonos, gastos y movimientos del mes', () {
    final t = tarea(5000)
      ..abonos.addAll([abono(2000, f: DateTime(2026, 3, 10)), abono(1000, f: DateTime(2026, 4, 1))]);
    final luz = GastoFijo(concepto: 'Luz', montoMensual: 500, desde: DateTime(2026))
      ..pagos.add(PagoGasto(monto: 500, fecha: DateTime(2026, 3, 2)));
    final datos = Datos(
      clientes: [ana],
      tareas: [t],
      gastos: [luz],
      movimientos: [
        Movimiento(tipo: TipoMovimiento.egreso, concepto: 'Taxi', monto: 700, fecha: DateTime(2026, 3, 5)),
        Movimiento(tipo: TipoMovimiento.ingreso, concepto: 'Venta', monto: 300, fecha: DateTime(2026, 3, 6)),
      ],
    );
    final r = ResumenFinanciero.delMes(DateTime(2026, 3), datos);
    expect(r.cobros, 2000);
    expect(r.otrosIngresos, 300);
    expect(r.gastosProgramados, 500);
    expect(r.otrosEgresos, 700);
    expect(r.balance, 2000 + 300 - 500 - 700);
    expect(r.lineas.any((l) => l.concepto.contains('Ana')), isTrue);
  });

  test('ResumenFinanciero: gastos sin pagar aparecen como pendientes', () {
    final internet = GastoFijo(concepto: 'Internet', montoMensual: 800, desde: DateTime(2026));
    final moto = GastoCuotas(concepto: 'Moto', total: 3000, numeroCuotas: 3, desde: DateTime(2026))
      ..pagos.add(PagoGasto(monto: 400, fecha: DateTime(2026, 3, 1))); // abono parcial
    final r = ResumenFinanciero.delMes(DateTime(2026, 3), Datos(gastos: [internet, moto]));
    expect(r.pendientes.map((p) => p.gasto.concepto), ['Internet', 'Moto']);
    expect(r.porPagar, 800 + 600);
    expect(r.gastosProgramados, 400);
    expect(r.balanceProyectado, -400 - 1400);
  });
}
