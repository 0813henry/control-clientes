import 'package:flutter/material.dart';

import '../tema/app_tema.dart';

/// Piezas visuales compartidas por todas las pantallas.

/// Círculo con iniciales; el color sale del nombre, así cada cliente conserva el suyo.
class AvatarCliente extends StatelessWidget {
  const AvatarCliente(this.nombre, {super.key, this.radio = 22});
  final String nombre;
  final double radio;

  static const _tonos = [
    Color(0xFF12805C), // esmeralda
    Color(0xFF2F6FB5), // azul
    Color(0xFF9A4FB5), // violeta
    Color(0xFFC0562F), // teja
    Color(0xFF8A7A12), // oliva
    Color(0xFF2E8A8A), // petróleo
  ];

  @override
  Widget build(BuildContext context) {
    final partes = nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final iniciales = partes.isEmpty
        ? '?'
        : partes.take(2).map((p) => p.characters.first.toUpperCase()).join();
    final tono =
        _tonos[nombre.codeUnits.fold(0, (a, b) => a + b) % _tonos.length];
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    return CircleAvatar(
      radius: radio,
      backgroundColor: tono.withValues(alpha: oscuro ? 0.28 : 0.13),
      child: Text(
        iniciales,
        style: TextStyle(
          color: oscuro ? Color.lerp(tono, Colors.white, 0.55) : tono,
          fontWeight: FontWeight.w700,
          fontSize: radio * 0.72,
        ),
      ),
    );
  }
}

/// Etiqueta corta de estado con fondo tenue del mismo color.
class Pastilla extends StatelessWidget {
  const Pastilla(this.texto, {super.key, required this.color, this.icono});
  final String texto;
  final Color color;
  final IconData? icono;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.13),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icono != null) ...[
          Icon(icono, size: 13, color: color),
          const SizedBox(width: 4),
        ],
        Text(
          texto,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
        ),
      ],
    ),
  );
}

/// Barra de avance: cuánto de [total] ya está cubierto por [hecho].
class BarraAvance extends StatelessWidget {
  const BarraAvance({
    super.key,
    required this.hecho,
    required this.total,
    this.color,
    this.pista,
    this.alto = 6,
  });
  final int hecho, total;
  final Color? color, pista;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final v = total <= 0
        ? (hecho > 0 ? 1.0 : 0.0)
        : (hecho / total).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(alto / 2),
      child: LinearProgressIndicator(
        value: v,
        minHeight: alto,
        color: color ?? Theme.of(context).colorScheme.primary,
        backgroundColor: pista,
      ),
    );
  }
}

/// Título de sección, con un dato opcional a la derecha (cantidad, total...).
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(
    this.texto, {
    super.key,
    this.extra,
    this.color,
    this.accion,
  });
  final String texto;
  final String? extra;
  final Color? color;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Row(
        children: [
          if (color != null) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(child: Text(texto, style: tt.titleMedium)),
          if (extra != null) Text(extra!, style: tt.bodySmall),
          ?accion,
        ],
      ),
    );
  }
}

/// Varias filas dentro de una sola superficie, separadas por líneas finas.
class Grupo extends StatelessWidget {
  const Grupo({super.key, required this.children, this.sangria = 16});
  final List<Widget> children;

  /// Margen izquierdo de las líneas separadoras (para alinearlas con el texto).
  final double sangria;

  @override
  Widget build(BuildContext context) => Card(
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) Divider(indent: sangria, height: 1),
          children[i],
        ],
      ],
    ),
  );
}

/// Pantalla o sección vacía: qué falta y cómo empezar.
class Vacio extends StatelessWidget {
  const Vacio({
    super.key,
    required this.icono,
    required this.titulo,
    required this.texto,
  });
  final IconData icono;
  final String titulo, texto;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(
              icono,
              size: 30,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 16),
          Text(titulo, style: tt.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(texto, style: tt.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// Monto con cifras tabulares.
class Monto extends StatelessWidget {
  const Monto(
    this.texto, {
    super.key,
    this.color,
    this.fuerte = true,
    this.grande = false,
  });
  final String texto;
  final Color? color;
  final bool fuerte, grande;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final base = grande ? tt.titleLarge : tt.titleMedium;
    return Text(
      texto,
      style: base?.copyWith(
        color: color,
        fontWeight: fuerte ? FontWeight.w700 : FontWeight.w500,
        fontFeatures: cifras,
      ),
    );
  }
}
