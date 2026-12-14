import 'entidades.dart';

enum EstadoPago { pendiente, parcial, pagado }

/// Una tarea vista desde un cliente: solo su parte, su descuento y sus abonos.
class DetalleTarea {
  DetalleTarea(this.tarea, this.clienteId, this.descGeneral);
  final Tarea tarea;
  final String clienteId;

  /// Parte del descuento general del cliente que le toca a esta tarea.
  final int descGeneral;

  int get bruto => tarea.brutoDe(clienteId);
  int get descIndividual => tarea.descuentoDe(clienteId).sobre(bruto);
  int get neto => bruto - descIndividual;
  int get total => neto - descGeneral;
  int get abonado => tarea.abonadoPor(clienteId);
  int get saldo => total - abonado;
  EstadoPago get estado => saldo <= 0
      ? EstadoPago.pagado
      : abonado > 0
      ? EstadoPago.parcial
      : EstadoPago.pendiente;
}

class ResumenCliente {
  ResumenCliente(this.detalles, this.descGeneral);
  final List<DetalleTarea> detalles;
  final int descGeneral;

  int _suma(int Function(DetalleTarea) f) =>
      detalles.fold(0, (s, d) => s + f(d));
  int get subtotal => _suma((d) => d.bruto);
  int get descIndividual => _suma((d) => d.descIndividual);
  int get total => _suma((d) => d.total);
  int get abonado => _suma((d) => d.abonado);
  int get saldo => total - abonado;
}

/// Servicio de dominio puro (sin estado ni E/S): fácil de probar.
/// Regla de negocio, por cliente: primero el descuento individual de cada
/// tarea sobre su parte, luego el general del cliente sobre la suma ya descontada.
class CalculadoraCobros {
  const CalculadoraCobros();

  ResumenCliente resumir(Cliente cliente, List<Tarea> tareas) {
    final propias = tareas.where((t) => t.participa(cliente.id)).toList();
    final netos = [
      for (final t in propias) DetalleTarea(t, cliente.id, 0).neto,
    ];
    final suma = netos.fold(0, (s, n) => s + n);
    final dg = cliente.descuentoGeneral.sobre(suma);
    // El general se reparte por proporción del neto. El reparto acumulado
    // garantiza que las partes sumen exactamente dg, sin perder centavos.
    final detalles = <DetalleTarea>[];
    var acumulado = 0, asignadoPrevio = 0;
    for (var i = 0; i < propias.length; i++) {
      acumulado += netos[i];
      final asignado = suma == 0 ? 0 : (dg * (acumulado / suma)).floor();
      detalles.add(
        DetalleTarea(propias[i], cliente.id, asignado - asignadoPrevio),
      );
      asignadoPrevio = asignado;
    }
    return ResumenCliente(detalles, dg);
  }
}
