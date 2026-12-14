import 'package:flutter/material.dart';

import '../../domain/entidades.dart';
import '../../domain/gastos.dart';
import '../gastos/dialogo_pago_gasto.dart';
import '../../domain/resumen_financiero.dart';
import '../comun/app_scope.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';
import '../gastos/form_gasto_page.dart';
import '../gastos/gastos_tab.dart';
import 'dialogo_movimiento.dart';

/// Finanzas del mes: pestaña de movimientos (balance) y de gastos fijos/cuotas.
class FinanzasPage extends StatefulWidget {
  const FinanzasPage({super.key});
  @override
  State<FinanzasPage> createState() => _FinanzasPageState();
}

class _FinanzasPageState extends State<FinanzasPage> with SingleTickerProviderStateMixin {
  DateTime mes = DateTime(DateTime.now().year, DateTime.now().month);
  late final tabs = TabController(length: 2, vsync: this)..addListener(() => setState(() {}));

  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enGastos = tabs.index == 1;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Finanzas'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(96),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(
                tooltip: 'Mes anterior',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() => mes = DateTime(mes.year, mes.month - 1)),
              ),
              Text('${meses[mes.month - 1]} ${mes.year}',
                  style: Theme.of(context).textTheme.titleMedium),
              IconButton(
                tooltip: 'Mes siguiente',
                icon: const Icon(Icons.chevron_right),
                onPressed: () => setState(() => mes = DateTime(mes.year, mes.month + 1)),
              ),
            ]),
            TabBar(controller: tabs, tabs: const [
              Tab(text: 'Balance'),
              Tab(text: 'Gastos fijos y cuotas'),
            ]),
          ]),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null, // varias pestañas con FAB en la misma ruta
        icon: const Icon(Icons.add),
        label: Text(enGastos ? 'Gasto' : 'Movimiento'),
        onPressed: () => enGastos
            ? Navigator.push(context, MaterialPageRoute(builder: (_) => const FormGastoPage()))
            : _editarMovimiento(context, null),
      ),
      body: TabBarView(controller: tabs, children: [
        _Balance(mes: mes, onEditar: (mv) => _editarMovimiento(context, mv)),
        GastosTab(mes: mes),
      ]),
    );
  }

  Future<void> _editarMovimiento(BuildContext context, Movimiento? mv) async {
    final app = AppScope.of(context);
    final r = await pedirMovimiento(context, mv, app.moneda);
    switch (r) {
      case GuardarMovimiento(:final movimiento):
        app.guardarMovimiento(movimiento);
      case BorrarMovimiento(:final movimiento):
        if (context.mounted &&
            await confirmar(context, 'Eliminar movimiento', '¿Eliminar "${movimiento.concepto}"?')) {
          app.borrarMovimiento(movimiento);
        }
      case null:
        break;
    }
  }
}

class _Balance extends StatelessWidget {
  const _Balance({required this.mes, required this.onEditar});
  final DateTime mes;
  final ValueChanged<Movimiento> onEditar;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final m = app.moneda;
    final r = app.resumenDelMes(mes);
    const nota = {
      OrigenLinea.abono: ' · abono de trabajo',
      OrigenLinea.gasto: ' · gasto fijo / cuota',
      OrigenLinea.movimiento: '',
    };

    return ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 88), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            FilaValor('Cobros de trabajos', formatoDinero(r.cobros, m)),
            FilaValor('Otros ingresos', formatoDinero(r.otrosIngresos, m)),
            FilaValor('Gastos fijos y cuotas', '- ${formatoDinero(r.gastosProgramados, m)}',
                color: Colores.negativo),
            FilaValor('Otros egresos', '- ${formatoDinero(r.otrosEgresos, m)}',
                color: Colores.negativo),
            const Divider(),
            FilaValor('Balance', formatoDinero(r.balance, m),
                fuerte: true, color: r.balance >= 0 ? Colores.positivo : Colores.negativo),
            if (r.porPagar > 0) ...[
              const SizedBox(height: 8),
              FilaValor('Gastos fijos y cuotas por pagar', '- ${formatoDinero(r.porPagar, m)}',
                  color: Colores.parcial),
              FilaValor('Balance si pagas todo', formatoDinero(r.balanceProyectado, m),
                  fuerte: true,
                  color: r.balanceProyectado >= 0 ? Colores.positivo : Colores.negativo),
            ],
          ]),
        ),
      ),
      if (r.pendientes.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
          child: Text('Por pagar este mes', style: Theme.of(context).textTheme.titleSmall),
        ),
        for (final p in r.pendientes)
          ListTile(
            leading: Icon(Icons.schedule, color: Colores.parcial),
            title: Text(p.gasto.concepto),
            subtitle: Text(p.gasto is GastoCuotas ? 'Cuota pendiente' : 'Gasto fijo pendiente'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('- ${formatoDinero(p.monto, m)}', style: TextStyle(color: Colores.parcial)),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: () async {
                  final pago = await pedirPagoGasto(context, gasto: p.gasto, mes: mes, moneda: m);
                  if (pago != null) app.pagarGasto(p.gasto, pago);
                },
                child: const Text('Pagar'),
              ),
            ]),
          ),
        const Divider(),
      ],
      if (r.lineas.isEmpty)
        const Padding(
          padding: EdgeInsets.all(32),
          child: Text('Sin movimientos este mes.', textAlign: TextAlign.center),
        ),
      for (final l in r.lineas)
        ListTile(
          leading: Icon(l.ingreso ? Icons.arrow_downward : Icons.arrow_upward,
              color: l.ingreso ? Colores.positivo : Colores.negativo),
          title: Text(l.concepto),
          subtitle: Text(formatoFecha(l.fecha) + nota[l.origen]!),
          trailing: Text('${l.ingreso ? '+' : '-'} ${formatoDinero(l.monto, m)}',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: l.ingreso ? Colores.positivo : Colores.negativo)),
          onTap: l.movimiento == null ? null : () => onEditar(l.movimiento!),
        ),
    ]);
  }
}
