import '../../domain/descuento.dart';

/// 123456 -> "1.234,56"; 1250 -> "12,5"; 1000 -> "10".
String formatoNumero(int centesimas, {bool decimalesFijos = false}) {
  final v = centesimas.abs();
  final miles = (v ~/ 100)
      .toString()
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  var dec = (v % 100).toString().padLeft(2, '0');
  if (!decimalesFijos) dec = dec.replaceAll(RegExp(r'0+$'), '');
  return '${centesimas < 0 ? '-' : ''}$miles${dec.isEmpty ? '' : ',$dec'}';
}

String formatoDinero(int centavos, String moneda) =>
    '$moneda ${formatoNumero(centavos, decimalesFijos: true)}';

String formatoDescuento(Descuento d, String moneda) => switch (d) {
      SinDescuento() => 'Sin descuento',
      DescuentoPorcentaje(:final centesimas) => '${formatoNumero(centesimas)} %',
      DescuentoMonto(:final centavos) => formatoDinero(centavos, moneda),
    };

/// Acepta "1234.5", "1.234,50", "1,234.50", "12,5". Devuelve centésimas o null.
int? leerCantidad(String texto) {
  final s = texto.replaceAll(RegExp(r'[^\d.,]'), '');
  if (s.isEmpty) return null;
  final ultimo = s.lastIndexOf(RegExp(r'[.,]'));
  var entero = s, dec = '';
  // 1-2 dígitos tras el último separador = decimales; 3 = separador de miles.
  if (ultimo >= 0 && s.length - ultimo - 1 <= 2) {
    entero = s.substring(0, ultimo);
    dec = s.substring(ultimo + 1);
  }
  entero = entero.replaceAll(RegExp(r'[.,]'), '');
  if (entero.isEmpty && dec.isEmpty) return null;
  if (entero.length > 13) return null; // evita desbordar int
  return (int.tryParse(entero.isEmpty ? '0' : entero) ?? 0) * 100 +
      int.parse(dec.padRight(2, '0'));
}

String formatoFecha(DateTime f) =>
    '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';

const meses = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio',
  'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
];

String formatoFechaHora(DateTime f) =>
    '${formatoFecha(f)} ${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';

/// "en 2 días 3 h", "en 45 min", "venció hace 5 h".
String formatoRestante(DateTime limite, DateTime ahora) {
  final d = limite.difference(ahora);
  final a = d.abs();
  final texto = a.inDays >= 1
      ? '${a.inDays} día${a.inDays == 1 ? '' : 's'}${a.inHours % 24 > 0 ? ' ${a.inHours % 24} h' : ''}'
      : a.inHours >= 1
          ? '${a.inHours} h${a.inMinutes % 60 > 0 ? ' ${a.inMinutes % 60} min' : ''}'
          : '${a.inMinutes} min';
  return d.isNegative ? 'venció hace $texto' : 'en $texto';
}
