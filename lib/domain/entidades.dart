import 'descuento.dart';
import 'gastos.dart';
import 'reparto.dart';

// Entidades del negocio. El dinero va en centavos (int) para evitar errores
// de redondeo. No saben nada de cómo se guardan (eso es de la capa data).

int _secuencia = 0;
String nuevoId() => '${DateTime.now().microsecondsSinceEpoch}-${_secuencia++}';

class Cliente {
  Cliente({
    String? id,
    required this.nombre,
    this.telefono = '',
    this.notas = '',
    this.descuentoGeneral = const SinDescuento(),
  }) : id = id ?? nuevoId();

  final String id;
  String nombre;
  String telefono;
  String notas;
  Descuento descuentoGeneral;
}

class Abono {
  Abono({
    String? id,
    required this.clienteId,
    required this.monto,
    required this.fecha,
  }) : id = id ?? nuevoId();
  final String id;
  final String clienteId; // en una tarea común, cada cliente abona su parte
  final int monto;
  final DateTime fecha;
}

/// Algo con precio que se reparte entre uno o varios clientes:
/// la tarea en sí (su precio propio) o cada una de sus subtareas.
abstract class Cargo {
  Cargo({
    required this.descripcion,
    required this.precio,
    required this.reparto,
  });

  String descripcion;
  int precio;
  Reparto reparto;

  int parteDe(String clienteId) => reparto.partes(precio)[clienteId] ?? 0;

  /// Quita al cliente sin cambiar lo que pagan los demás:
  /// sus partes se fijan a mano y el precio baja en lo que pagaba el que sale.
  void quitarCliente(String clienteId) {
    if (!reparto.incluye(clienteId)) return;
    final resto = Map.of(reparto.partes(precio))..remove(clienteId);
    reparto = RepartoManual(resto);
    precio = resto.values.fold(0, (s, v) => s + v);
  }
}

class Subtarea extends Cargo {
  Subtarea({
    String? id,
    required super.descripcion,
    required super.precio,
    required super.reparto,
    this.realizada = false,
  }) : id = id ?? nuevoId();

  final String id;

  /// Lista/hecha, independiente de la tarea principal.
  bool realizada;
}

/// Una tarea con precio propio + subtareas con precio extra. Puede ser común:
/// la tarea o cualquier subtarea puede repartirse entre varios clientes.
class Tarea extends Cargo {
  Tarea({
    String? id,
    required super.descripcion,
    required super.precio,
    required super.reparto,
    required this.fecha,
    this.fechaLimite,
    this.realizada = false,
    List<Subtarea>? subtareas,
    Map<String, Descuento>? descuentos,
    List<Abono>? abonos,
  }) : id = id ?? nuevoId(),
       subtareas = subtareas ?? [],
       descuentos = descuentos ?? {},
       abonos = abonos ?? [];

  final String id;
  DateTime fecha;

  /// Plazo máximo de entrega (fecha y hora). null = sin plazo.
  DateTime? fechaLimite;

  /// Trabajo entregado/hecho. Es distinto de pagado: se controla aparte.
  bool realizada;
  final List<Subtarea> subtareas;

  /// Descuento individual de cada cliente sobre su parte.
  final Map<String, Descuento> descuentos;
  final List<Abono> abonos;

  /// Todos los clientes que participan en la tarea o en alguna subtarea.
  Set<String> get clientes => {
    ...reparto.clientes,
    for (final s in subtareas) ...s.reparto.clientes,
  };

  bool participa(String clienteId) => clientes.contains(clienteId);

  int get subtareasListas => subtareas.where((s) => s.realizada).length;
  bool get esComun => clientes.length > 1;

  /// Lo que le toca al cliente antes de descuentos: su parte de la tarea + de sus subtareas.
  int brutoDe(String clienteId) =>
      parteDe(clienteId) +
      subtareas.fold(0, (s, st) => s + st.parteDe(clienteId));

  Descuento descuentoDe(String clienteId) =>
      descuentos[clienteId] ?? const SinDescuento();

  int abonadoPor(String clienteId) => abonos
      .where((a) => a.clienteId == clienteId)
      .fold(0, (s, a) => s + a.monto);

  /// Saca al cliente de la tarea y de sus subtareas, con su descuento y abonos.
  void quitarClienteDeTodo(String clienteId) {
    quitarCliente(clienteId);
    for (final s in subtareas) {
      s.quitarCliente(clienteId);
    }
    subtareas.removeWhere((s) => s.reparto.clientes.isEmpty);
    descuentos.remove(clienteId);
    abonos.removeWhere((a) => a.clienteId == clienteId);
  }
}

enum TipoMovimiento { ingreso, egreso }

class Movimiento {
  Movimiento({
    String? id,
    required this.tipo,
    required this.concepto,
    required this.monto,
    required this.fecha,
  }) : id = id ?? nuevoId();

  final String id;
  TipoMovimiento tipo;
  String concepto;
  int monto;
  DateTime fecha;
}

/// Apariencia elegida: seguir al sistema o forzar claro/oscuro.
enum PreferenciaTema { sistema, claro, oscuro }

/// Foto completa de los datos: lo que el repositorio carga y guarda.
class Datos {
  Datos({
    List<Cliente>? clientes,
    List<Tarea>? tareas,
    List<Movimiento>? movimientos,
    List<Gasto>? gastos,
    this.moneda = r'$',
    this.tema = PreferenciaTema.sistema,
  }) : clientes = clientes ?? [],
       tareas = tareas ?? [],
       movimientos = movimientos ?? [],
       gastos = gastos ?? [];

  final List<Cliente> clientes;
  final List<Tarea> tareas;
  final List<Movimiento> movimientos;
  final List<Gasto> gastos;
  String moneda;
  PreferenciaTema tema;
}
