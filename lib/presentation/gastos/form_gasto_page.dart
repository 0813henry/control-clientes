import 'package:flutter/material.dart';

import '../../domain/gastos.dart';
import '../comun/app_scope.dart';
import '../comun/formato.dart';
import '../comun/widgets.dart';

/// Crear (gasto == null) o editar un gasto fijo mensual o en cuotas.
/// El tipo solo se elige al crear.
class FormGastoPage extends StatefulWidget {
  const FormGastoPage({super.key, this.gasto});
  final Gasto? gasto;
  @override
  State<FormGastoPage> createState() => _FormGastoPageState();
}

class _FormGastoPageState extends State<FormGastoPage> {
  final form = GlobalKey<FormState>();
  late bool enCuotas = widget.gasto is GastoCuotas;
  late final concepto = TextEditingController(text: widget.gasto?.concepto);
  late final monto = TextEditingController(
    text: switch (widget.gasto) {
      GastoFijo(:final montoMensual) => formatoNumero(
        montoMensual,
        decimalesFijos: true,
      ),
      GastoCuotas(:final total) => formatoNumero(total, decimalesFijos: true),
      null => '',
    },
  );
  late final numeroCuotas = TextEditingController(
    text: widget.gasto is GastoCuotas
        ? '${(widget.gasto as GastoCuotas).numeroCuotas}'
        : '',
  );
  late DateTime desde = switch (widget.gasto) {
    GastoFijo(:final desde) || GastoCuotas(:final desde) => desde,
    null => DateTime.now(),
  };
  late bool activo = widget.gasto is GastoFijo
      ? (widget.gasto as GastoFijo).activo
      : true;

  @override
  void dispose() {
    concepto.dispose();
    monto.dispose();
    numeroCuotas.dispose();
    super.dispose();
  }

  int? get _cuotasValor => int.tryParse(numeroCuotas.text.trim());

  void guardar() {
    if (!form.currentState!.validate()) return;
    final valor = leerCantidad(monto.text)!;
    final g = switch (widget.gasto) {
      final GastoFijo g =>
        g
          ..montoMensual = valor
          ..activo = activo
          ..desde = desde,
      final GastoCuotas g =>
        g
          ..total = valor
          ..numeroCuotas = _cuotasValor!
          ..desde = desde,
      null =>
        enCuotas
            ? GastoCuotas(
                concepto: '',
                total: valor,
                numeroCuotas: _cuotasValor!,
                desde: desde,
              )
            : GastoFijo(concepto: '', montoMensual: valor, desde: desde),
    };
    g.concepto = concepto.text.trim();
    AppScope.of(context).guardarGasto(g);
    Navigator.pop(context);
  }

  Future<void> eliminar() async {
    final app = AppScope.of(context);
    final g = widget.gasto!;
    final ok = await confirmar(
      context,
      'Eliminar gasto',
      'Se eliminará "${g.concepto}" y sus ${g.pagos.length} pago(s); dejarán de contar como '
          'egresos. Si solo ya no lo pagas, mejor desactívalo. No se puede deshacer.',
    );
    if (!ok || !mounted) return;
    Navigator.pop(context);
    app.borrarGasto(g);
  }

  @override
  Widget build(BuildContext context) {
    final moneda = AppScope.of(context).moneda;
    final total = leerCantidad(monto.text) ?? 0;
    final n = _cuotasValor ?? 0;
    final nuevo = widget.gasto == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(nuevo ? 'Nuevo gasto' : 'Editar gasto'),
        actions: [
          if (!nuevo)
            IconButton(
              tooltip: 'Eliminar gasto',
              icon: const Icon(Icons.delete_outline),
              onPressed: eliminar,
            ),
        ],
      ),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (nuevo) ...[
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Fijo mensual'),
                    icon: Icon(Icons.repeat),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('En cuotas'),
                    icon: Icon(Icons.splitscreen),
                  ),
                ],
                selected: {enCuotas},
                onSelectionChanged: (s) => setState(() => enCuotas = s.first),
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: concepto,
              autofocus: nuevo,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Concepto',
                hintText: enCuotas
                    ? 'Ej: Moto, préstamo'
                    : 'Ej: Arriendo, luz, internet',
              ),
              validator: validarTexto,
            ),
            const SizedBox(height: 12),
            CampoCantidad(
              controller: monto,
              label: enCuotas ? 'Total a pagar' : 'Monto mensual',
              prefijo: moneda,
              validator: (v) => validarCantidad(v, positivo: true),
              onChanged: (_) => setState(() {}),
            ),
            if (enCuotas) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: numeroCuotas,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Número de cuotas',
                ),
                validator: (v) {
                  final x = int.tryParse((v ?? '').trim());
                  return x == null || x < 1 || x > 600 ? 'Entre 1 y 600' : null;
                },
                onChanged: (_) => setState(() {}),
              ),
              if (total > 0 && n > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Cuota: ${formatoDinero(GastoCuotas(concepto: '', total: total, numeroCuotas: n, desde: desde).cuota, moneda)}',
                  ),
                ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_month),
              label: Text('Desde: ${meses[desde.month - 1]} ${desde.year}'),
              onPressed: () async {
                final f = await showDatePicker(
                  context: context,
                  initialDate: desde,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                  helpText: 'Mes en que empieza',
                );
                if (f != null) setState(() => desde = f);
              },
            ),
            if (!nuevo && !enCuotas)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activo'),
                subtitle: const Text(
                  'Desactívalo si ya no lo pagas; se conserva su historial',
                ),
                value: activo,
                onChanged: (v) => setState(() => activo = v),
              ),
            const SizedBox(height: 24),
            FilledButton(onPressed: guardar, child: const Text('Guardar')),
          ],
        ),
      ),
    );
  }
}
