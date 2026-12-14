import 'dart:io';

import 'package:control_clientes/data/repositorio_archivo.dart';
import 'package:control_clientes/domain/descuento.dart';
import 'package:control_clientes/domain/entidades.dart';
import 'package:control_clientes/domain/gastos.dart';
import 'package:control_clientes/domain/reparto.dart';
import 'package:control_clientes/domain/repositorio_datos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late File archivo;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('repo_test');
    archivo = File('${dir.path}/datos.json');
  });
  tearDown(() => dir.delete(recursive: true));

  test('sin archivo devuelve null', () async {
    expect(await RepositorioArchivo(archivo).cargar(), isNull);
  });

  test('guarda y carga todo (varias escrituras seguidas)', () async {
    final repo = RepositorioArchivo(archivo);
    final ana = Cliente(nombre: 'Ana', descuentoGeneral: const DescuentoPorcentaje(1250));
    final luis = Cliente(nombre: 'Luis');
    final datos = Datos(moneda: 'Bs', clientes: [ana, luis]);
    // Sin await entre escrituras: la cola debe mantener el orden.
    repo.guardar(datos);
    datos.tareas.add(Tarea(
      descripcion: 'Proyecto',
      precio: 2000,
      reparto: RepartoIgual([ana.id, luis.id]),
      fecha: DateTime(2026, 1, 2),
      fechaLimite: DateTime(2026, 1, 9, 17, 30),
      realizada: true,
      subtareas: [
        Subtarea(descripcion: 'Copias', precio: 900, reparto: RepartoManual({ana.id: 400, luis.id: 500}), realizada: true),
      ],
      descuentos: {luis.id: const DescuentoMonto(150)},
      abonos: [Abono(clienteId: ana.id, monto: 100, fecha: DateTime(2026, 5))],
    ));
    datos.gastos.addAll([
      GastoFijo(concepto: 'Luz', montoMensual: 300, desde: DateTime(2026), activo: false),
      GastoCuotas(concepto: 'Moto', total: 9000, numeroCuotas: 3, desde: DateTime(2026, 2))
        ..pagos.add(PagoGasto(monto: 3000, fecha: DateTime(2026, 2, 3))),
    ]);
    await repo.guardar(datos);

    final d = (await RepositorioArchivo(archivo).cargar())!;
    expect(d.moneda, 'Bs');
    expect((d.clientes.first.descuentoGeneral as DescuentoPorcentaje).centesimas, 1250);
    final t = d.tareas.single;
    expect(t.reparto.clientes, [ana.id, luis.id]);
    expect(t.fechaLimite, DateTime(2026, 1, 9, 17, 30));
    expect(t.realizada, isTrue);
    expect(t.subtareas.single.realizada, isTrue);
    expect((t.subtareas.single.reparto as RepartoManual).montos, {ana.id: 400, luis.id: 500});
    expect((t.descuentoDe(luis.id) as DescuentoMonto).centavos, 150);
    expect(t.abonos.single.clienteId, ana.id);
    expect((d.gastos[0] as GastoFijo).activo, isFalse);
    expect((d.gastos[1] as GastoCuotas).pagado, 3000);
    expect(File('${archivo.path}.tmp').existsSync(), isFalse);
  });

  test('migra archivos v1 (tarea de un solo cliente)', () async {
    await archivo.writeAsString('''
{"version":1,"moneda":"\$","clientes":[{"id":"c1","nombre":"Ana"}],
 "tareas":[{"id":"t1","clienteId":"c1","descripcion":"Clase","precio":5000,
   "fecha":"2026-01-01T00:00:00.000","descuento":{"tipo":"porcentaje","valor":1000},
   "abonos":[{"id":"a1","monto":1000,"fecha":"2026-01-02T00:00:00.000"}]}],
 "movimientos":[]}''');
    final d = (await RepositorioArchivo(archivo).cargar())!;
    final t = d.tareas.single;
    expect(t.reparto.clientes, ['c1']);
    expect(t.brutoDe('c1'), 5000);
    expect(t.descuentoDe('c1'), isA<DescuentoPorcentaje>());
    expect(t.abonos.single.clienteId, 'c1');
    expect(d.gastos, isEmpty);
    expect(t.fechaLimite, isNull);
    expect(t.realizada, isFalse);
  });

  test('archivo dañado: se copia aparte y se avisa', () async {
    await archivo.writeAsString('{roto');
    await expectLater(RepositorioArchivo(archivo).cargar(), throwsA(isA<DatosDanadosException>()));
    expect(dir.listSync().where((e) => e.path.contains('.danado-')), isNotEmpty);
  });

  test('importar rechaza archivos que no son respaldo', () {
    final repo = RepositorioArchivo(archivo);
    expect(() => repo.importar('hola'), throwsFormatException);
    expect(() => repo.importar('{"otra": 1}'), throwsFormatException);
    expect(() => repo.importar('{"version":2,"clientes": [{"id": 5}]}'), throwsFormatException);
    expect(() => repo.importar('{"version":99,"clientes": []}'), throwsFormatException);
  });
}
