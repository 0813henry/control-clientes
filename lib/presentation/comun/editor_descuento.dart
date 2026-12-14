import 'package:flutter/material.dart';

import '../../domain/descuento.dart';
import 'formato.dart';
import 'widgets.dart';

enum _Tipo { ninguno, porcentaje, monto }

/// Elige sin descuento / porcentaje / cantidad fija y su valor.
/// Debe estar dentro de un Form para que se valide.
class EditorDescuento extends StatefulWidget {
  const EditorDescuento({
    super.key,
    required this.inicial,
    required this.moneda,
    required this.onChanged,
    this.titulo = 'Descuento',
  });

  final Descuento inicial;
  final String moneda;
  final String titulo;
  final ValueChanged<Descuento> onChanged;

  @override
  State<EditorDescuento> createState() => _EditorDescuentoState();
}

class _EditorDescuentoState extends State<EditorDescuento> {
  late _Tipo tipo = switch (widget.inicial) {
    SinDescuento() => _Tipo.ninguno,
    DescuentoPorcentaje() => _Tipo.porcentaje,
    DescuentoMonto() => _Tipo.monto,
  };
  late final ctrl = TextEditingController(
    text: switch (widget.inicial) {
      SinDescuento() => '',
      DescuentoPorcentaje(:final centesimas) => formatoNumero(centesimas),
      DescuentoMonto(:final centavos) => formatoNumero(centavos, decimalesFijos: true),
    },
  );

  Descuento get _valor {
    final n = leerCantidad(ctrl.text) ?? 0;
    return switch (tipo) {
      _Tipo.ninguno => const SinDescuento(),
      _Tipo.porcentaje => DescuentoPorcentaje(n),
      _Tipo.monto => DescuentoMonto(n),
    };
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.titulo, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<_Tipo>(
            segments: const [
              ButtonSegment(value: _Tipo.ninguno, label: Text('Ninguno')),
              ButtonSegment(value: _Tipo.porcentaje, label: Text('%')),
              ButtonSegment(value: _Tipo.monto, label: Text('Cantidad')),
            ],
            selected: {tipo},
            onSelectionChanged: (s) {
              setState(() => tipo = s.first);
              widget.onChanged(_valor);
            },
          ),
          if (tipo != _Tipo.ninguno) ...[
            const SizedBox(height: 12),
            CampoCantidad(
              controller: ctrl,
              label: tipo == _Tipo.porcentaje ? 'Porcentaje' : 'Cantidad a descontar',
              prefijo: tipo == _Tipo.monto ? widget.moneda : null,
              sufijo: tipo == _Tipo.porcentaje ? '%' : null,
              validator: (v) => validarCantidad(v,
                  maximo: tipo == _Tipo.porcentaje ? 10000 : null, msgMax: 'Máximo 100 %'),
              onChanged: (_) => widget.onChanged(_valor),
            ),
          ],
        ],
      );
}
