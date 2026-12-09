import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../widgets/selector_general_widget.dart';

class ConsentimientoScreen extends StatefulWidget {
  final String? usuarioId;

  const ConsentimientoScreen({super.key, this.usuarioId});

  @override
  State<ConsentimientoScreen> createState() => _ConsentimientoScreenState();
}

class _ConsentimientoScreenState extends State<ConsentimientoScreen> {
  final ApiService _api = ApiService();
  final _formKey = GlobalKey<FormState>();
  final _tipoController = TextEditingController();
  final _observacionesController = TextEditingController();

  static const _verde = Color(0xFF356B4F);
  static const _dorado = Color(0xFFD4A73A);
  static const _tierra = Color(0xFFF4EFE4);
  static const _borde = Color(0xFFD7DED8);
  static const _texto = Color(0xFF26332C);
  static const _secundario = Color(0xFF68736C);

  List<Map<String, dynamic>> _productores = [];
  List<Map<String, dynamic>> _consentimientos = [];
  String? _productorId;
  String? _usuarioActualId;
  Map<String, dynamic>? _editando;
  DateTime _fecha = DateTime.now();
  bool _autorizaFoto = false;
  bool _autorizaDatos = false;
  bool _autorizaPublicacion = false;
  bool _cargandoProductores = true;
  bool _cargandoConsentimientos = false;
  bool _guardando = false;
  bool _eliminando = false;
  int _pestana = 0;

  @override
  void initState() {
    super.initState();
    _usuarioActualId = widget.usuarioId;
    _cargarInicial();
  }

