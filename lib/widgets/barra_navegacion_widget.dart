import 'package:flutter/material.dart';

class OpcionBarraAgromaiz {
  final String etiqueta;
  final IconData icono;
  final IconData? iconoSeleccionado;
  final String? tooltip;

  const OpcionBarraAgromaiz({
    required this.etiqueta,
    required this.icono,
    this.iconoSeleccionado,
    this.tooltip,
  });
}

class BarraNavegacionAgromaiz extends StatelessWidget {
  final int paginaActual;
  final List<OpcionBarraAgromaiz> paginas;
  final ValueChanged<int> onSeleccionar;
  final bool habilitada;

  const BarraNavegacionAgromaiz({
    super.key,
    required this.paginaActual,
    required this.paginas,
    required this.onSeleccionar,
    this.habilitada = true,
  }) : assert(
         paginas.length >= 2 && paginas.length <= 5,
         'La barra necesita entre 2 y 5 secciones.',
       );

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final indice = paginaActual.clamp(0, paginas.length - 1).toInt();
    return NavigationBar(
      selectedIndex: indice,
      onDestinationSelected: habilitada ? onSeleccionar : (_) {},
      backgroundColor: esquema.surface,
      indicatorColor: esquema.primaryContainer,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      height: 72,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      animationDuration: const Duration(milliseconds: 320),
      destinations: paginas.map((pagina) {
        return NavigationDestination(
          icon: Icon(pagina.icono),
          selectedIcon: Icon(
            pagina.iconoSeleccionado ?? pagina.icono,
            color: esquema.onPrimaryContainer,
          ),
          label: pagina.etiqueta,
          tooltip: pagina.tooltip ?? pagina.etiqueta,
        );
      }).toList(),
    );
  }
}
