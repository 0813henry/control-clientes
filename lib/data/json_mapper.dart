import '../domain/descuento.dart';
import '../domain/entidades.dart';
import '../domain/gastos.dart';
import '../domain/reparto.dart';

typedef Json = Map<String, dynamic>;

/// Convierte entre entidades y JSON. Única clase que conoce el formato de guardado.
/// v1: tarea de un solo cliente. v2: tareas comunes, subtareas y gastos.
/// Los archivos v1 se leen y se convierten a v2 automáticamente.
class JsonMapper {
  const JsonMapper();

  static const version = 2;

  Json datosToJson(Datos d) => {
        'version': version,
        'moneda': d.moneda,
        'clientes': d.clientes.map(_cliente).toList(),
        'tareas': d.tareas.map(_tarea).toList(),
        'movimientos': d.movimientos.map(_movimiento).toList(),
        'gastos': d.gastos.map(_gasto).toList(),
      };

  /// Lanza FormatException / TypeError si el JSON no tiene la forma esperada.
  Datos datosFromJson(Object? json) {
    if (json is! Json || json['clientes'] is! List) {
      throw const FormatException('El archivo no es un respaldo de esta app');
    }
    final v = json['version'] as int? ?? 1;
    if (v > version) {
      throw const FormatException('El respaldo es de una versión más nueva de la app');
    }
    List<T> lista<T>(String k, T Function(Json) f) =>
        (json[k] as List? ?? []).map((e) => f(e as Json)).toList();
    return Datos(
      clientes: lista('clientes', _clienteDe),
      tareas: lista('tareas', v == 1 ? _tareaV1De : _tareaDe),
      movimientos: lista('movimientos', _movimientoDe),
      gastos: lista('gastos', _gastoDe),
      moneda: json['moneda'] as String? ?? r'$',
    );
  }

  // ---- Descuento y reparto ----

  Json _descuento(Descuento d) => switch (d) {
        SinDescuento() => {'tipo': 'ninguno', 'valor': 0},
        DescuentoPorcentaje(:final centesimas) => {'tipo': 'porcentaje', 'valor': centesimas},
        DescuentoMonto(:final centavos) => {'tipo': 'monto', 'valor': centavos},
      };

  Descuento _descuentoDe(Json? j) => switch (j?['tipo']) {
        'porcentaje' => DescuentoPorcentaje(j!['valor'] as int),
        'monto' => DescuentoMonto(j!['valor'] as int),
        _ => const SinDescuento(),
      };

  Json _reparto(Reparto r) => switch (r) {
        RepartoIgual(:final clientes) => {'modo': 'igual', 'clientes': clientes},
        RepartoManual(:final montos) => {'modo': 'manual', 'montos': montos},
      };

  Reparto _repartoDe(Json j) => j['modo'] == 'manual'
      ? RepartoManual((j['montos'] as Json).map((k, v) => MapEntry(k, v as int)))
      : RepartoIgual((j['clientes'] as List).cast<String>());

  // ---- Clientes ----

  Json _cliente(Cliente c) => {
        'id': c.id,
        'nombre': c.nombre,
        'telefono': c.telefono,
        'notas': c.notas,
        'descuentoGeneral': _descuento(c.descuentoGeneral),
      };

  Cliente _clienteDe(Json j) => Cliente(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        telefono: j['telefono'] as String? ?? '',
        notas: j['notas'] as String? ?? '',
        descuentoGeneral: _descuentoDe(j['descuentoGeneral'] as Json?),
      );

  // ---- Tareas ----

  Json _tarea(Tarea t) => {
        'id': t.id,
        'descripcion': t.descripcion,
        'precio': t.precio,
        'reparto': _reparto(t.reparto),
        'fecha': t.fecha.toIso8601String(),
        'fechaLimite': t.fechaLimite?.toIso8601String(),
        'realizada': t.realizada,
        'subtareas': [
          for (final s in t.subtareas)
            {
              'id': s.id,
              'descripcion': s.descripcion,
              'precio': s.precio,
              'reparto': _reparto(s.reparto),
              'realizada': s.realizada,
            }
        ],
        'descuentos': t.descuentos.map((k, d) => MapEntry(k, _descuento(d))),
        'abonos': [
          for (final a in t.abonos)
            {
              'id': a.id,
              'clienteId': a.clienteId,
              'monto': a.monto,
              'fecha': a.fecha.toIso8601String(),
            }
        ],
      };

