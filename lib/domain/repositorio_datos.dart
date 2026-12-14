import 'entidades.dart';

/// Patrón Repository (y DIP): la lógica depende de esta interfaz, no del
/// archivo. Así se puede cambiar el almacenamiento o usar uno en memoria en pruebas.
abstract interface class RepositorioDatos {
  /// Devuelve null si aún no hay datos guardados.
  /// Lanza [DatosDanadosException] si existen pero no se pueden leer.
  Future<Datos?> cargar();

  Future<void> guardar(Datos datos);

  /// Texto para exportar un respaldo.
  String exportar(Datos datos);

  /// Lanza FormatException si el texto no es un respaldo válido.
  Datos importar(String texto);
}

class DatosDanadosException implements Exception {
  DatosDanadosException(this.copiaDe);
  final String copiaDe;
  @override
  String toString() =>
      'No se pudieron leer los datos guardados. Copia en: $copiaDe';
}
