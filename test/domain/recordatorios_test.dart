import 'package:control_clientes/domain/entidades.dart';
import 'package:control_clientes/domain/recordatorios.dart';
import 'package:control_clientes/domain/reparto.dart';
import 'package:flutter_test/flutter_test.dart';

Tarea tarea(String desc, DateTime? limite, {bool realizada = false}) => Tarea(
      descripcion: desc,
      precio: 100,
      reparto: const RepartoIgual(['a', 'b']),
      fecha: DateTime(2026),
      fechaLimite: limite,
      realizada: realizada,
    );

void main() {
  final ahora = DateTime(2026, 5, 1, 12);
  const nombres = {'a': 'Ana', 'b': 'Luis'};

  test('avisa 3, 2 y 1 día y 5 y 3 horas antes del plazo', () {
    final limite = DateTime(2026, 5, 10, 18);
    final r = planificarRecordatorios([tarea('Informe', limite)], nombres, ahora);
    expect(r.map((x) => x.cuando), [
      DateTime(2026, 5, 7, 18),
      DateTime(2026, 5, 8, 18),
      DateTime(2026, 5, 9, 18),
      DateTime(2026, 5, 10, 13),
      DateTime(2026, 5, 10, 15),
    ]);
    expect(r.first.titulo, 'Faltan 3 días: Informe');
    expect(r[2].titulo, 'Faltan 1 día: Informe');
    expect(r.last.titulo, 'Faltan 3 horas: Informe');
    expect(r.first.cuerpo, 'Ana, Luis · entrega 10/05 18:00');
  });

  test('no programa avisos que ya pasaron', () {
    // Plazo en 1 día y 4 horas: solo quedan los de 1 día, 5 h y 3 h.
    final r = planificarRecordatorios(
        [tarea('X', ahora.add(const Duration(days: 1, hours: 4)))], nombres, ahora);
    expect(r, hasLength(3));
  });

  test('ignora realizadas, sin plazo y vencidas', () {
    final r = planificarRecordatorios([
      tarea('Hecha', DateTime(2026, 6), realizada: true),
      tarea('Sin plazo', null),
      tarea('Vencida', DateTime(2026, 4, 1)),
    ], nombres, ahora);
    expect(r, isEmpty);
  });

  test('ordena por fecha y respeta el máximo', () {
    final tareas = [
      for (var i = 1; i <= 30; i++) tarea('T$i', ahora.add(Duration(days: 10 + i))),
    ];
    final r = planificarRecordatorios(tareas, nombres, ahora, maximo: 7);
    expect(r, hasLength(7));
    for (var i = 1; i < r.length; i++) {
      expect(r[i].cuando.isBefore(r[i - 1].cuando), isFalse);
    }
    expect(r.first.titulo, contains('T1'));
  });
}
