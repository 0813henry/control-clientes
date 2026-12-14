import 'entidades.dart';

/// Cuánto antes del plazo se avisa.
const avisosAntesDelPlazo = [
  Duration(days: 3),
  Duration(days: 2),
  Duration(days: 1),
  Duration(hours: 5),
  Duration(hours: 3),
];

class Recordatorio {
  Recordatorio(this.cuando, this.titulo, this.cuerpo);
  final DateTime cuando;
  final String titulo;
  final String cuerpo;
}

/// Puerto (DIP): la app pide "programa estos avisos" sin saber cómo se muestran.
abstract interface class ServicioRecordatorios {
  /// Reemplaza todos los avisos programados por [recordatorios].
  Future<void> reprogramar(List<Recordatorio> recordatorios);
}

/// Lo que la pantalla de Ajustes necesita saber/pedir sobre los avisos.
abstract interface class ControlAvisos {
  /// false = los avisos pueden retrasarse (Android sin permiso de alarmas exactas).
  bool get avisosExactos;

  /// Abre el permiso del sistema. Devuelve si quedó concedido.
  Future<bool> pedirAvisosExactos();
}

String _antes(Duration d) => d.inDays >= 1
    ? (d.inDays == 1 ? '1 día' : '${d.inDays} días')
    : '${d.inHours} horas';

String _fechaHora(DateTime f) =>
    '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')} '
    '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';

/// Avisos futuros de todas las tareas no realizadas con plazo, del más cercano
/// al más lejano. Función pura: fácil de probar.
/// shortcut: se limita a los [maximo] más cercanos (Android admite ~500 alarmas);
/// los demás se programan al abrir la app o al cambiar cualquier dato.
List<Recordatorio> planificarRecordatorios(
  List<Tarea> tareas,
  Map<String, String> nombresClientes,
  DateTime ahora, {
  int maximo = 100,
}) {
  final lista = <Recordatorio>[];
  for (final t in tareas) {
    final limite = t.fechaLimite;
    if (t.realizada || limite == null) continue;
    final clientes = t.clientes
        .map((id) => nombresClientes[id] ?? '?')
        .join(', ');
    for (final d in avisosAntesDelPlazo) {
      final cuando = limite.subtract(d);
      if (!cuando.isAfter(ahora)) continue;
      lista.add(
        Recordatorio(
          cuando,
          'Faltan ${_antes(d)}: ${t.descripcion}',
          '$clientes · entrega ${_fechaHora(limite)}',
        ),
      );
    }
  }
  lista.sort((a, b) => a.cuando.compareTo(b.cuando));
  return lista.take(maximo).toList();
}
