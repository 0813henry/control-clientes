import 'package:flutter/material.dart';

import '../tema/app_tema.dart';

/// La cifra principal de una pantalla (por cobrar, balance...), en tinta sobre el papel.
/// Si se da [avance], dibuja la barra "cobrado / total" que identifica a la app.
class TarjetaDestacada extends StatelessWidget {
  const TarjetaDestacada({
    super.key,
    required this.etiqueta,
    required this.valor,
    this.detalles = const [],
    this.avance,
    this.avanceTexto,
    this.margin = const EdgeInsets.fromLTRB(16, 4, 16, 8),
  });

  final String etiqueta;
  final String valor;

  /// Pares (texto, valor) en pequeño bajo la cifra.
  final List<(String, String)> detalles;

  /// (hecho, total) para la barra.
  final (int, int)? avance;
  final String? avanceTexto;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final tt = Theme.of(context).textTheme;
    final acento = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF7FF0C0)
        : const Color(0xFF3FD49B);
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: c.destacadoFondo,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: tt.bodyMedium?.copyWith(color: c.destacadoSuave),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              valor,
              style: tt.displaySmall?.copyWith(color: c.destacadoTexto),
            ),
          ),
          if (avance case (final hecho, final total)) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total <= 0 ? 0 : (hecho / total).clamp(0.0, 1.0),
                minHeight: 8,
                color: acento,
                backgroundColor: c.destacadoTexto.withValues(alpha: 0.14),
              ),
            ),
            if (avanceTexto != null) ...[
              const SizedBox(height: 8),
              Text(
                avanceTexto!,
                style: tt.bodySmall?.copyWith(color: c.destacadoSuave),
              ),
            ],
          ],
          if (detalles.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                for (final (i, (t, v)) in detalles.indexed) ...[
                  if (i > 0)
                    Container(
                      width: 1,
                      height: 32,
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      color: c.destacadoTexto.withValues(alpha: 0.14),
                    ),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t,
                          style: tt.bodySmall?.copyWith(
                            color: c.destacadoSuave,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            v,
                            style: tt.titleMedium?.copyWith(
                              color: c.destacadoTexto,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
