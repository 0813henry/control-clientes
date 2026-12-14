import 'package:flutter/material.dart';

import '../../domain/entidades.dart';
import '../../domain/reparto.dart';
import '../comun/app_scope.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';
import 'editor_reparto.dart';

/// Crea o edita una subtarea. Devuelve una Subtarea nueva (no modifica la original),
/// así cancelar el formulario de la tarea no deja cambios a medias.
class FormSubtareaPage extends StatefulWidget {
  const FormSubtareaPage({
    super.key,
    this.subtarea,
    required this.repartoSugerido,
  });
  final Subtarea? subtarea;

  /// Para una subtarea nueva: los mismos clientes de la tarea.
  final Reparto repartoSugerido;

  @override
  State<FormSubtareaPage> createState() => _FormSubtareaPageState();
}

class _FormSubtareaPageState extends State<FormSubtareaPage> {
  final form = GlobalKey<FormState>();
  late final descripcion = TextEditingController(
    text: widget.subtarea?.descripcion,
  );
  late final precio = TextEditingController(
    text: widget.subtarea == null
        ? ''
        : formatoNumero(widget.subtarea!.precio, decimalesFijos: true),
  );
  late Reparto reparto = widget.subtarea?.reparto ?? widget.repartoSugerido;

  @override
  void dispose() {
    descripcion.dispose();
    precio.dispose();
    super.dispose();
  }

  void guardar() {
    if (!form.currentState!.validate()) return;
    Navigator.pop(
      context,
      Subtarea(
        id: widget.subtarea?.id,
        descripcion: descripcion.text.trim(),
        precio: leerCantidad(precio.text)!,
        reparto: reparto,
        realizada: widget.subtarea?.realizada ?? false, // editar no la desmarca
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.subtarea == null ? 'Nueva subtarea' : 'Editar subtarea',
        ),
      ),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: descripcion,
              autofocus: widget.subtarea == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Descripción'),
              validator: validarTexto,
            ),
            const SizedBox(height: 12),
            CampoCantidad(
              controller: precio,
              label: 'Precio extra',
              prefijo: app.moneda,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            EditorReparto(
              clientes: app.clientes,
              inicial: reparto,
              precio: leerCantidad(precio.text) ?? 0,
              moneda: app.moneda,
              onChanged: (r) => reparto = r,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: guardar, child: const Text('Listo')),
          ],
        ),
      ),
    );
  }
}
