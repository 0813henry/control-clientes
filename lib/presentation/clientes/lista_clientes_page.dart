import 'package:flutter/material.dart';

import '../comun/app_scope.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';
import 'detalle_cliente_page.dart';
import 'form_cliente_page.dart';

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
    final porCobrar = resumenes.values.fold(0, (s, r) => s + (r.saldo > 0 ? r.saldo : 0));
    final lista = app.clientes
        .where((c) => c.nombre.toLowerCase().contains(filtro.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Clientes')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null, // varias pestañas con FAB en la misma ruta
        icon: const Icon(Icons.person_add),
        label: const Text('Cliente'),
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const FormClientePage())),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Buscar cliente',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => filtro = v),
          ),
        ),
        ListTile(
          title: const Text('Total por cobrar'),
          trailing: Text(formatoDinero(porCobrar, m),
              style: Theme.of(context).textTheme.titleMedium),
        ),
        const Divider(height: 1),
        Expanded(
          child: lista.isEmpty
              ? Center(
                  child: Text(
                      app.clientes.isEmpty
                          ? 'Aún no hay clientes.\nToca "Cliente" para agregar uno.'
                          : 'Sin resultados',
                      textAlign: TextAlign.center))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: lista.length,
                  itemBuilder: (_, i) {
                    final c = lista[i];
                    final r = resumenes[c]!;
                    final desc = c.descuentoGeneral.activo
                        ? ' · Desc. ${formatoDescuento(c.descuentoGeneral, m)}'
                        : '';
                    return ListTile(
                      leading: CircleAvatar(child: Text(c.nombre.characters.first.toUpperCase())),
                      title: Text(c.nombre),
                      subtitle: Text('${r.detalles.length} tarea(s)$desc'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(formatoDinero(r.saldo.abs(), m),
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: r.saldo > 0 ? Colores.negativo : Colores.positivo)),
                          Text(r.saldo > 0 ? 'Debe' : r.saldo < 0 ? 'A favor' : 'Al día',
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => DetalleClientePage(clienteId: c.id))),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
