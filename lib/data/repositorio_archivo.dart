import 'dart:convert';
import 'dart:io';

import '../domain/entidades.dart';
import '../domain/repositorio_datos.dart';
import 'json_mapper.dart';

/// Guarda todo en un archivo JSON local.
/// - Escritura atómica: archivo temporal + rename, así un cierre a mitad no lo daña.
/// - Las escrituras van en cola, una a la vez y en orden.
/// - Si el archivo está dañado no se sobrescribe sin antes copiarlo aparte.
class RepositorioArchivo implements RepositorioDatos {
  RepositorioArchivo(this.archivo, {this.mapper = const JsonMapper()});

  final File archivo;
  final JsonMapper mapper;
  Future<void> _cola = Future.value();

  static const _encoder = JsonEncoder.withIndent(' ');

  @override
  Future<Datos?> cargar() async {
    if (!await archivo.exists()) return null;
    try {
      return mapper.datosFromJson(jsonDecode(await archivo.readAsString()));
    } catch (_) {
      final copia =
          '${archivo.path}.danado-${DateTime.now().millisecondsSinceEpoch}';
      await archivo.copy(copia);
      throw DatosDanadosException(copia);
    }
  }

  @override
  Future<void> guardar(Datos datos) {
    // Se serializa ya, con los datos de este momento; se escribe en cola.
    final texto = exportar(datos);
    final escritura = _cola.then((_) async {
      await archivo.parent.create(recursive: true);
      final tmp = File('${archivo.path}.tmp');
      await tmp.writeAsString(texto, flush: true);
      await tmp.rename(archivo.path);
    });
    _cola = escritura.catchError((_) {}); // un fallo no bloquea las siguientes
    return escritura;
  }

  @override
  String exportar(Datos datos) => _encoder.convert(mapper.datosToJson(datos));

  @override
  Datos importar(String texto) {
    try {
      return mapper.datosFromJson(jsonDecode(texto));
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('El archivo no es un respaldo válido ($e)');
    }
  }
}
