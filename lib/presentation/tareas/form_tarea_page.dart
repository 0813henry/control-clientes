import 'package:flutter/material.dart';

import '../../domain/descuento.dart';
import '../../domain/entidades.dart';
import '../../domain/reparto.dart';
import '../comun/app_scope.dart';
import '../comun/editor_descuento.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';
import 'editor_reparto.dart';
import 'form_subtarea_page.dart';
import '../tema/app_tema.dart';

/// Crear (tarea == null) o editar una tarea desde la vista de [cliente].
/// La tarea puede ser común (varios clientes) y tener subtareas con precio extra.
/// El descuento que se edita aquí es solo el de [cliente].
class FormTareaPage extends StatefulWidget {
  const FormTareaPage({super.key, required this.cliente, this.tarea});
  final Cliente cliente;
  final Tarea? tarea;
  @override
  State<FormTareaPage> createState() => _FormTareaPageState();
}

class _FormTareaPageState extends State<FormTareaPage> {
  final form = GlobalKey<FormState>();
  late final descripcion = TextEditingController(
    text: widget.tarea?.descripcion,
  );
  late final precio = TextEditingController(
    text: widget.tarea == null
        ? ''
        : formatoNumero(widget.tarea!.precio, decimalesFijos: true),
  );
  late DateTime fecha = widget.tarea?.fecha ?? DateTime.now();
  late DateTime? fechaLimite = widget.tarea?.fechaLimite;
  late bool realizada = widget.tarea?.realizada ?? false;
  late Reparto reparto =
      widget.tarea?.reparto ?? RepartoIgual([widget.cliente.id]);
  late final List<Subtarea> subtareas = [...?widget.tarea?.subtareas];
  late Descuento descuento =
      widget.tarea?.descuentoDe(widget.cliente.id) ?? const SinDescuento();

  @override
  void dispose() {
    descripcion.dispose();
    precio.dispose();
    super.dispose();
  }

  Future<void> editarSubtarea([int? i]) async {
    final s = await Navigator.push<Subtarea>(
      context,
      MaterialPageRoute(
        builder: (_) => FormSubtareaPage(
          subtarea: i == null ? null : subtareas[i],
          repartoSugerido: RepartoIgual([...reparto.clientes]),
        ),
      ),
    );
    if (s == null) return;
    setState(() => i == null ? subtareas.add(s) : subtareas[i] = s);
  }

  void guardar() {
    if (!form.currentState!.validate()) return;
    // No perder pagos: quien tiene abonos no puede salir de la tarea.
    final participantes = {
      ...reparto.clientes,
      for (final s in subtareas) ...s.reparto.clientes,
    };
    final conAbonos = {...?widget.tarea?.abonos.map((a) => a.clienteId)}
      ..removeAll(participantes);
    if (conAbonos.isNotEmpty) {
      final app = AppScope.of(context);
      aviso(
        context,
        '${conAbonos.map((id) => app.cliente(id)?.nombre ?? '?').join(', ')} tiene abonos en esta '
        'tarea. Elimina sus abonos antes de quitarlo.',
      );
      return;
    }
    final t =
        widget.tarea ??
        Tarea(descripcion: '', precio: 0, reparto: reparto, fecha: fecha);
    t
      ..descripcion = descripcion.text.trim()
      ..precio = leerCantidad(precio.text)!
      ..reparto = reparto
      ..fecha = fecha
      ..fechaLimite = fechaLimite
      ..realizada = realizada;
    t.subtareas
      ..clear()
      ..addAll(subtareas);
    if (descuento.activo) {
      t.descuentos[widget.cliente.id] = descuento;
    } else {
      t.descuentos.remove(widget.cliente.id);
    }
    // Quien ya no participa en nada pierde su descuento.
    t.descuentos.removeWhere((id, _) => !t.participa(id));
    AppScope.of(context).guardarTarea(t);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final moneda = app.moneda;
    final nombres = {for (final c in app.clientes) c.id: c.nombre};
    final general = widget.cliente.descuentoGeneral;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.tarea == null
              ? 'Nueva tarea · ${widget.cliente.nombre}'
              : 'Editar tarea',
        ),
      ),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: descripcion,
              autofocus: widget.tarea == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descripción del trabajo',
              ),
              validator: validarTexto,
            ),
            const SizedBox(height: 12),
            CampoCantidad(
              controller: precio,
              label: 'Precio de la tarea',
              prefijo: moneda,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            CampoFecha(
              fecha: fecha,
              onChanged: (f) => setState(() => fecha = f),
            ),
            const SizedBox(height: 12),
            CampoFechaLimite(
              valor: fechaLimite,
              onChanged: (f) => setState(() => fechaLimite = f),
            ),
            if (fechaLimite != null && !realizada)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Te avisará 3, 2 y 1 día antes, y 5 y 3 horas antes.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Realizada'),
              subtitle: const Text(
                'Trabajo entregado. Ya no envía recordatorios.',
              ),
              value: realizada,
              onChanged: (v) => setState(() => realizada = v),
            ),
            const SizedBox(height: 8),
            EditorReparto(
              clientes: app.clientes,
              inicial: reparto,
              precio: leerCantidad(precio.text) ?? 0,
              moneda: moneda,
              onChanged: (r) => setState(() => reparto = r),
            ),
            const Divider(height: 32),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Subtareas (precio extra)',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Subtarea'),
                  onPressed: editarSubtarea,
                ),
              ],
            ),
            for (var i = 0; i < subtareas.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  subtareas[i].realizada
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: subtareas[i].realizada
                      ? context.colores.positivo
                      : context.colores.neutro,
                ),
                title: Text(subtareas[i].descripcion),
                subtitle: Text(
                  subtareas[i].reparto.clientes
                      .map((id) => nombres[id] ?? '?')
                      .join(', '),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(formatoDinero(subtareas[i].precio, moneda)),
                    IconButton(
                      tooltip: 'Quitar subtarea',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => subtareas.removeAt(i)),
                    ),
                  ],
                ),
                onTap: () => editarSubtarea(i),
              ),
            const Divider(height: 32),
            EditorDescuento(
              titulo: 'Descuento solo para ${widget.cliente.nombre}',
              inicial: descuento,
              moneda: moneda,
              onChanged: (d) => descuento = d,
            ),
            if (general.activo)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Además se aplicará el descuento general de ${widget.cliente.nombre} '
                  '(${formatoDescuento(general, moneda)}) sobre su total.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(onPressed: guardar, child: const Text('Guardar')),
          ],
        ),
      ),
    );
  }
}
