import 'package:flutter/material.dart';

import '../../domain/entidades.dart';
import '../../domain/reparto.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';

/// Elige qué clientes participan y cómo se divide [precio]: igual o manual.
/// Debe estar dentro de un Form: valida que haya clientes y que lo manual sume el precio.
class EditorReparto extends StatefulWidget {
  const EditorReparto({
    super.key,
    required this.clientes,
    required this.inicial,
    required this.precio,
    required this.moneda,
    required this.onChanged,
  });

  final List<Cliente> clientes;
  final Reparto inicial;
  final int precio;
  final String moneda;
  final ValueChanged<Reparto> onChanged;

  @override
  State<EditorReparto> createState() => _EditorRepartoState();
}

class _EditorRepartoState extends State<EditorReparto> {
  late final List<String> elegidos = [...widget.inicial.clientes];
  late bool manual = widget.inicial is RepartoManual;
  late final Map<String, TextEditingController> montos = {
    for (final c in widget.clientes)
      c.id: TextEditingController(
        text: widget.inicial is RepartoManual && widget.inicial.incluye(c.id)
            ? formatoNumero(
                (widget.inicial as RepartoManual).montos[c.id]!,
                decimalesFijos: true,
              )
            : '',
      ),
  };

  bool get _esManual =>
      manual && elegidos.length > 1; // con 1 cliente no hay nada que repartir

  Reparto get _valor => _esManual
      ? RepartoManual({
          for (final id in elegidos) id: leerCantidad(montos[id]!.text) ?? 0,
        })
      : RepartoIgual([...elegidos]);

  void _cambio(VoidCallback f) {
    setState(f);
    widget.onChanged(_valor);
  }

  @override
  void dispose() {
    for (final c in montos.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validar() {
    if (elegidos.isEmpty) return 'Elige al menos un cliente';
    if (!_esManual) return null;
    final suma = (_valor as RepartoManual).suma;
    if (suma != widget.precio) {
      return 'Las partes suman ${formatoDinero(suma, widget.moneda)}; '
          'deben sumar ${formatoDinero(widget.precio, widget.moneda)}';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final nombres = {for (final c in widget.clientes) c.id: c.nombre};
    final partesIguales = RepartoIgual(elegidos).partes(widget.precio);
    return FormField<void>(
      validator: (_) => _validar(),
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Clientes', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final c in widget.clientes)
                FilterChip(
                  label: Text(c.nombre),
                  selected: elegidos.contains(c.id),
                  onSelected: (s) => _cambio(
                    () => s ? elegidos.add(c.id) : elegidos.remove(c.id),
                  ),
                ),
            ],
          ),
          if (elegidos.length > 1) ...[
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Partes iguales')),
                ButtonSegment(value: true, label: Text('Manual')),
              ],
              selected: {manual},
              onSelectionChanged: (s) => _cambio(() => manual = s.first),
            ),
          ],
          const SizedBox(height: 8),
          for (final id in elegidos)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: _esManual
                  ? CampoCantidad(
                      controller: montos[id]!,
                      label: nombres[id] ?? '?',
                      prefijo: widget.moneda,
                      onChanged: (_) => _cambio(() {}),
                    )
                  : FilaValor(
                      nombres[id] ?? '?',
                      formatoDinero(partesIguales[id] ?? 0, widget.moneda),
                    ),
            ),
          if (field.hasError)
            Text(
              field.errorText!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }
}
