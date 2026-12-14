import 'dart:convert';

import 'package:control_clientes/application/app_controller.dart';
import 'package:control_clientes/data/json_mapper.dart';
import 'package:control_clientes/domain/entidades.dart';
import 'package:control_clientes/domain/recordatorios.dart';
import 'package:control_clientes/domain/reparto.dart';
import 'package:control_clientes/domain/repositorio_datos.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repositorio en memoria: posible gracias a la interfaz (DIP).
class RepoMemoria implements RepositorioDatos {
  int guardados = 0;
  bool fallar = false;
  static const _mapper = JsonMapper();

  @override
  Future<Datos?> cargar() async => null;

  @override
  Future<void> guardar(Datos d) async {
    if (fallar) throw Exception('disco lleno');
    guardados++;
  }

  @override
  String exportar(Datos d) => jsonEncode(_mapper.datosToJson(d));

  @override
  Datos importar(String t) => _mapper.datosFromJson(jsonDecode(t));
}

/// Captura lo que el controlador pide programar.
class AvisosFalsos implements ServicioRecordatorios {
  List<Recordatorio> ultimo = [];
  int llamadas = 0;
  @override
  Future<void> reprogramar(List<Recordatorio> r) async {
    ultimo = r;
    llamadas++;
  }
}

void main() {
  late RepoMemoria repo;
  late AppController app;

  setUp(() {
    repo = RepoMemoria();
    app = AppController(repo);
  });

  test('cada cambio se guarda', () async {
    final c = Cliente(nombre: 'Ana');
    await app.guardarCliente(c);
    await app.guardarTarea(Tarea(descripcion: 'x', precio: 100, reparto: RepartoIgual([c.id]), fecha: DateTime(2026)));
    expect(repo.guardados, 2);
    expect(app.tareasDe(c.id), hasLength(1));
  });

  test('borrar cliente borra sus tareas', () async {
    final c = Cliente(nombre: 'Ana');
    await app.guardarCliente(c);
    await app.guardarTarea(Tarea(descripcion: 'x', precio: 100, reparto: RepartoIgual([c.id]), fecha: DateTime(2026)));
    await app.borrarCliente(c);
    expect(app.clientes, isEmpty);
    expect(app.tareas, isEmpty);
  });

  test('error al guardar se muestra y se limpia al guardar bien', () async {
    repo.fallar = true;
    await app.guardarCliente(Cliente(nombre: 'Ana'));
    expect(app.error, contains('disco lleno'));
    repo.fallar = false;
    await app.cambiarMoneda('Bs');
    expect(app.error, isNull);
  });

  test('importar inválido no toca los datos actuales', () async {
    await app.guardarCliente(Cliente(nombre: 'Ana'));
    expect(() => app.importar('{"nada": true}'), throwsFormatException);
    expect(app.clientes.single.nombre, 'Ana');
  });

  test('exportar e importar conserva los datos', () async {
    await app.guardarCliente(Cliente(nombre: 'Ana'));
    final copia = app.exportar();
    final otra = AppController(RepoMemoria());
    await otra.importar(copia);
    expect(otra.clientes.single.nombre, 'Ana');
  });

  test('borrar cliente de tarea común: la tarea sigue para los demás', () async {
    final ana = Cliente(nombre: 'Ana'), luis = Cliente(nombre: 'Luis');
    await app.guardarCliente(ana);
    await app.guardarCliente(luis);
    final t = Tarea(descripcion: 'Proyecto', precio: 1000, reparto: RepartoIgual([ana.id, luis.id]), fecha: DateTime(2026));
    await app.guardarTarea(t);
    expect(app.tareasDe(luis.id), hasLength(1));
    await app.borrarCliente(ana);
    expect(app.tareas.single.brutoDe(luis.id), 500);
    expect(app.tareasDe(ana.id), isEmpty);
  });

  test('recordatorios: se reprograman al cambiar tareas y se quitan al marcar realizada', () async {
    final avisos = AvisosFalsos();
    final ahora = DateTime(2026, 5, 1, 12);
    final app = AppController(RepoMemoria(), recordatorios: avisos, reloj: () => ahora);
    await app.cargar();
    expect(avisos.ultimo, isEmpty);

    final c = Cliente(nombre: 'Ana');
    await app.guardarCliente(c);
    final t = Tarea(
        descripcion: 'Informe',
        precio: 100,
        reparto: RepartoIgual([c.id]),
        fecha: ahora,
        fechaLimite: DateTime(2026, 5, 10, 18));
    await app.guardarTarea(t);
    expect(avisos.ultimo, hasLength(5));

    await app.marcarRealizada(t, true);
    expect(avisos.ultimo, isEmpty);

    await app.marcarRealizada(t, false);
    expect(avisos.ultimo, hasLength(5));
    await app.borrarTarea(t);
    expect(avisos.ultimo, isEmpty);
  });

  test('un fallo de notificaciones no rompe el guardado', () async {
    final app = AppController(repo, recordatorios: _AvisosRotos());
    await app.guardarCliente(Cliente(nombre: 'Ana'));
    expect(repo.guardados, 1);
    expect(app.error, isNull);
  });
}

class _AvisosRotos implements ServicioRecordatorios {
  @override
  Future<void> reprogramar(List<Recordatorio> r) => Future.error(Exception('sin permiso'));
}
