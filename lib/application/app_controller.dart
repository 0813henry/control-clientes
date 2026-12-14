import 'package:flutter/foundation.dart';

import '../domain/calculadora_cobros.dart';
import '../domain/entidades.dart';
import '../domain/gastos.dart';
import '../domain/recordatorios.dart';
import '../domain/repositorio_datos.dart';
import '../domain/resumen_financiero.dart';

/// Estado de la app (patrón Observer vía ChangeNotifier).
/// Coordina: recibe acciones de la UI, actualiza los datos y pide al
/// repositorio que los guarde. No sabe dónde ni cómo se guardan (DIP).
class AppController extends ChangeNotifier {
  AppController(
    this._repo, {
    this.calculadora = const CalculadoraCobros(),
    this.recordatorios,
    DateTime Function()? reloj,
  }) : _reloj = reloj ?? DateTime.now;

  final RepositorioDatos _repo;
  final CalculadoraCobros calculadora;

  /// Opcional: sin él (pruebas, plataformas sin soporte) no hay notificaciones.
  final ServicioRecordatorios? recordatorios;
  final DateTime Function() _reloj;
  Datos _datos = Datos();

  String? _errorCarga, _errorGuardado;

  /// Error a mostrar en pantalla (el de guardado tiene prioridad).
  String? get error => _errorGuardado ?? _errorCarga;

  List<Cliente> get clientes => List.unmodifiable(_datos.clientes);
  List<Tarea> get tareas => List.unmodifiable(_datos.tareas);
  List<Movimiento> get movimientos => List.unmodifiable(_datos.movimientos);
  String get moneda => _datos.moneda;
  PreferenciaTema get tema => _datos.tema;

  Future<void> cargar() async {
    try {
      _datos = await _repo.cargar() ?? Datos();
    } on DatosDanadosException catch (e) {
      _errorCarga = e.toString();
    }
    notifyListeners();
    await reprogramarAvisos();
  }

  Future<void> _cambio() async {
    notifyListeners();
    try {
      await _repo.guardar(_datos);
      _errorGuardado = null;
    } catch (e) {
      _errorGuardado = 'Error al guardar: $e';
    }
    notifyListeners();
    await reprogramarAvisos();
  }

  /// Los avisos se recalculan desde cero tras cada cambio: así nunca quedan
  /// avisos de tareas borradas, realizadas o con el plazo cambiado.
  Future<void> reprogramarAvisos() async {
    final servicio = recordatorios;
    if (servicio == null) return;
    final nombres = {for (final c in _datos.clientes) c.id: c.nombre};
    try {
      await servicio.reprogramar(
        planificarRecordatorios(_datos.tareas, nombres, _reloj()),
      );
    } catch (e) {
      // Un fallo de notificaciones no debe impedir usar la app ni guardar datos.
      debugPrint('No se pudieron programar los recordatorios: $e');
    }
  }

  // ---- Consultas ----

  Cliente? cliente(String id) =>
      _datos.clientes.where((c) => c.id == id).firstOrNull;

  /// Tareas en las que participa el cliente (propias o comunes).
  List<Tarea> tareasDe(String clienteId) =>
      _datos.tareas.where((t) => t.participa(clienteId)).toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  List<Gasto> get gastos => List.unmodifiable(_datos.gastos);

  ResumenCliente resumen(Cliente c) => calculadora.resumir(c, tareasDe(c.id));

  ResumenFinanciero resumenDelMes(DateTime mes) =>
      ResumenFinanciero.delMes(mes, _datos);

  DateTime get ahora => _reloj();

  // ---- Clientes ----

  Future<void> guardarCliente(Cliente c) {
    if (!_datos.clientes.contains(c)) _datos.clientes.add(c);
    _datos.clientes.sort(
      (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
    );
    return _cambio();
  }

  /// Borra el cliente. En tareas comunes solo sale él: los demás siguen
  /// pagando lo mismo. Las tareas que se quedan sin clientes se eliminan.
  Future<void> borrarCliente(Cliente c) {
    _datos.clientes.remove(c);
    for (final t in _datos.tareas) {
      t.quitarClienteDeTodo(c.id);
    }
    _datos.tareas.removeWhere((t) => t.clientes.isEmpty);
    return _cambio();
  }

  // ---- Tareas y abonos ----

  Future<void> guardarTarea(Tarea t) {
    if (!_datos.tareas.contains(t)) _datos.tareas.add(t);
    return _cambio();
  }

  Future<void> marcarRealizada(Tarea t, bool realizada) {
    t.realizada = realizada;
    return _cambio();
  }

  Future<void> marcarSubtarea(Subtarea s, bool realizada) {
    s.realizada = realizada;
    return _cambio();
  }

  Future<void> borrarTarea(Tarea t) {
    _datos.tareas.remove(t);
    return _cambio();
  }

  Future<void> agregarAbono(Tarea t, Abono a) {
    t.abonos.add(a);
    return _cambio();
  }

  Future<void> borrarAbono(Tarea t, Abono a) {
    t.abonos.remove(a);
    return _cambio();
  }

  // ---- Movimientos ----

  Future<void> guardarMovimiento(Movimiento m) {
    if (!_datos.movimientos.contains(m)) _datos.movimientos.add(m);
    return _cambio();
  }

  Future<void> borrarMovimiento(Movimiento m) {
    _datos.movimientos.remove(m);
    return _cambio();
  }

  // ---- Gastos fijos y en cuotas ----

  Future<void> guardarGasto(Gasto g) {
    if (!_datos.gastos.contains(g)) _datos.gastos.add(g);
    _datos.gastos.sort(
      (a, b) => a.concepto.toLowerCase().compareTo(b.concepto.toLowerCase()),
    );
    return _cambio();
  }

  Future<void> borrarGasto(Gasto g) {
    _datos.gastos.remove(g);
    return _cambio();
  }

  Future<void> pagarGasto(Gasto g, PagoGasto p) {
    g.pagos.add(p);
    return _cambio();
  }

  Future<void> borrarPagoGasto(Gasto g, PagoGasto p) {
    g.pagos.remove(p);
    return _cambio();
  }

  // ---- Ajustes y respaldo ----

  Future<void> cambiarMoneda(String m) {
    _datos.moneda = m;
    return _cambio();
  }

  Future<void> cambiarTema(PreferenciaTema t) {
    _datos.tema = t;
    return _cambio();
  }

  String exportar() => _repo.exportar(_datos);

  /// Valida todo el archivo antes de reemplazar: si es inválido, los datos
  /// actuales no se tocan (lanza FormatException).
  Future<void> importar(String texto) {
    _datos = _repo.importar(texto);
    return _cambio();
  }
}
