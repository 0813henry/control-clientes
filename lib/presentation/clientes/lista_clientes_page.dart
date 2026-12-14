import 'package:flutter/material.dart';

import '../../domain/calculadora_cobros.dart';
import '../../domain/entidades.dart';
import '../comun/app_scope.dart';
import '../comun/diseno.dart';
import '../comun/formato.dart';
import '../comun/tarjeta_destacada.dart';
import 'detalle_cliente_page.dart';
import 'form_cliente_page.dart';
import '../tema/app_tema.dart';

class ListaClientesPage extends StatefulWidget {
  const ListaClientesPage({super.key});
  @override
  State<ListaClientesPage> createState() => _ListaClientesPageState();
}

class _ListaClientesPageState extends State<ListaClientesPage> {
  String filtro = '';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final m = app.moneda;
    // Se calcula una vez por cliente y se reutiliza para el total y la lista.
    final resumenes = {for (final c in app.clientes) c: app.resumen(c)};
    final porCobrar = resumenes.values.fold(
      0,
      (s, r) => s + (r.saldo > 0 ? r.saldo : 0),
    );
    final lista = app.clientes
        .where((c) => c.nombre.toLowerCase().contains(filtro.toLowerCase()))
        .toList();

    final totalGeneral = resumenes.values.fold(0, (s, r) => s + r.total);
    final cobrado = resumenes.values.fold(
      0,
      (s, r) => s + (r.abonado < r.total ? r.abonado : r.total),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Clientes')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null, // varias pestañas con FAB en la misma ruta
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Cliente'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FormClientePage()),
        ),
      ),
      body: app.clientes.isEmpty
          ? const Center(
              child: Vacio(
                icono: Icons.people_alt_outlined,
                titulo: 'Aún no tienes clientes',
                texto:
                    'Agrega el primero con el botón "Cliente" y empieza a anotar sus trabajos.',
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
              children: [
                TarjetaDestacada(
                  margin: const EdgeInsets.only(bottom: 16),
                  etiqueta: 'Por cobrar',
                  valor: formatoDinero(porCobrar, m),
                  avance: (cobrado, totalGeneral),
                  avanceTexto: totalGeneral == 0
                      ? 'Sin trabajos anotados'
                      : 'Cobrado ${formatoDinero(cobrado, m)} de ${formatoDinero(totalGeneral, m)}',
                ),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Buscar cliente',
                  ),
                  onChanged: (v) => setState(() => filtro = v),
                ),
                const SizedBox(height: 12),
                if (lista.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      'Ningún cliente coincide con "$filtro".',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                else
                  Grupo(
                    sangria: 72,
                    children: [
                      for (final c in lista)
                        _FilaCliente(
                          cliente: c,
                          resumen: resumenes[c]!,
                          moneda: m,
                        ),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _FilaCliente extends StatelessWidget {
  const _FilaCliente({
    required this.cliente,
    required this.resumen,
    required this.moneda,
  });
  final Cliente cliente;
  final ResumenCliente resumen;
  final String moneda;

  @override
  Widget build(BuildContext context) {
    final c = cliente, r = resumen, m = moneda;
    final col = context.colores;
    final tt = Theme.of(context).textTheme;
    final (estado, color) = r.saldo > 0
        ? (
            r.abonado > 0 ? 'Abonó' : 'Debe',
            r.abonado > 0 ? col.parcial : col.negativo,
          )
        : r.saldo < 0
        ? ('A favor', col.positivo)
        : ('Al día', col.positivo);
    final n = r.detalles.length;
    final info = [
      n == 0 ? 'Sin trabajos' : '$n ${n == 1 ? 'trabajo' : 'trabajos'}',
      if (c.descuentoGeneral.activo)
        'desc. ${formatoDescuento(c.descuentoGeneral, m)}',
    ].join(', ');

    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetalleClientePage(clienteId: c.id)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            AvatarCliente(c.nombre),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.nombre,
                          style: tt.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Monto(
                        formatoDinero(r.saldo.abs(), m),
                        color: r.saldo > 0 ? null : col.positivo,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          info,
                          style: tt.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Pastilla(estado, color: color),
                    ],
                  ),
                  if (r.total > 0) ...[
                    const SizedBox(height: 10),
                    BarraAvance(hecho: r.abonado, total: r.total, alto: 4),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
