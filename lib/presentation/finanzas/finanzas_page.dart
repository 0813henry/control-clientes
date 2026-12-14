import 'package:flutter/material.dart';

import '../../domain/entidades.dart';
import '../../domain/gastos.dart';
import '../gastos/dialogo_pago_gasto.dart';
import '../../domain/resumen_financiero.dart';
import '../comun/app_scope.dart';
import '../comun/diseno.dart';
import '../comun/formato.dart';
import '../comun/tarjeta_destacada.dart';
import '../comun/widgets.dart';
import '../gastos/form_gasto_page.dart';
import '../gastos/gastos_tab.dart';
import 'dialogo_movimiento.dart';
import '../tema/app_tema.dart';

/// Finanzas del mes: pestaña de movimientos (balance) y de gastos fijos/cuotas.
class FinanzasPage extends StatefulWidget {
  const FinanzasPage({super.key});
  @override
  State<FinanzasPage> createState() => _FinanzasPageState();
}

class _FinanzasPageState extends State<FinanzasPage>
    with SingleTickerProviderStateMixin {
  DateTime mes = DateTime(DateTime.now().year, DateTime.now().month);
  late final tabs = TabController(length: 2, vsync: this)
    ..addListener(() => setState(() {}));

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
          preferredSize: const Size.fromHeight(100),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Mes anterior',
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => setState(
                        () => mes = DateTime(mes.year, mes.month - 1),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${meses[mes.month - 1]} ${mes.year}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Mes siguiente',
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () => setState(
                        () => mes = DateTime(mes.year, mes.month + 1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  height: 44,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: TabBar(
                    controller: tabs,
                    tabs: const [
                      Tab(text: 'Balance'),
                      Tab(text: 'Gastos fijos y cuotas'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null, // varias pestañas con FAB en la misma ruta
        icon: const Icon(Icons.add),
        label: Text(enGastos ? 'Gasto' : 'Movimiento'),
        onPressed: () => enGastos
            ? Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FormGastoPage()),
              )
            : _editarMovimiento(context, null),
      ),
      body: TabBarView(
        controller: tabs,
        children: [
          _Balance(mes: mes, onEditar: (mv) => _editarMovimiento(context, mv)),
          GastosTab(mes: mes),
        ],
      ),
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
            await confirmar(
              context,
              'Eliminar movimiento',
              '¿Eliminar "${movimiento.concepto}"?',
            )) {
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
    final col = context.colores;
    final tt = Theme.of(context).textTheme;
    const nota = {
      OrigenLinea.abono: 'Abono de trabajo',
      OrigenLinea.gasto: 'Gasto fijo o cuota',
      OrigenLinea.movimiento: null,
    };
    final ingresos = r.cobros + r.otrosIngresos;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        TarjetaDestacada(
          margin: EdgeInsets.zero,
          etiqueta: r.balance >= 0
              ? 'Te queda este mes'
              : 'Gastaste más de lo que entró',
          valor: formatoDinero(r.balance, m),
          avance: (r.egresos, ingresos),
          avanceTexto: ingresos == 0
              ? 'Aún no entra dinero este mes'
              : 'Gastaste ${formatoDinero(r.egresos, m)} de ${formatoDinero(ingresos, m)} que entraron',
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                FilaValor(
                  'Cobros de trabajos',
                  '+ ${formatoDinero(r.cobros, m)}',
                ),
                FilaValor(
                  'Otros ingresos',
                  '+ ${formatoDinero(r.otrosIngresos, m)}',
                ),
                FilaValor(
                  'Gastos fijos y cuotas',
                  '- ${formatoDinero(r.gastosProgramados, m)}',
                ),
                FilaValor(
                  'Otros egresos',
                  '- ${formatoDinero(r.otrosEgresos, m)}',
                ),
                if (r.porPagar > 0) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(),
                  ),
                  FilaValor(
                    'Gastos fijos y cuotas por pagar',
                    '- ${formatoDinero(r.porPagar, m)}',
                    color: col.parcial,
                  ),
                  FilaValor(
                    'Balance si pagas todo',
                    formatoDinero(r.balanceProyectado, m),
                    fuerte: true,
                    color: r.balanceProyectado >= 0 ? null : col.negativo,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (r.pendientes.isNotEmpty) ...[
          TituloSeccion('Por pagar este mes', color: col.parcial),
          Grupo(
            sangria: 68,
            children: [
              for (final p in r.pendientes)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: Row(
                    children: [
                      _Icono(Icons.schedule, col.parcial),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.gasto.concepto, style: tt.titleMedium),
                            Text(
                              '${p.gasto is GastoCuotas ? 'Cuota' : 'Mensualidad'} de ${formatoDinero(p.monto, m)}',
                              style: tt.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: () async {
                          final pago = await pedirPagoGasto(
                            context,
                            gasto: p.gasto,
                            mes: mes,
                            moneda: m,
                          );
                          if (pago != null) app.pagarGasto(p.gasto, pago);
                        },
                        child: const Text('Pagar'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
        TituloSeccion(
          'Movimientos',
          extra: r.lineas.isEmpty ? null : '${r.lineas.length}',
        ),
        if (r.lineas.isEmpty)
          const Vacio(
            icono: Icons.receipt_long_outlined,
            titulo: 'Sin movimientos este mes',
            texto:
                'Los abonos de tus clientes y los pagos de gastos aparecen aquí solos. '
                'Usa "Movimiento" para anotar otros ingresos o egresos.',
          )
        else
          Grupo(
            sangria: 68,
            children: [
              for (final l in r.lineas)
                InkWell(
                  onTap: l.movimiento == null
                      ? null
                      : () => onEditar(l.movimiento!),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Row(
                      children: [
                        _Icono(
                          l.ingreso ? Icons.south_west : Icons.north_east,
                          l.ingreso ? col.positivo : col.negativo,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.concepto,
                                style: tt.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                [
                                  formatoFecha(l.fecha),
                                  ?nota[l.origen],
                                ].join(', '),
                                style: tt.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Monto(
                          '${l.ingreso ? '+' : '-'} ${formatoDinero(l.monto, m)}',
                          color: l.ingreso ? col.positivo : null,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Icono en un círculo tenue de su color.
class _Icono extends StatelessWidget {
  const _Icono(this.icono, this.color);
  final IconData icono;
  final Color color;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 20,
    backgroundColor: color.withValues(alpha: 0.13),
    child: Icon(icono, size: 20, color: color),
  );
}
