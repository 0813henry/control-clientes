import 'package:flutter/material.dart';

import 'formato.dart';

Future<bool> confirmar(BuildContext context, String titulo, String mensaje,
    {String accion = 'Eliminar'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(accion)),
      ],
    ),
  );
  return r ?? false;
}

void aviso(BuildContext context, String texto) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));

String? validarCantidad(String? v,
    {bool requerido = true, bool positivo = false, int? maximo, String? msgMax}) {
  if ((v ?? '').trim().isEmpty) return requerido ? 'Requerido' : null;
  final n = leerCantidad(v!);
  if (n == null) return 'Cantidad no válida';
  if (positivo && n <= 0) return 'Debe ser mayor que 0';
  if (maximo != null && n > maximo) return msgMax ?? 'Demasiado alto';
  return null;
}

String? validarTexto(String? v) => (v ?? '').trim().isEmpty ? 'Requerido' : null;

class CampoCantidad extends StatelessWidget {
  const CampoCantidad({
    super.key,
    required this.controller,
    required this.label,
    this.prefijo,
    this.sufijo,
    this.validator,
    this.onChanged,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String label;
  final String? prefijo, sufijo;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        autofocus: autofocus,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          prefixText: prefijo == null ? null : '$prefijo ',
          suffixText: sufijo,
          border: const OutlineInputBorder(),
        ),
        validator: validator ?? validarCantidad,
        onChanged: onChanged,
      );
}

class CampoFecha extends StatelessWidget {
  const CampoFecha({super.key, required this.fecha, required this.onChanged});
  final DateTime fecha;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        icon: const Icon(Icons.calendar_today),
        label: Text('Fecha: ${formatoFecha(fecha)}'),
        onPressed: () async {
          final f = await showDatePicker(
            context: context,
            initialDate: fecha,
            firstDate: DateTime(2000),
            lastDate: DateTime(2100),
          );
          if (f != null) onChanged(f);
        },
      );
}

/// Fila "etiqueta ........ valor" para resúmenes.
class FilaValor extends StatelessWidget {
  const FilaValor(this.etiqueta, this.valor, {super.key, this.fuerte = false, this.color});
  final String etiqueta, valor;
  final bool fuerte;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final st = TextStyle(fontWeight: fuerte ? FontWeight.bold : null, color: color);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Expanded(child: Text(etiqueta, style: st)),
        Text(valor, style: st),
      ]),
    );
  }
}

/// Colores de estado en un solo lugar.
abstract final class Colores {
  static final positivo = Colors.green.shade700;
  static final negativo = Colors.red.shade700;
  static final parcial = Colors.orange.shade800;
}

/// Fecha y hora límite opcional: elegir, cambiar o quitar.
class CampoFechaLimite extends StatelessWidget {
  const CampoFechaLimite({super.key, required this.valor, required this.onChanged});
  final DateTime? valor;
  final ValueChanged<DateTime?> onChanged;

  Future<void> _elegir(BuildContext context) async {
    final base = valor ?? DateTime.now().add(const Duration(days: 1));
    final dia = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Fecha límite de entrega',
    );
    if (dia == null || !context.mounted) return;
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(valor ?? DateTime(base.year, base.month, base.day, 18)),
      helpText: 'Hora límite',
    );
    if (hora == null) return;
    onChanged(DateTime(dia.year, dia.month, dia.day, hora.hour, hora.minute));
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.alarm),
            label: Text(valor == null ? 'Agregar fecha límite' : 'Límite: ${formatoFechaHora(valor!)}'),
            onPressed: () => _elegir(context),
          ),
        ),
        if (valor != null)
          IconButton(
            tooltip: 'Quitar fecha límite',
            icon: const Icon(Icons.close),
            onPressed: () => onChanged(null),
          ),
      ]);
}
