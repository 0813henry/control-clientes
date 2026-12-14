import 'package:control_clientes/presentation/comun/formato.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('leerCantidad acepta formatos comunes', () {
    expect(leerCantidad('1234.5'), 123450);
    expect(leerCantidad('1.234,50'), 123450);
    expect(leerCantidad('1,234.50'), 123450);
    expect(leerCantidad('12,5'), 1250);
    expect(leerCantidad('1.000'), 100000);
    expect(leerCantidad(r'$ 20'), 2000);
    expect(leerCantidad('abc'), isNull);
    // Antes cerraba la app: número demasiado grande.
    expect(leerCantidad('99999999999999999999999'), isNull);
  });

  test('formatoNumero', () {
    expect(formatoNumero(123456, decimalesFijos: true), '1.234,56');
    expect(formatoNumero(1250), '12,5');
    expect(formatoNumero(-500, decimalesFijos: true), '-5,00');
  });
}
