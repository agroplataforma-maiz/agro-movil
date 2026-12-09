import 'package:flutter/material.dart';

class OpcionSelector {
  final String valor;
  final String etiqueta;
  const OpcionSelector(this.valor, this.etiqueta);
}

class SelectorGeneral extends StatefulWidget {
  final String titulo;
  final String? valor;
  final List<OpcionSelector> opciones;
  final ValueChanged<String?> onChanged;
  final bool obligatorio;
  final IconData icono;
  final bool permitirLimpiar;
  final double alturaMaxima;

  const SelectorGeneral({
    super.key,
    required this.titulo,
    required this.valor,
    required this.opciones,
    required this.onChanged,
    required this.icono,
    this.obligatorio = false,
    this.permitirLimpiar = false,
    this.alturaMaxima = 220,
  });

  @override
  State<SelectorGeneral> createState() => _SelectorGeneralState();
}

class _SelectorGeneralState extends State<SelectorGeneral> {
  bool _abierto = false;
  String _busqueda = '';

  void _seleccionar(String? valor) {
    setState(() {
      _abierto = false;
      _busqueda = '';
    });
    widget.onChanged(valor);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final esquema = theme.colorScheme;
    final esOscuro = theme.brightness == Brightness.dark;
    final fondo = esOscuro ? const Color(0xFF252D27) : Colors.white;
    final borde = esOscuro ? const Color(0xFF48564A) : const Color(0xFFDDE5D2);
    final verde = esquema.primary;
    final texto = esquema.onSurface;
    final secundario = esquema.onSurfaceVariant;
    final verdeSuave = esquema.primaryContainer;

    final opciones = widget.opciones
        .where(
          (opcion) =>
              opcion.etiqueta.toLowerCase().contains(_busqueda.toLowerCase()),
        )
        .toList();
    final seleccion = widget.opciones.where((o) => o.valor == widget.valor);
    final etiqueta = seleccion.isEmpty
        ? 'Seleccionar opción'
        : seleccion.first.etiqueta;

    return FormField<String>(
      key: ValueKey('${widget.titulo}-${widget.valor}'),
      initialValue: widget.valor,
      validator: widget.obligatorio
          ? (_) => widget.valor == null || widget.valor!.isEmpty
                ? 'Selecciona ${widget.titulo.toLowerCase()}'
                : null
          : null,
      builder: (estado) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () {
                FocusScope.of(context).unfocus();
                setState(() {
                  _abierto = !_abierto;
                  if (!_abierto) _busqueda = '';
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: fondo,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: estado.hasError
                        ? esquema.error
                        : _abierto
                        ? verde
                        : borde,
                    width: _abierto ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 37,
                      height: 37,
                      decoration: BoxDecoration(
                        color: verdeSuave,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(widget.icono, color: verde, size: 20),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.titulo,
                            style: TextStyle(color: secundario, fontSize: 11),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            etiqueta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: widget.valor == null ? secundario : texto,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _abierto ? .5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: verde,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _abierto
                ? Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: fondo,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: borde),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.opciones.length > 8)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
                              child: TextField(
                                onChanged: (texto) =>
                                    setState(() => _busqueda = texto),
                                style: const TextStyle(fontSize: 13),
                                decoration: InputDecoration(
                                  hintText: 'Buscar...',
                                  prefixIcon: Icon(
                                    Icons.search_rounded,
                                    color: verde,
                                    size: 19,
                                  ),
                                  isDense: true,
                                  filled: true,
                                  fillColor: esOscuro
                                      ? const Color(0xFF303B33)
                                      : const Color(0xFFF5F7F0),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(11),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ),
                          if (widget.permitirLimpiar)
                            _opcion(
                              context,
                              'Todas las opciones / Sin filtro',
                              Icons.filter_alt_off_outlined,
                              widget.valor == null,
                              () => _seleccionar(null),
                            ),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: widget.alturaMaxima,
                            ),
                            child: opciones.isEmpty
                                ? Padding(
                                    padding: EdgeInsets.all(18),
                                    child: Text(
                                      'No se encontraron opciones',
                                      style: TextStyle(
                                        color: secundario,
                                        fontSize: 12,
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    shrinkWrap: true,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 5,
                                    ),
                                    itemCount: opciones.length,
                                    itemBuilder: (context, i) {
                                      final opcion = opciones[i];
                                      return _opcion(
                                        context,
                                        opcion.etiqueta,
                                        Icons.check_rounded,
                                        widget.valor == opcion.valor,
                                        () => _seleccionar(opcion.valor),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          if (estado.hasError)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 5),
              child: Text(
                estado.errorText!,
                style: TextStyle(color: esquema.error, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _opcion(
    BuildContext context,
    String nombre,
    IconData icono,
    bool activa,
    VoidCallback alPulsar,
  ) {
    final esquema = Theme.of(context).colorScheme;
    final verde = esquema.primary;
    return Material(
      color: activa ? esquema.primaryContainer : Colors.transparent,
      child: InkWell(
        onTap: alPulsar,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  nombre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: esquema.onSurface,
                    fontWeight: activa ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
              if (activa) Icon(icono, size: 18, color: verde),
            ],
          ),
        ),
      ),
    );
  }
}