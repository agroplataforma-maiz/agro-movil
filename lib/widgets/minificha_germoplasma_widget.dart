import 'package:flutter/material.dart';
import 'package:Agromaiz/models/germoplasma_model.dart';
import 'package:Agromaiz/models/comunidad_model.dart';

class MinifichaGermoplasma extends StatefulWidget {
  const MinifichaGermoplasma({
    super.key,
    required this.germoplasma,
    this.comunidad,
    this.nombreRaza,
    this.nombreColorGrano,
    this.nombreEstadoConservacion,
    this.onVerFichaCompleta,
  });

  final GermoplasmaModel germoplasma;
  final ComunidadModel? comunidad;
  final String? nombreRaza;
  final String? nombreColorGrano;
  final String? nombreEstadoConservacion;
  final VoidCallback? onVerFichaCompleta;

  @override
  State<MinifichaGermoplasma> createState() => _MinifichaGermoplasmaState();
}

class _MinifichaGermoplasmaState extends State<MinifichaGermoplasma> {
  bool _expandida = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colores = theme.colorScheme;
    final g = widget.germoplasma;
    final titulo = g.nombreLocal.trim().isNotEmpty
        ? g.nombreLocal
        : (g.identificador.trim().isNotEmpty
              ? g.identificador
              : g.codigoAccesion);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expandida = !_expandida),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: colores.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.grass_rounded,
                      color: colores.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          g.identificador.trim().isNotEmpty
                              ? g.identificador
                              : g.codigoAccesion,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colores.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(_expandida ? Icons.expand_less : Icons.expand_more),
                ],
              ),
            ),
          ),
          if (_expandida) ...[
            Divider(height: 1, color: theme.dividerColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                children: [
                  _dato(
                    context,
                    'Nombre en lengua originaria',
                    _texto(g.nombreLenguaOrig),
                  ),
                  _dato(
                    context,
                    'Raza / complejo racial',
                    _texto(widget.nombreRaza),
                  ),
                  _dato(
                    context,
                    'Color de grano',
                    _texto(widget.nombreColorGrano),
                  ),
                  _dato(context, 'Ciclo vegetativo', _texto(g.cicloVegetativo)),
                  _dato(
                    context,
                    'Duración',
                    g.duracionDias == null
                        ? 'Sin registrar'
                        : '${g.duracionDias} días',
                  ),
                  _dato(context, 'Comunidad', _texto(widget.comunidad?.nombre)),
                  _dato(
                    context,
                    'Estado de conservación',
                    _texto(widget.nombreEstadoConservacion),
                  ),
                  _dato(context, 'Estado del registro', _texto(g.estado)),
                  if ((g.notas).trim().isNotEmpty)
                    _dato(context, 'Notas', g.notas),
                  if (widget.onVerFichaCompleta != null) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: widget.onVerFichaCompleta,
                        icon: const Icon(Icons.article_outlined),
                        label: const Text('Ver ficha técnica completa'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _texto(String? valor) =>
      valor == null || valor.trim().isEmpty ? 'Sin registrar' : valor.trim();

  Widget _dato(BuildContext context, String etiqueta, String valor) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              etiqueta,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}