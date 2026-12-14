import 'package:control_clientes/application/app_controller.dart';
import 'package:control_clientes/domain/entidades.dart';
import 'package:control_clientes/domain/gastos.dart';
import 'package:control_clientes/domain/reparto.dart';
import 'package:control_clientes/presentation/app.dart';
import 'package:control_clientes/presentation/comun/app_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../application/app_controller_test.dart' show RepoMemoria;

Future<AppController> abrir(WidgetTester t) async {
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  final app = AppController(RepoMemoria());
  await t.pumpWidget(AppScope(controller: app, child: const App()));
  return app;
}

void main() {
  testWidgets('cliente con descuento general, tarea, y ver el total', (t) async {
    final app = await abrir(t);

    await t.tap(find.text('Cliente'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Nombre'), 'Ana');
    await t.tap(find.text('%'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Porcentaje'), '10');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('Ana'), findsOneWidget);

    await t.tap(find.text('Ana'));
    await t.pumpAndSettle();
    await t.tap(find.text('Tarea'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Descripción del trabajo'), 'Clase');
    await t.enterText(find.widgetWithText(TextFormField, 'Precio de la tarea'), '200');
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Guardar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();

    expect(app.resumen(app.clientes.single).total, 18000); // 200 - 10 %
    expect(find.textContaining('180,00'), findsWidgets);
  });

  testWidgets('tarea común entre dos clientes aparece en ambos', (t) async {
    final app = await abrir(t);
    final ana = Cliente(nombre: 'Ana'), luis = Cliente(nombre: 'Luis');
    await app.guardarCliente(ana);
    await app.guardarCliente(luis);
    await t.pumpAndSettle();

    await t.tap(find.text('Ana'));
    await t.pumpAndSettle();
    await t.tap(find.text('Tarea'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Descripción del trabajo'), 'Proyecto');
    await t.enterText(find.widgetWithText(TextFormField, 'Precio de la tarea'), '100');
    await t.tap(find.widgetWithText(FilterChip, 'Luis'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Guardar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();

    expect(find.text('Común'), findsOneWidget);
    expect(app.resumen(ana).total, 5000);
    expect(app.resumen(luis).total, 5000);
  });

  testWidgets('gasto en cuotas: crear y pagar una cuota', (t) async {
    final app = await abrir(t);
    await t.tap(find.text('Finanzas'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(Tab, 'Gastos fijos y cuotas'));
    await t.pumpAndSettle();
    await t.tap(find.text('Gasto'));
    await t.pumpAndSettle();

    await t.tap(find.text('En cuotas'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextFormField, 'Concepto'), 'Moto');
    await t.enterText(find.widgetWithText(TextFormField, 'Total a pagar'), '300');
    await t.enterText(find.widgetWithText(TextFormField, 'Número de cuotas'), '3');
    await t.pumpAndSettle();
    expect(find.textContaining('Cuota: \$ 100,00'), findsOneWidget);
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();

    await t.tap(find.text('Moto'));
    await t.pumpAndSettle();
    await t.tap(find.text('Pagar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Registrar pago'));
    await t.pumpAndSettle();

    final g = app.gastos.single as GastoCuotas;
    expect(g.pagado, 10000);
    expect(g.cuotasPagadas, 1);
  });

  testWidgets('balance muestra gasto fijo sin pagar y permite pagarlo', (t) async {
    final app = await abrir(t);
    await app.guardarGasto(GastoFijo(concepto: 'Internet', montoMensual: 5000, desde: DateTime.now()));
    await t.tap(find.text('Finanzas'));
    await t.pumpAndSettle();

    expect(find.text('Por pagar este mes'), findsOneWidget);
    expect(find.text('Internet'), findsOneWidget);
    expect(find.textContaining('50,00'), findsWidgets);

    await t.tap(find.widgetWithText(FilledButton, 'Pagar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Registrar pago'));
    await t.pumpAndSettle();

    expect(find.text('Por pagar este mes'), findsNothing);
    expect(find.text('Gasto fijo: Internet'), findsOneWidget);
    expect(app.resumenDelMes(DateTime.now()).gastosProgramados, 5000);
  });

  testWidgets('agenda agrupa por plazo y permite marcar realizada', (t) async {
    final app = await abrir(t);
    final ana = Cliente(nombre: 'Ana');
    await app.guardarCliente(ana);
    final ahora = DateTime.now();
    Tarea nueva(String d, DateTime? l) =>
        Tarea(descripcion: d, precio: 100, reparto: RepartoIgual([ana.id]), fecha: ahora, fechaLimite: l);
    await app.guardarTarea(nueva('Atrasada', ahora.subtract(const Duration(hours: 2))));
    await app.guardarTarea(nueva('Urgente', ahora.add(const Duration(hours: 4))));
    await app.guardarTarea(nueva('Lejana', ahora.add(const Duration(days: 9))));
    await t.pumpAndSettle();

    expect(find.text('2'), findsOneWidget); // contador: vencida + urgente
    await t.tap(find.text('Agenda'));
    await t.pumpAndSettle();
    expect(find.text('Vencidas (1)'), findsOneWidget);
    expect(find.text('Vencen en menos de 24 horas (1)'), findsOneWidget);
    expect(find.text('Próximas (1)'), findsOneWidget);

    await t.tap(find.byType(Checkbox).first); // marca "Atrasada" como realizada
    await t.pumpAndSettle();
    expect(find.text('Vencidas (1)'), findsNothing);
    expect(app.tareas.firstWhere((x) => x.descripcion == 'Atrasada').realizada, isTrue);
  });

  testWidgets('subtareas: se ven en la agenda y se marcan como listas aparte', (t) async {
    final app = await abrir(t);
    final ana = Cliente(nombre: 'Ana');
    await app.guardarCliente(ana);
    final tarea = Tarea(
      descripcion: 'Proyecto',
      precio: 100,
      reparto: RepartoIgual([ana.id]),
      fecha: DateTime.now(),
      subtareas: [
        Subtarea(descripcion: 'Portada', precio: 10, reparto: RepartoIgual([ana.id])),
        Subtarea(descripcion: 'Índice', precio: 10, reparto: RepartoIgual([ana.id])),
      ],
    );
    await app.guardarTarea(tarea);
    await t.pumpAndSettle();
    await t.tap(find.text('Agenda'));
    await t.pumpAndSettle();

    expect(find.text('Subtareas (0/2 listas)'), findsOneWidget);
    await t.tap(find.widgetWithText(CheckboxListTile, 'Portada'));
    await t.pumpAndSettle();

    expect(tarea.subtareas.first.realizada, isTrue);
    expect(tarea.realizada, isFalse); // la tarea principal no cambia
    expect(find.text('Subtareas (1/2 listas)'), findsOneWidget);
    expect(find.text('Subtareas 1/2'), findsOneWidget);
  });
}
