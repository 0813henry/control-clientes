import 'package:flutter/material.dart';

import '../../domain/descuento.dart';
import '../../domain/entidades.dart';
import '../comun/app_scope.dart';
import '../comun/editor_descuento.dart';
import '../comun/widgets.dart';

/// Crear (cliente == null) o editar un cliente.
class FormClientePage extends StatefulWidget {
  const FormClientePage({super.key, this.cliente});
  final Cliente? cliente;
  @override
  State<FormClientePage> createState() => _FormClientePageState();
}

class _FormClientePageState extends State<FormClientePage> {
  final form = GlobalKey<FormState>();
  late final nombre = TextEditingController(text: widget.cliente?.nombre);
  late final telefono = TextEditingController(text: widget.cliente?.telefono);
  late final notas = TextEditingController(text: widget.cliente?.notas);
  late Descuento descuento =
      widget.cliente?.descuentoGeneral ?? const SinDescuento();

  @override
  void dispose() {
    nombre.dispose();
    telefono.dispose();
    notas.dispose();
    super.dispose();
  }

  void guardar() {
    if (!form.currentState!.validate()) return;
    final c = widget.cliente ?? Cliente(nombre: '');
    c
      ..nombre = nombre.text.trim()
      ..telefono = telefono.text.trim()
      ..notas = notas.text.trim()
      ..descuentoGeneral = descuento;
    AppScope.of(context).guardarCliente(c);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final moneda = AppScope.of(context).moneda;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.cliente == null ? 'Nuevo cliente' : 'Editar cliente',
        ),
      ),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: nombre,
              autofocus: widget.cliente == null,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre'),
              validator: validarTexto,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: telefono,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Teléfono'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: notas,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notas'),
            ),
            const SizedBox(height: 16),
            EditorDescuento(
              titulo: 'Descuento general (sobre el total de sus tareas)',
              inicial: descuento,
              moneda: moneda,
              onChanged: (d) => descuento = d,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: guardar, child: const Text('Guardar')),
          ],
        ),
      ),
    );
  }
}
