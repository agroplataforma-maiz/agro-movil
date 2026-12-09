import 'package:flutter/material.dart';

class OpcionMenuPagina {
  final int valor;
  final String titulo;
  final IconData icono;

  const OpcionMenuPagina({
    required this.valor,
    required this.titulo,
    required this.icono,
  });
}

class MenuPaginasAgromaiz extends StatelessWidget {
  final int paginaActual;
  final List<OpcionMenuPagina> paginas;
  final ValueChanged<int> onSeleccionar;
  final String tooltip;

  const MenuPaginasAgromaiz({
    super.key,
    required this.paginaActual,
    required this.paginas,
    required this.onSeleccionar,
    this.tooltip = 'Cambiar de sección',
  });

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return PopupMenuButton<int>(
      tooltip: tooltip,
      initialValue: paginaActual,
      onSelected: onSeleccionar,
      icon: const Icon(Icons.menu_rounded),
      color: colores.surface,
      surfaceTintColor: colores.surfaceTint,
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (context) => paginas.map((pagina) {
        final activa = pagina.valor == paginaActual;
        return PopupMenuItem<int>(
          value: pagina.valor,
          child: Row(
            children: [
              Icon(
                pagina.icono,
                color: activa ? colores.primary : colores.onSurfaceVariant,
                size: 21,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  pagina.titulo,
                  style: TextStyle(
                    color: colores.onSurface,
                    fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (activa) ...[
                const SizedBox(width: 10),
                Icon(
                  Icons.check_circle_rounded,
                  color: colores.primary,
                  size: 18,
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }
}