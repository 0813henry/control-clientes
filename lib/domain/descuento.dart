/// Patrón Strategy: cada tipo de descuento sabe calcularse a sí mismo.
/// Para agregar un tipo nuevo se crea otra subclase; las demás no cambian.
sealed class Descuento {
  const Descuento();

  /// Cuánto se descuenta de [base] (en centavos). Nunca negativo ni mayor que la base.
  int sobre(int base) => base <= 0 ? 0 : calcular(base).clamp(0, base);

  int calcular(int base);

  bool get activo;
}

class SinDescuento extends Descuento {
  const SinDescuento();
  @override
  int calcular(int base) => 0;
  @override
  bool get activo => false;
}

class DescuentoPorcentaje extends Descuento {
  /// [centesimas] de %: 1250 = 12,5 %.
  const DescuentoPorcentaje(this.centesimas);
  final int centesimas;
  @override
  int calcular(int base) => (base * centesimas / 10000).round();
  @override
  bool get activo => centesimas > 0;
}

class DescuentoMonto extends Descuento {
  const DescuentoMonto(this.centavos);
  final int centavos;
  @override
  int calcular(int base) => centavos;
  @override
  bool get activo => centavos > 0;
}