  @override
  void dispose() {
    _tipoController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  bool get _oscuro => Theme.of(context).brightness == Brightness.dark;
  Color get _fondo => _oscuro ? const Color(0xFF161E19) : _tierra;
  Color get _tarjetaColor => _oscuro ? const Color(0xFF243028) : Colors.white;
  Color get _tinta => _oscuro ? const Color(0xFFF2F4F0) : _texto;
  Color get _muted => _oscuro ? const Color(0xFFB3BFB5) : _secundario;
  Color get _linea => _oscuro ? const Color(0xFF445247) : _borde;
  Color get _inputColor =>
      _oscuro ? const Color(0xFF1C2720) : const Color(0xFFF8FAF8);

  String _valor(Map<String, dynamic> item, List<String> claves) {
    for (final clave in claves) {
      final valor = item[clave];
      if (valor != null &&
          valor.toString().trim().isNotEmpty &&
          valor.toString() != 'null') {
        return valor.toString().trim();
      }
    }
    return '';
  }

  String _nombreProductor(Map<String, dynamic> productor) {
    final nombreCompleto = _valor(productor, ['nombre_completo']);
    if (nombreCompleto.isNotEmpty) return nombreCompleto;
    final nombres = _valor(productor, ['nombres', 'nombre']);
    final apellidos = _valor(productor, ['apellidos']);
    final paterno = _valor(productor, ['apellido_paterno']);
    final materno = _valor(productor, ['apellido_materno']);
    final nombre = [
      nombres,
      apellidos.isNotEmpty ? apellidos : paterno,
      if (apellidos.isEmpty) materno,
    ].where((parte) => parte.isNotEmpty).join(' ');
    return nombre.isEmpty ? 'Productor sin nombre' : nombre;
  }

  Map<String, dynamic>? get _productorSeleccionado {
    for (final productor in _productores) {
      if (_valor(productor, ['id', 'productor_id']) == _productorId) {
        return productor;
      }
    }
    return null;
  }

  List<Map<String, dynamic>> _extraerLista(
    dynamic respuesta,
    List<String> claves,
  ) {
    dynamic valor = respuesta;
    if (valor is Map) {
      for (final clave in claves) {
        if (valor[clave] is List) {
          valor = valor[clave];
          break;
        }
        if (valor[clave] is Map) {
          final anidado = valor[clave];
          if (anidado['results'] is List) {
            valor = anidado['results'];
            break;
          }
          if (anidado['items'] is List) {
            valor = anidado['items'];
            break;
          }
        }
      }
    }
    if (valor is! List) {
      throw Exception('El servidor no devolvio una lista de registros.');
    }
    return valor
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> _cargarInicial() async {
    setState(() => _cargandoProductores = true);
    try {
      final resultados = await Future.wait<dynamic>([
        _api.obtenerProductores(),
        _api.obtenerMiPerfil().catchError((_) => <String, dynamic>{}),
      ]);
      final productores = _extraerLista(resultados[0], [
        'results',
        'data',
        'items',
        'productores',
      ]);
      final perfil = resultados[1];
      if (perfil is Map) {
        final mapa = Map<String, dynamic>.from(perfil);
        final usuarioAnidado = mapa['usuario'];
        final idPerfil = _valor(mapa, ['id', 'user_id', 'usuario_id']);
        final idAnidado = usuarioAnidado is Map
            ? _valor(Map<String, dynamic>.from(usuarioAnidado), [
                'id',
                'user_id',
              ])
            : '';
        _usuarioActualId ??= idPerfil.isNotEmpty ? idPerfil : idAnidado;
      }
      productores.sort(
        (a, b) => _nombreProductor(
          a,
        ).toLowerCase().compareTo(_nombreProductor(b).toLowerCase()),
      );
      if (!mounted) return;
      setState(() => _productores = productores);
    } catch (e) {
      if (mounted)
        _mensaje(
          'No se pudieron cargar los productores: ${_limpiarError(e)}',
          error: true,
        );
    } finally {
      if (mounted) setState(() => _cargandoProductores = false);
    }
  }

  Future<void> _seleccionarProductor(String? id) async {
    setState(() {
      _productorId = id;
      _consentimientos = [];
      _editando = null;
      _reiniciarCampos();
    });
    if (id != null && id.isNotEmpty) await _cargarConsentimientos();
  }

  Future<void> _cargarConsentimientos() async {
    final id = _productorId;
    if (id == null || id.isEmpty) return;
    setState(() => _cargandoConsentimientos = true);
    try {
      final registros = await _api.obtenerConsentimientos(productorId: id);
      if (!mounted || id != _productorId) return;
      setState(() => _consentimientos = registros);
    } catch (e) {
      if (mounted)
        _mensaje(
          'No se pudieron consultar los consentimientos: ${_limpiarError(e)}',
          error: true,
        );
    } finally {
      if (mounted && id == _productorId) {
        setState(() => _cargandoConsentimientos = false);
      }
    }
  }

  void _reiniciarCampos() {
    _tipoController.clear();
    _observacionesController.clear();
    _fecha = DateTime.now();
    _autorizaFoto = false;
    _autorizaDatos = false;
    _autorizaPublicacion = false;
  }

  void _nuevo() {
    setState(() {
      _editando = null;
      _reiniciarCampos();
      _pestana = 0;
    });
  }

  void _editar(Map<String, dynamic> registro) {
    setState(() {
      _editando = registro;
      _tipoController.text = _valor(registro, ['tipo']);
      _observacionesController.text = _valor(registro, ['observaciones']);
      _autorizaFoto = registro['autoriza_foto'] == true;
      _autorizaDatos = registro['autoriza_datos'] == true;
      _autorizaPublicacion = registro['autoriza_publicacion'] == true;
      _fecha = DateTime.tryParse(_valor(registro, ['fecha'])) ?? DateTime.now();
      _pestana = 0;
    });
  }

  String _fechaApi(DateTime fecha) =>
      '${fecha.year.toString().padLeft(4, '0')}-'
      '${fecha.month.toString().padLeft(2, '0')}-'
      '${fecha.day.toString().padLeft(2, '0')}';

  String _fechaVisible(String fecha) {
    final f = DateTime.tryParse(fecha);
    return f == null
        ? (fecha.isEmpty ? 'No disponible' : fecha)
        : '${f.day.toString().padLeft(2, '0')}/'
              '${f.month.toString().padLeft(2, '0')}/${f.year}';
  }

  Future<void> _elegirFecha() async {
    final seleccion = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Fecha del consentimiento',
    );
    if (seleccion != null && mounted) setState(() => _fecha = seleccion);
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    if (_productorId == null || _productorId!.isEmpty) {
      _mensaje('Selecciona un productor.', error: true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final registradoPor = _usuarioActualId;
    if (registradoPor == null || registradoPor.isEmpty) {
      _mensaje(
        'No se pudo identificar al usuario actual. Inicia sesion nuevamente o pasa usuarioId a la pantalla.',
        error: true,
      );
      return;
    }
    final idEditar = _editando == null
        ? null
        : _valor(_editando!, ['id', 'consentimiento_id']);
    if (_editando != null &&
        (idEditar == null || int.tryParse(idEditar) == null)) {
      _mensaje(
        'El consentimiento seleccionado no tiene un ID valido para actualizar.',
        error: true,
      );
      return;
    }

    final cuerpo = <String, dynamic>{
      'fecha': _fechaApi(_fecha),
      'tipo': _tipoController.text.trim(),
      'autoriza_foto': _autorizaFoto,
      'autoriza_datos': _autorizaDatos,
      'autoriza_publicacion': _autorizaPublicacion,
      'observaciones': _observacionesController.text.trim(),
      'registrado_por': registradoPor,
    };
    setState(() => _guardando = true);
    try {
      if (_editando == null) {
        await _api.crearConsentimiento({
          'productor_id': _productorId,
          ...cuerpo,
        });
      } else {
        await _api.actualizarConsentimiento(int.parse(idEditar!), cuerpo);
      }
      if (!mounted) return;
      final editado = _editando != null;
      setState(() {
        _editando = null;
        _reiniciarCampos();
        _pestana = 1;
      });
      _mensaje(
        editado
            ? 'Consentimiento actualizado correctamente.'
            : 'Consentimiento registrado correctamente.',
      );
      await _cargarConsentimientos();
    } catch (e) {
      if (mounted)
        _mensaje('No se pudo guardar: ${_limpiarError(e)}', error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _eliminar(Map<String, dynamic> registro) async {
    final id = int.tryParse(_valor(registro, ['id', 'consentimiento_id']));
    if (id == null) {
      _mensaje(
        'El consentimiento no tiene un identificador valido.',
        error: true,
      );
      return;
    }
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar consentimiento'),
        content: const Text(
          'Se eliminara el registro de consentimiento del productor. Esta accion no se puede deshacer. ¿Deseas continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB85C38),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    setState(() => _eliminando = true);
    try {
      await _api.eliminarConsentimiento(id);
      if (!mounted) return;
      if (_editando != null &&
          _valor(_editando!, ['id', 'consentimiento_id']) == '$id') {
        _nuevo();
      }
      _mensaje('Consentimiento eliminado correctamente.');
      await _cargarConsentimientos();
    } catch (e) {
      if (mounted)
        _mensaje('No se pudo eliminar: ${_limpiarError(e)}', error: true);
    } finally {
      if (mounted) setState(() => _eliminando = false);
    }
  }

  String _limpiarError(Object error) => error
      .toString()
      .replaceFirst(RegExp(r'^Exception:\s*'), '')
      .replaceFirst(RegExp(r'^ErrorServidorException:\s*'), '');

  void _mensaje(String mensaje, {bool error = false}) {
    if (!mounted) return;
    final color = error ? const Color(0xFFB85C38) : _verde;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _tarjetaColor,
        elevation: 5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color.withValues(alpha: 0.5)),
        ),
        content: Row(
          children: [
            Icon(
              error
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: color,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                mensaje,
                style: GoogleFonts.spaceMono(fontSize: 10, color: _tinta),
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle _mono({double size = 10, Color? color, FontWeight? weight}) =>
      GoogleFonts.spaceMono(
        fontSize: size,
        color: color ?? _tinta,
        fontWeight: weight,
      );

  Widget _card({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(20),
  }) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: _tarjetaColor,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _linea),
      boxShadow: _oscuro
          ? null
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
    ),
    child: child,
  );

  Widget _encabezado() => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: _verde,
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.12),
          blurRadius: 16,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _dorado, width: 2),
                color: Colors.white.withValues(alpha: 0.08),
              ),
              child: const Icon(
                Icons.verified_user_outlined,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GESTION SOCIAL  /  AGROMAIZ',
                    style: _mono(
                      size: 9,
                      color: Colors.white70,
                      weight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Consentimiento',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 29,
                      color: _dorado,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Autorizaciones del productor',
                    style: _mono(size: 10, color: Colors.white),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Actualizar productores',
              onPressed: _cargandoProductores ? null : _cargarInicial,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Divider(color: Colors.white.withValues(alpha: 0.2)),
        const SizedBox(height: 8),
        Text(
          'Consulta, registra y administra los permisos de uso de imagenes, datos y publicaciones.',
          style: _mono(size: 10, color: Colors.white70),
        ),
      ],
    ),
  );

  Widget _seccionProductor() {
    final seleccionado = _productorSeleccionado;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.people_outline_rounded, color: _verde),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '01  Seleccionar productor',
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 22,
                    color: _tinta,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_cargandoProductores)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else ...[
            SelectorGeneral(
              titulo: 'Productor',
              icono: Icons.person_search_outlined,
              valor: _productorId,
              obligatorio: true,
              opciones: _productores
                  .map(
                    (p) => OpcionSelector(
                      _valor(p, ['id', 'productor_id']),
                      _nombreProductor(p),
                    ),
                  )
                  .where((opcion) => opcion.valor.isNotEmpty)
                  .toList(),
              onChanged: _seleccionarProductor,
            ),
            if (_productores.isEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'No se encontraron productores. Revisa tu conexion y los permisos de tu usuario.',
                style: _mono(color: _muted),
              ),
              TextButton.icon(
                onPressed: _cargarInicial,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ],
          if (seleccionado != null) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: _inputColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _linea),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'RESUMEN DEL PRODUCTOR',
                    style: _mono(
                      size: 9,
                      color: _muted,
                      weight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _nombreProductor(seleccionado),
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 21,
                      color: _tinta,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _dato(
                    Icons.phone_outlined,
                    'Telefono',
                    _valor(seleccionado, ['telefono', 'celular']),
                  ),
                  _dato(
                    Icons.mail_outline,
                    'Correo',
                    _valor(seleccionado, [
                      'correo_electronico',
                      'email',
                      'correo',
                    ]),
                  ),
                  if (_valor(seleccionado, [
                    'comunidad_nombre',
                    'comunidad',
                  ]).isNotEmpty)
                    _dato(
                      Icons.place_outlined,
                      'Comunidad',
                      _valor(seleccionado, ['comunidad_nombre', 'comunidad']),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dato(IconData icono, String titulo, String valor) => Padding(
    padding: const EdgeInsets.only(top: 7),
    child: Row(
      children: [
        Icon(icono, size: 16, color: _verde),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            '$titulo: ${valor.isEmpty ? 'No disponible' : valor}',
            style: _mono(size: 10, color: _muted),
          ),
        ),
      ],
    ),
  );

  Widget _pestanas() => _card(
    padding: const EdgeInsets.all(5),
    child: Row(
      children: [
        Expanded(
          child: _tab(
            0,
            Icons.edit_note_rounded,
            _editando == null ? 'Registrar' : 'Editar',
          ),
        ),
        Expanded(
          child: _tab(
            1,
            Icons.history_rounded,
            'Historial (${_consentimientos.length})',
          ),
        ),
      ],
    ),
  );

  Widget _tab(int indice, IconData icono, String texto) => InkWell(
    onTap: () => setState(() => _pestana = indice),
    borderRadius: BorderRadius.circular(12),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: _pestana == indice
            ? (_oscuro ? const Color(0xFF365040) : _tierra)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icono, color: _pestana == indice ? _verde : _muted, size: 19),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _mono(size: 10, color: _tinta, weight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ),
  );

