/// Cómo se divide un precio entre clientes (patrón Strategy, como Descuento).
sealed class Reparto {
  const Reparto();

  List<String> get clientes;

  /// Parte de cada cliente, en centavos.
  Map<String, int> partes(int precio);

  bool incluye(String clienteId) => clientes.contains(clienteId);
}

/// Partes iguales. Los centavos que sobran van a los primeros clientes,
/// así la suma siempre da el precio exacto.
class RepartoIgual extends Reparto {
  const RepartoIgual(this.clientes);

  @override
  final List<String> clientes;

  @override
  Map<String, int> partes(int precio) {
    if (clientes.isEmpty) return {};
    final base = precio ~/ clientes.length, resto = precio % clientes.length;
    return {
      for (var i = 0; i < clientes.length; i++)
        clientes[i]: base + (i < resto ? 1 : 0),
    };
  }
}

/// Montos escritos a mano para cada cliente.
class RepartoManual extends Reparto {
  const RepartoManual(this.montos);

  final Map<String, int> montos;

  @override
  List<String> get clientes => montos.keys.toList();

  @override
  Map<String, int> partes(int precio) => montos;

  int get suma => montos.values.fold(0, (s, v) => s + v);
}