  Tarea _tareaDe(Json j) => Tarea(
        id: j['id'] as String,
        descripcion: j['descripcion'] as String,
        precio: j['precio'] as int,
        reparto: _repartoDe(j['reparto'] as Json),
        fecha: DateTime.parse(j['fecha'] as String),
        fechaLimite: switch (j['fechaLimite']) {
          final String f => DateTime.parse(f),
          _ => null,
        },
        realizada: j['realizada'] as bool? ?? false,
        subtareas: [
          for (final s in (j['subtareas'] as List? ?? []).cast<Json>())
            Subtarea(
              id: s['id'] as String,
              descripcion: s['descripcion'] as String,
              precio: s['precio'] as int,
              reparto: _repartoDe(s['reparto'] as Json),
              realizada: s['realizada'] as bool? ?? false,
            )
        ],
        descuentos: (j['descuentos'] as Json? ?? {})
            .map((k, d) => MapEntry(k, _descuentoDe(d as Json))),
        abonos: [
          for (final a in (j['abonos'] as List? ?? []).cast<Json>())
            Abono(
              id: a['id'] as String,
              clienteId: a['clienteId'] as String,
              monto: a['monto'] as int,
              fecha: DateTime.parse(a['fecha'] as String),
            )
        ],
      );

  /// v1: {clienteId, precio, descuento, abonos sin clienteId}.
  Tarea _tareaV1De(Json j) {
    final cliente = j['clienteId'] as String;
    return Tarea(
      id: j['id'] as String,
      descripcion: j['descripcion'] as String,
      precio: j['precio'] as int,
      reparto: RepartoIgual([cliente]),
      fecha: DateTime.parse(j['fecha'] as String),
      descuentos: {cliente: _descuentoDe(j['descuento'] as Json?)},
      abonos: [
        for (final a in (j['abonos'] as List? ?? []).cast<Json>())
          Abono(
            id: a['id'] as String,
            clienteId: cliente,
            monto: a['monto'] as int,
            fecha: DateTime.parse(a['fecha'] as String),
          )
      ],
    );
  }

  // ---- Movimientos ----

  Json _movimiento(Movimiento m) => {
        'id': m.id,
        'tipo': m.tipo.name,
        'concepto': m.concepto,
        'monto': m.monto,
        'fecha': m.fecha.toIso8601String(),
      };

  Movimiento _movimientoDe(Json j) => Movimiento(
        id: j['id'] as String,
        tipo: TipoMovimiento.values.byName(j['tipo'] as String),
        concepto: j['concepto'] as String,
        monto: j['monto'] as int,
        fecha: DateTime.parse(j['fecha'] as String),
      );

  // ---- Gastos ----

  Json _gasto(Gasto g) => {
        'id': g.id,
        'concepto': g.concepto,
        'pagos': [
          for (final p in g.pagos)
            {'id': p.id, 'monto': p.monto, 'fecha': p.fecha.toIso8601String()}
        ],
        ...switch (g) {
          GastoFijo() => {
              'tipo': 'fijo',
              'montoMensual': g.montoMensual,
              'desde': g.desde.toIso8601String(),
              'activo': g.activo,
            },
          GastoCuotas() => {
              'tipo': 'cuotas',
              'total': g.total,
              'numeroCuotas': g.numeroCuotas,
              'desde': g.desde.toIso8601String(),
            },
        },
      };

  Gasto _gastoDe(Json j) {
    final pagos = [
      for (final p in (j['pagos'] as List? ?? []).cast<Json>())
        PagoGasto(
          id: p['id'] as String,
          monto: p['monto'] as int,
          fecha: DateTime.parse(p['fecha'] as String),
        )
    ];
    final desde = DateTime.parse(j['desde'] as String);
    return switch (j['tipo']) {
      'fijo' => GastoFijo(
          id: j['id'] as String,
          concepto: j['concepto'] as String,
          montoMensual: j['montoMensual'] as int,
          desde: desde,
          activo: j['activo'] as bool? ?? true,
          pagos: pagos,
        ),
      'cuotas' => GastoCuotas(
          id: j['id'] as String,
          concepto: j['concepto'] as String,
          total: j['total'] as int,
          numeroCuotas: j['numeroCuotas'] as int,
          desde: desde,
          pagos: pagos,
        ),
      final t => throw FormatException('Tipo de gasto desconocido: $t'),
    };
  }
}