  InputDecoration _decoracion(
    String etiqueta,
    IconData icono, {
    String? ayuda,
  }) => InputDecoration(
    labelText: etiqueta,
    hintText: ayuda,
    labelStyle: _mono(size: 10, color: _muted),
    hintStyle: _mono(size: 9, color: _muted),
    prefixIcon: Icon(icono, color: _verde, size: 20),
    filled: true,
    fillColor: _inputColor,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: _linea),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: _linea),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _verde, width: 1.5),
    ),
  );

  Widget _permiso({
    required String titulo,
    required String descripcion,
    required IconData icono,
    required bool valor,
    required ValueChanged<bool> onChanged,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: _inputColor,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _linea),
    ),
    child: SwitchListTile.adaptive(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      secondary: Icon(icono, color: _verde),
      title: Text(titulo, style: _mono(size: 11, weight: FontWeight.bold)),
      subtitle: Text(descripcion, style: _mono(size: 9, color: _muted)),
      value: valor,
      activeColor: _verde,
      onChanged: _guardando ? null : onChanged,
    ),
  );

  Widget _formulario() => _card(
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.fact_check_outlined, color: _verde),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _editando == null
                      ? '02  Nuevo consentimiento'
                      : '02  Modificar consentimiento',
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 22,
                    color: _tinta,
                  ),
                ),
              ),
              if (_editando != null)
                TextButton(
                  onPressed: _guardando ? null : _nuevo,
                  child: const Text('Cancelar edicion'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Los permisos se registran por separado. Desactiva los que el productor no autorice.',
            style: _mono(size: 9, color: _muted),
          ),
          const SizedBox(height: 20),
          InkWell(
            onTap: _guardando ? null : _elegirFecha,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: _decoracion(
                'Fecha del consentimiento',
                Icons.event_outlined,
              ),
              child: Text(
                _fechaVisible(_fechaApi(_fecha)),
                style: _mono(size: 11),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _tipoController,
            maxLength: 100,
            style: _mono(size: 11),
            decoration: _decoracion(
              'Tipo de consentimiento',
              Icons.description_outlined,
              ayuda: 'Indica el tipo acordado con el productor',
            ),
            validator: (valor) => valor == null || valor.trim().isEmpty
                ? 'Indica el tipo de consentimiento'
                : null,
          ),
          const SizedBox(height: 12),
          Text(
            'AUTORIZACIONES',
            style: _mono(size: 9, color: _muted, weight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          _permiso(
            titulo: 'Uso de fotografias',
            descripcion: 'Autoriza el uso de fotografias del productor',
            icono: Icons.photo_camera_outlined,
            valor: _autorizaFoto,
            onChanged: (v) => setState(() => _autorizaFoto = v),
          ),
          _permiso(
            titulo: 'Uso de datos',
            descripcion: 'Autoriza el uso de los datos registrados',
            icono: Icons.storage_outlined,
            valor: _autorizaDatos,
            onChanged: (v) => setState(() => _autorizaDatos = v),
          ),
          _permiso(
            titulo: 'Publicacion',
            descripcion: 'Autoriza la publicacion de la informacion',
            icono: Icons.public_outlined,
            valor: _autorizaPublicacion,
            onChanged: (v) => setState(() => _autorizaPublicacion = v),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _observacionesController,
            maxLines: 4,
            style: _mono(size: 11),
            decoration: _decoracion(
              'Observaciones',
              Icons.notes_outlined,
              ayuda:
                  'Condiciones, alcances o restricciones indicadas por el productor',
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _guardando ? null : _guardar,
              icon: _guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      _editando == null
                          ? Icons.save_outlined
                          : Icons.check_circle_outline,
                    ),
              label: Text(
                _guardando
                    ? 'GUARDANDO...'
                    : _editando == null
                    ? 'REGISTRAR CONSENTIMIENTO'
                    : 'GUARDAR CAMBIOS',
                style: _mono(
                  size: 10,
                  color: Colors.white,
                  weight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _verde,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Los cambios requieren conexion al servidor. Registra el consentimiento solamente despues de obtener la autorizacion del productor.',
            textAlign: TextAlign.center,
            style: _mono(size: 8, color: _muted),
          ),
        ],
      ),
    ),
  );

  Widget _estadoPermiso(String nombre, dynamic valor) {
    final autorizado = valor == true;
    final color = autorizado ? _verde : const Color(0xFFB85C38);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            autorizado ? Icons.check_circle_outline : Icons.cancel_outlined,
            color: color,
            size: 15,
          ),
          const SizedBox(width: 5),
          Text(
            '$nombre: ${autorizado ? 'Si' : 'No'}',
            style: _mono(size: 9, color: _tinta),
          ),
        ],
      ),
    );
  }

  Widget _historial() => _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.history_rounded, color: _verde),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Consentimientos registrados',
                style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: _tinta),
              ),
            ),
            IconButton(
              tooltip: 'Actualizar listado',
              onPressed: _cargandoConsentimientos
                  ? null
                  : _cargarConsentimientos,
              icon: const Icon(Icons.refresh_rounded, color: _verde),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_cargandoConsentimientos)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(25),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_consentimientos.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.assignment_turned_in_outlined,
                    size: 45,
                    color: _muted,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Este productor no tiene consentimientos registrados.',
                    textAlign: TextAlign.center,
                    style: _mono(size: 10, color: _muted),
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: _nuevo,
                    icon: const Icon(Icons.add),
                    label: const Text('Registrar uno'),
                  ),
                ],
              ),
            ),
          )
        else
          ..._consentimientos.map((registro) => _registro(registro)),
      ],
    ),
  );

  Widget _registro(Map<String, dynamic> registro) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: _inputColor,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _linea),
    ),
    child: ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      leading: const Icon(Icons.verified_user_outlined, color: _verde),
      title: Text(
        _valor(registro, ['tipo']).isEmpty
            ? 'Consentimiento'
            : _valor(registro, ['tipo']),
        style: _mono(size: 11, weight: FontWeight.bold),
      ),
      subtitle: Text(
        _fechaVisible(_valor(registro, ['fecha'])),
        style: _mono(size: 9, color: _muted),
      ),
      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      children: [
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            _estadoPermiso('Fotos', registro['autoriza_foto']),
            _estadoPermiso('Datos', registro['autoriza_datos']),
            _estadoPermiso('Publicacion', registro['autoriza_publicacion']),
          ],
        ),
        if (_valor(registro, ['observaciones']).isNotEmpty) ...[
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'OBSERVACIONES',
              style: _mono(size: 8, color: _muted, weight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 5),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _valor(registro, ['observaciones']),
              style: _mono(size: 10),
            ),
          ),
        ],
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _eliminando || _guardando
                    ? null
                    : () => _editar(registro),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _eliminando || _guardando
                    ? null
                    : () => _eliminar(registro),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Eliminar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB85C38),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _fondo,
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 950),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _encabezado(),
                const SizedBox(height: 18),
                _seccionProductor(),
                if (_productorSeleccionado != null) ...[
                  const SizedBox(height: 18),
                  _pestanas(),
                  const SizedBox(height: 18),
                  if (_pestana == 0) _formulario() else _historial(),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}