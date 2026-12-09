import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:Agromaiz/widgets/barra_navegacion_widget.dart';
//import 'package:Agromaiz/widgets/menu_paginas_agromaiz_widget.dart';
import 'package:Agromaiz/services/consulta_offline_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Agromaiz/models/comunidad_model.dart';
import 'package:Agromaiz/models/germoplasma_model.dart';
import 'package:Agromaiz/models/parcela_model.dart';
import 'package:Agromaiz/models/usuario_model.dart';
import 'package:Agromaiz/models/muestra_nutrimental_model.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/repo/muestra_nutrimental_offline_repo.dart';
import 'package:Agromaiz/widgets/selector_general_widget.dart';

enum _TipoNotificacion { exito, error, aviso }

class MuestraScreen extends StatefulWidget {
  const MuestraScreen({super.key, required this.usuario});

  final Usuario usuario;

  @override
  State<MuestraScreen> createState() => _MuestraScreenState();
}

class _MuestraScreenState extends State<MuestraScreen> {
  final ApiService _apiService = ApiService();
  String? condicionSeleccionada;

  ThemeData get theme => Theme.of(context);
  ColorScheme get colores => theme.colorScheme;
  Color get verde => colores.primary;
  Color get fondo => theme.scaffoldBackgroundColor;
  Color get texto => colores.onSurface;
  Color get secundario => colores.onSurfaceVariant;
  Color get borde => theme.dividerColor;
  Color get fondoInput => colores.surfaceContainerHighest;
  Color get verdeSuave => colores.primaryContainer;
  Color get sobreVerde => colores.onPrimary;
  Color get sobreVerdeSuave => colores.onPrimaryContainer;
  Color get superficieTarjeta => colores.surface;
  Color get dorado => colores.tertiary;
  Color get doradoSuave => colores.tertiaryContainer;
  Color get sobreDoradoSuave => colores.onTertiaryContainer;
  final MuestraNutrimentalOfflineRepo _offlineRepo =
      MuestraNutrimentalOfflineRepo();
  List<Map<String, dynamic>> _enviosLocales = [];
  bool _sincronizando = false;
  String? _avisoSincronizacion;
  final Map<TextEditingController, bool> _modoManualColor = {};
  String get _usuarioLocal => widget.usuario.username;

  final codigoController = TextEditingController();
  final pesoMuestraController = TextEditingController();
  final condicionController = TextEditingController();
  final laboratorioController = TextEditingController();
  final notasController = TextEditingController();

  List<ComunidadModel> comunidades = [];
  List<GermoplasmaModel> germoplasmas = [];
  List<ParcelaModel> parcelas = [];
  List<MuestraNutrimentalModel> muestras = [];

  ComunidadModel? comunidadSeleccionada;
  GermoplasmaModel? germoplasmaSeleccionado;
  ParcelaModel? parcelaSeleccionada;

  DateTime fechaColecta = DateTime.now();
  DateTime fechaAnalisis = DateTime.now();

  bool cargando = true;
  bool guardando = false;

  int vistaActual = 0;

  final List<_SubmuestraForm> submuestras = [_SubmuestraForm(numero: 1)];

  @override
  void initState() {
    super.initState();
    _eliminarBorradorAnterior();
    cargarDatos();
  }

  @override
  void dispose() {
    codigoController.dispose();
    pesoMuestraController.dispose();
    condicionController.dispose();
    laboratorioController.dispose();
    notasController.dispose();
    for (final item in submuestras) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _eliminarBorradorAnterior() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(
        'agromaiz_muestra_nutrimental_${widget.usuario.username}',
      );
    } catch (e) {
      debugPrint('No se pudo limpiar el borrador antiguo: $e');
    }
  }

  Future<void> _cargarEnviosLocales() async {
    final registros = await _offlineRepo.registros(_usuarioLocal);
    if (mounted) setState(() => _enviosLocales = registros);
  }

  Future<void> _actualizarMuestrasServidor() async {
    final datos = await _apiService.obtenerMuestrasNutrimentales();
    await ConsultaOffline.guardarMuestras(
      datos
          .map(
            (m) => <String, dynamic>{
              ...m.toJson(),
              'id': m.id,
              'created_at': m.createdAt,
              'updated_at': m.updatedAt,
            },
          )
          .toList(),
    );
    if (mounted) setState(() => muestras = datos);
  }

  Future<void> cargarDatos() async {
    if (mounted) setState(() => cargando = true);
    final lc = await ConsultaOffline.modelos<ComunidadModel>(
      'comunidades_offline',
      ComunidadModel.fromJson,
    );
    final lg = await ConsultaOffline.modelos<GermoplasmaModel>(
      'germoplasmas_offline',
      GermoplasmaModel.fromJson,
    );
    final lp = await ConsultaOffline.modelos<ParcelaModel>(
      'parcelas_offline',
      ParcelaModel.fromJson,
    );
    final lm = <MuestraNutrimentalModel>[];
    for (final fila in await ConsultaOffline.leerMuestras()) {
      try {
        lm.add(MuestraNutrimentalModel.fromJson(fila));
      } catch (e) {
        debugPrint('Muestra local inválida: $e');
      }
    }
    if (!mounted) return;
    setState(() {
      if (lc.isNotEmpty) comunidades = lc;
      if (lg.isNotEmpty) germoplasmas = lg;
      if (lp.isNotEmpty) parcelas = lp;
      if (lm.isNotEmpty) muestras = lm;
      _reconciliarSelecciones();
      cargando = false;
    });
    await _cargarEnviosLocales();
    try {
      final datos = await _apiService.obtenerComunidades();
      if (mounted)
        setState(() {
          comunidades = datos;
          _reconciliarSelecciones();
        });
    } catch (e) {
      debugPrint('Comunidades: caché local ($e)');
    }
    try {
      final datos = await _apiService.obtenerGermoplasmas();
      if (mounted)
        setState(() {
          germoplasmas = datos;
          _reconciliarSelecciones();
        });
    } catch (e) {
      debugPrint('Germoplasma: caché local ($e)');
    }
    try {
      final datos = await _apiService.obtenerParcelas();
      if (mounted)
        setState(() {
          parcelas = datos;
          _reconciliarSelecciones();
        });
    } catch (e) {
      debugPrint('Parcelas: caché local ($e)');
    }
    try {
      await _actualizarMuestrasServidor();
    } catch (e) {
      debugPrint('Muestras: cache local ($e)');
    }
    if (mounted) setState(() => cargando = false);
    await _sincronizarPendientes(silencioso: true);
  }

  Future<void> seleccionarFecha({required bool colecta}) async {
    final actual = colecta ? fechaColecta : fechaAnalisis;
    final fecha = await showDatePicker(
      context: context,
      initialDate: actual,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (fecha == null || !mounted) return;
    setState(() {
      if (colecta) {
        fechaColecta = fecha;
      } else {
        fechaAnalisis = fecha;
      }
    });
  }

  Future<void> guardarMuestra() async {
    FocusScope.of(context).unfocus();

    final codigo = codigoController.text.trim();
    final peso = double.tryParse(
      pesoMuestraController.text.trim().replaceAll(',', '.'),
    );

    if (codigo.isEmpty ||
        comunidadSeleccionada?.id == null ||
        germoplasmaSeleccionado?.id == null ||
        parcelaSeleccionada?.id == null ||
        peso == null ||
        condicionSeleccionada == null ||
        laboratorioController.text.trim().isEmpty) {
      mostrarMensaje(
        'Completa los campos obligatorios de la muestra.',
        tipo: _TipoNotificacion.error,
      );
      return;
    }

    final formulariosValidos = <SubmuestraNutrimentalModel>[];
    for (final form in submuestras) {
      final sub = form.crearModelo();
      if (sub == null) {
        mostrarMensaje(
          'Completa todos los datos de cada submuestra.',
          tipo: _TipoNotificacion.error,
        );
        return;
      }
      formulariosValidos.add(sub);
    }

    if (muestras.any((m) => m.codigoMuestra.trim() == codigo)) {
      mostrarMensaje(
        'Ya existe una muestra registrada con ese codigo.',
        tipo: _TipoNotificacion.error,
      );
      return;
    }

    setState(() => guardando = true);

    try {
      final muestra = MuestraNutrimentalModel(
        codigoMuestra: codigo,
        germoplasmaId: germoplasmaSeleccionado!.id!,
        parcelaId: parcelaSeleccionada!.id!,
        comunidadId: comunidadSeleccionada!.id!.toString(),
        fechaColecta: _fechaIso(fechaColecta),
        pesoMuestraG: peso,
        condicionMuestra: condicionSeleccionada!,
        laboratorio: laboratorioController.text.trim(),
        fechaAnalisis: _fechaIso(fechaAnalisis),
        notas: notasController.text.trim(),
        submuestras: formulariosValidos,
      );

      await _offlineRepo.guardar(usuario: _usuarioLocal, muestra: muestra);
      if (!mounted) return;
      setState(() {
        limpiarFormulario();
        vistaActual = 1;
      });
      await _cargarEnviosLocales();
      mostrarMensaje(
        'Muestra guardada en el dispositivo. Intentando sincronizar...',
        tipo: _TipoNotificacion.aviso,
      );
      await _sincronizarPendientes(silencioso: true);
      if (mounted) {
        final pendiente = _enviosLocales.any(
          (fila) =>
              fila['codigo_muestra'] == codigo &&
              fila['estado'] != 'sincronizado',
        );
        mostrarMensaje(
          pendiente
              ? 'Muestra guardada offline. Puedes sincronizarla en Registros.'
              : 'Muestra sincronizada correctamente.',
          tipo: pendiente ? _TipoNotificacion.aviso : _TipoNotificacion.exito,
        );
      }
    } catch (e) {
      if (!mounted) return;
      mostrarMensaje(
        'No se pudo registrar la muestra: $e',
        tipo: _TipoNotificacion.error,
      );
    } finally {
      if (mounted) setState(() => guardando = false);
    }
  }

  void limpiarFormulario() {
    codigoController.clear();
    pesoMuestraController.clear();
    condicionController.clear();
    laboratorioController.clear();
    notasController.clear();
    final anteriores = List<_SubmuestraForm>.from(submuestras);
    _modoManualColor.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final item in anteriores) {
        item.dispose();
      }
    });
    submuestras
      ..clear()
      ..add(_SubmuestraForm(numero: 1));
    comunidadSeleccionada = null;
    germoplasmaSeleccionado = null;
    parcelaSeleccionada = null;
    fechaColecta = DateTime.now();
    fechaAnalisis = DateTime.now();
  }

  String _fechaIso(DateTime fecha) =>
      '${fecha.year.toString().padLeft(4, '0')}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';

  void _reconciliarSelecciones() {
    final idComunidad = comunidadSeleccionada?.id?.toString();
    final idGermoplasma = germoplasmaSeleccionado?.id?.toString();
    final idParcela = parcelaSeleccionada?.id?.toString();

    if (comunidades.isNotEmpty) {
      ComunidadModel? seleccion;
      for (final item in comunidades) {
        if (item.activo && item.id?.toString() == idComunidad) {
          seleccion = item;
          break;
        }
      }
      comunidadSeleccionada = seleccion;
    }
    if (germoplasmas.isNotEmpty) {
      GermoplasmaModel? seleccion;
      for (final item in germoplasmas) {
        if (item.id?.toString() == idGermoplasma) {
          seleccion = item;
          break;
        }
      }
      germoplasmaSeleccionado = seleccion;
    }
    if (parcelas.isNotEmpty) {
      ParcelaModel? seleccion;
      for (final item in parcelas) {
        if (item.id?.toString() == idParcela) {
          seleccion = item;
          break;
        }
      }
      parcelaSeleccionada = seleccion;
    }
  }

  Future<void> _sincronizarPendientes({
    bool silencioso = false,
    bool permitirReintentoIncierto = false,
  }) async {
    if (_sincronizando) return;
    if (mounted) setState(() => _sincronizando = true);
    try {
      final resultado = await _offlineRepo.sincronizar(
        _apiService,
        usuario: _usuarioLocal,
        permitirReintentoIncierto: permitirReintentoIncierto,
      );
      await _cargarEnviosLocales();
      if (resultado.sincronizadas > 0) {
        try {
          await _actualizarMuestrasServidor();
        } catch (e) {
          debugPrint(
            'La muestra se envio, pero fallo la actualizacion de cache: $e',
          );
        }
      }
      if (mounted) {
        setState(() => _avisoSincronizacion = resultado.mensaje);
        if (!silencioso) {
          mostrarMensaje(
            resultado.mensaje ??
                '${resultado.sincronizadas} sincronizada(s), '
                    '${resultado.pendientes} pendiente(s), '
                    '${resultado.porVerificar} por verificar.',
            tipo:
                resultado.conError > 0 ||
                    (resultado.mensaje?.startsWith('No se pudo') ?? false)
                ? _TipoNotificacion.error
                : resultado.pendientes > 0 || resultado.porVerificar > 0
                ? _TipoNotificacion.aviso
                : _TipoNotificacion.exito,
          );
        }
      }
    } catch (e) {
      debugPrint('Sincronizacion de muestras: $e');
      if (mounted) {
        setState(() => _avisoSincronizacion = e.toString());
        if (!silencioso)
          mostrarMensaje(
            'No se pudo sincronizar: $e',
            tipo: _TipoNotificacion.error,
          );
      }
    } finally {
      if (mounted) setState(() => _sincronizando = false);
    }
  }

  Future<void> _confirmarReintento() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reintentar envios sin confirmar'),
        content: const Text(
          'Una solicitud anterior pudo llegar al servidor sin devolver '
          'respuesta. Se consultara el servidor primero, pero si aun no '
          'aparece, reenviarla podria generar un duplicado. '
          '¿Deseas continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
    if (confirmar == true && mounted) {
      await _sincronizarPendientes(permitirReintentoIncierto: true);
    }
  }

  Future<void> _eliminarRegistroPendiente(Map<String, dynamic> fila) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar muestra local'),
        content: Text(
          '¿Eliminar la muestra ${fila['codigo_muestra']} '
          'que aun no se ha sincronizado?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    final eliminada = await _offlineRepo.eliminarPendiente(
      _usuarioLocal,
      fila['clave'].toString(),
    );
    await _cargarEnviosLocales();
    if (mounted)
      mostrarMensaje(
        eliminada
            ? 'Muestra pendiente eliminada del dispositivo.'
            : 'No se elimino: el envio requiere verificacion.',
        tipo: eliminada ? _TipoNotificacion.exito : _TipoNotificacion.error,
      );
  }

  void mostrarMensaje(
    String mensaje, {
    _TipoNotificacion tipo = _TipoNotificacion.exito,
  }) {
    if (!mounted) return;
    final esError = tipo == _TipoNotificacion.error;
    final esAviso = tipo == _TipoNotificacion.aviso;
    final color = esError
        ? const Color(0xFFE58A2B)
        : esAviso
        ? colores.tertiary
        : const Color(0xFF285D40);
    final icono = esError
        ? Icons.info_outline_rounded
        : esAviso
        ? Icons.cloud_upload_outlined
        : Icons.check_circle_outline_rounded;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colores.surface,
        elevation: 5,
        duration: Duration(
          seconds: esError
              ? 5
              : esAviso
              ? 4
              : 3,
        ),
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color.withValues(alpha: 0.45)),
        ),
        content: Row(
          children: [
            Icon(icono, color: color, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                mensaje,
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: colores.onSurface,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle get _tituloSeccion =>
      GoogleFonts.dmSerifDisplay(color: texto, fontSize: 24);

  TextStyle get _etiquetaCampo => GoogleFonts.spaceMono(
    color: secundario,
    fontSize: 10,
    fontWeight: FontWeight.w500,
  );

  TextStyle get _textoCampo => GoogleFonts.spaceMono(
    color: texto,
    fontSize: 11,
    fontWeight: FontWeight.w500,
  );

  InputDecoration decoracion(String label, {String? hint, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.spaceMono(fontSize: 10, color: secundario),
      suffixIcon: suffix,
      filled: true,
      fillColor: fondoInput,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: verde, width: 1.6),
      ),
    );
  }

  Widget _campoEtiquetado(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _etiquetaCampo),
        const SizedBox(height: 7),
        child,
      ],
    );
  }

  Widget _selectorCatalogo<T>({
    required String titulo,
    required IconData icono,
    required T? seleccionado,
    required List<T> elementos,
    required String? Function(T) obtenerId,
    required String Function(T) obtenerEtiqueta,
    required ValueChanged<T?> onChanged,
  }) {
    final opciones = <OpcionSelector>[];
    final porId = <String, T>{};
    for (final elemento in elementos) {
      final id = obtenerId(elemento)?.trim();
      if (id == null || id.isEmpty || porId.containsKey(id)) continue;
      porId[id] = elemento;
      opciones.add(OpcionSelector(id, obtenerEtiqueta(elemento)));
    }
    final idActual = seleccionado == null ? null : obtenerId(seleccionado);
    return AbsorbPointer(
      absorbing: guardando,
      child: SelectorGeneral(
        key: ValueKey('catalogo_$titulo'),
        titulo: titulo,
        icono: icono,
        obligatorio: true,
        valor: porId.containsKey(idActual) ? idActual : null,
        opciones: opciones,
        onChanged: (id) {
          if (guardando) return;
          onChanged(id == null ? null : porId[id]);
        },
      ),
    );
  }

  Widget _selectorCondicion() => AbsorbPointer(
    absorbing: guardando,
    child: SelectorGeneral(
      titulo: 'Condición de la muestra *',
      icono: Icons.inventory_2_outlined,
      obligatorio: true,
      valor: condicionSeleccionada,
      opciones: const [
        OpcionSelector('fresca', 'Fresca'),
        OpcionSelector('seca', 'Seca'),
        OpcionSelector('procesada', 'Procesada'),
        OpcionSelector('harina', 'Harina'),
      ],
      onChanged: (v) {
        if (!guardando) setState(() => condicionSeleccionada = v);
      },
    ),
  );

  Widget seccion({
    required String numero,
    required String titulo,
    required String subtitulo,
    required Widget child,
    bool tarjeta = true,
    String? nota,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              numero,
              style: GoogleFonts.spaceMono(
                color: dorado,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(titulo, style: _tituloSeccion)),
            if (nota != null)
              Text(
                nota.toUpperCase(),
                style: GoogleFonts.spaceMono(
                  color: secundario,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 11),
        Text(
          subtitulo,
          style: GoogleFonts.spaceMono(
            fontSize: 10,
            color: secundario,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 17),
        tarjeta
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: superficieTarjeta,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: borde),
                ),
                child: child,
              )
            : child,
      ],
    );
  }

  Widget campoFecha(String label, DateTime fecha, VoidCallback onTap) {
    final visible =
        '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
    return _campoEtiquetado(
      label,
      InkWell(
        onTap: guardando ? null : onTap,
        borderRadius: BorderRadius.circular(11),
        child: InputDecorator(
          decoration: decoracion(label),
          child: Row(
            children: [
              Expanded(child: Text(visible, style: _textoCampo)),
              Icon(Icons.calendar_today_outlined, size: 16, color: secundario),
            ],
          ),
        ),
      ),
    );
  }

  Widget campoTexto(
    TextEditingController controller,
    String label, {
    String? hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    List<String>? sugerencias,
  }) {
    if (sugerencias != null) {
      final valorActual = controller.text.trim();
      final manual =
          _modoManualColor[controller] ??
          (valorActual.isNotEmpty && !sugerencias.contains(valorActual));
      final valores = <String>{
        ...sugerencias,
        if (valorActual.isNotEmpty) valorActual,
      }.toList();
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: manual
                ? _campoEtiquetado(
                    label,
                    TextField(
                      key: ValueKey('manual_${identityHashCode(controller)}'),
                      controller: controller,
                      enabled: !guardando,
                      textCapitalization: TextCapitalization.sentences,
                      style: _textoCampo,
                      decoration: decoracion(label, hint: 'Escribe el color'),
                    ),
                  )
                : AbsorbPointer(
                    absorbing: guardando,
                    child: SelectorGeneral(
                      key: ValueKey('lista_${identityHashCode(controller)}'),
                      titulo: label,
                      icono: Icons.palette_outlined,
                      valor: valorActual.isEmpty ? null : valorActual,
                      opciones: valores
                          .map((v) => OpcionSelector(v, v))
                          .toList(),
                      onChanged: (valor) {
                        if (guardando || valor == null) return;
                        setState(() => controller.text = valor);
                      },
                    ),
                  ),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: PopupMenuButton<String>(
              tooltip: 'Cambiar tipo de captura',
              enabled: !guardando,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 155),
              icon: Icon(
                manual ? Icons.keyboard_outlined : Icons.list_alt_rounded,
                color: verde,
                size: 21,
              ),
              onSelected: (modo) => setState(() {
                _modoManualColor[controller] = modo == 'manual';
              }),
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  value: 'lista',
                  child: Row(
                    children: [
                      const Icon(Icons.list_alt_rounded, size: 18),
                      const SizedBox(width: 8),
                      const Expanded(child: Text('Elegir de lista')),
                      if (!manual) const Icon(Icons.check_rounded, size: 16),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'manual',
                  child: Row(
                    children: [
                      const Icon(Icons.keyboard_outlined, size: 18),
                      const SizedBox(width: 8),
                      const Expanded(child: Text('Escribir manual')),
                      if (manual) const Icon(Icons.check_rounded, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return _campoEtiquetado(
      label,
      TextField(
        controller: controller,
        enabled: !guardando,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: _textoCampo,
        decoration: decoracion(label, hint: hint),
      ),
    );
  }

  Widget formularioSubmuestra(int index) {
    final form = submuestras[index];
    return Container(
      key: ObjectKey(form),
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: superficieTarjeta,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 29,
                height: 29,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: doradoSuave,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${form.numero.toString().padLeft(2, '0')}',
                  style: GoogleFonts.spaceMono(
                    color: sobreDoradoSuave,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Submuestra ${form.numero}',
                  style: GoogleFonts.dmSerifDisplay(color: texto, fontSize: 19),
                ),
              ),
              if (submuestras.length > 1)
                TextButton(
                  onPressed: guardando
                      ? null
                      : () {
                          final eliminada = submuestras.removeAt(index);
                          _modoManualColor.remove(eliminada.colorMazorca);
                          _modoManualColor.remove(eliminada.colorOlote);
                          for (var i = 0; i < submuestras.length; i++) {
                            submuestras[i].numero = i + 1;
                          }
                          setState(() {});
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            eliminada.dispose();
                          });
                        },
                  child: Text(
                    'Eliminar',
                    style: GoogleFonts.spaceMono(
                      color: colores.error,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _campoEtiquetado(
            'Número de submuestra *',
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
              decoration: BoxDecoration(
                color: fondoInput,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: borde),
              ),
              child: Text('${form.numero}', style: _textoCampo),
            ),
          ),
          const SizedBox(height: 15),
          _filaCampos([
            campoTexto(
              form.colorMazorca,
              'Color de mazorca *',
              sugerencias: const [
                'Amarillo',
                'Blanco',
                'Rojo',
                'Morado',
                'Mixto',
              ],
            ),
            campoTexto(
              form.colorOlote,
              'Color de olote *',
              sugerencias: const ['Blanco', 'Rojo', 'Rosado', 'Morado', 'Café'],
            ),
          ], anchoMinimo: 540),
          const SizedBox(height: 15),
          _filaCampos([
            campoTexto(
              form.largo,
              'Largo (cm) *',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            campoTexto(
              form.diametro,
              'Diámetro (cm) *',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ]),
          const SizedBox(height: 15),
          _filaCampos([
            campoTexto(
              form.peso,
              'Peso mazorca (g) *',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            campoTexto(
              form.hileras,
              'Número de hileras *',
              keyboardType: TextInputType.number,
            ),
          ]),
        ],
      ),
    );
  }

  Widget _filaCampos(List<Widget> campos, {double anchoMinimo = 285}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < anchoMinimo) {
          return Column(
            children: [campos[0], const SizedBox(height: 13), campos[1]],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: campos[0]),
            const SizedBox(width: 11),
            Expanded(child: campos[1]),
          ],
        );
      },
    );
  }

  Widget _cabeceraFormulario() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(19, 20, 19, 20),
      decoration: BoxDecoration(
        color: verde,
        border: Border(bottom: BorderSide(color: dorado, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nueva muestra',
            style: GoogleFonts.dmSerifDisplay(color: sobreVerde, fontSize: 30),
          ),
          const SizedBox(height: 3),
          Text(
            'Registro nutrimental de maíz',
            style: GoogleFonts.spaceMono(
              color: sobreVerde.withValues(alpha: .84),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: doradoSuave,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  'NUEVO',
                  style: GoogleFonts.spaceMono(
                    color: sobreDoradoSuave,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Text(
                '${DateTime.now().day.toString().padLeft(2, '0')}/'
                '${DateTime.now().month.toString().padLeft(2, '0')}/${DateTime.now().year}',
                style: GoogleFonts.spaceMono(
                  color: sobreVerde.withValues(alpha: .84),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget formulario() {
    final comunidadesActivas = comunidades
        .where((e) => e.id != null && e.activo)
        .toList();
    final germoplasmasDisponibles = germoplasmas
        .where((e) => e.id != null)
        .toList();
    final parcelasDisponibles = parcelas.where((e) => e.id != null).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        seccion(
          numero: '01',
          titulo: 'Datos de la muestra',
          subtitulo: 'Los campos con * son obligatorios.',
          child: Column(
            children: [
              campoTexto(
                codigoController,
                'Código de muestra *',
                hint: 'MN-2026-001',
              ),
              const SizedBox(height: 16),
              _selectorCatalogo<GermoplasmaModel>(
                titulo: 'Germoplasma *',
                icono: Icons.grass_outlined,
                seleccionado: germoplasmaSeleccionado,
                elementos: germoplasmasDisponibles,
                obtenerId: (e) => e.id?.toString(),
                obtenerEtiqueta: (e) {
                  final codigo = e.codigoAccesion?.toString().trim() ?? '';
                  final nombre = e.nombreLocal?.toString().trim() ?? '';
                  final etiqueta = [
                    codigo,
                    nombre,
                  ].where((v) => v.isNotEmpty).join(' · ');
                  return etiqueta.isEmpty ? 'Germoplasma sin nombre' : etiqueta;
                },
                onChanged: (v) => setState(() => germoplasmaSeleccionado = v),
              ),
              const SizedBox(height: 16),
              _selectorCatalogo<ParcelaModel>(
                titulo: 'Parcela *',
                icono: Icons.landscape_outlined,
                seleccionado: parcelaSeleccionada,
                elementos: parcelasDisponibles,
                obtenerId: (e) => e.id?.toString(),
                obtenerEtiqueta: (e) => e.nombre?.trim().isNotEmpty == true
                    ? e.nombre!.trim()
                    : 'Parcela sin nombre',
                onChanged: (v) => setState(() => parcelaSeleccionada = v),
              ),
              const SizedBox(height: 16),
              _selectorCatalogo<ComunidadModel>(
                titulo: 'Comunidad *',
                icono: Icons.location_city_outlined,
                seleccionado: comunidadSeleccionada,
                elementos: comunidadesActivas,
                obtenerId: (e) => e.id?.toString(),
                obtenerEtiqueta: (e) => e.nombre?.trim().isNotEmpty == true
                    ? e.nombre!.trim()
                    : 'Comunidad sin nombre',
                onChanged: (v) => setState(() => comunidadSeleccionada = v),
              ),
              const SizedBox(height: 16),
              _filaCampos([
                campoFecha(
                  'Fecha de colecta *',
                  fechaColecta,
                  () => seleccionarFecha(colecta: true),
                ),
                campoTexto(
                  pesoMuestraController,
                  'Peso muestra (g) *',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              _selectorCondicion(),
            ],
          ),
        ),
        const SizedBox(height: 28),
        seccion(
          numero: '02',
          titulo: 'Análisis de laboratorio',
          subtitulo: 'Datos del laboratorio y observaciones de la muestra.',
          child: Column(
            children: [
              campoTexto(laboratorioController, 'Laboratorio *'),
              const SizedBox(height: 16),
              campoFecha(
                'Fecha de análisis',
                fechaAnalisis,
                () => seleccionarFecha(colecta: false),
              ),
              const SizedBox(height: 16),
              campoTexto(
                notasController,
                'Notas',
                hint: 'Observaciones adicionales (opcional)',
                maxLines: 3,
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        seccion(
          numero: '03',
          titulo: 'Submuestras',
          subtitulo: 'Registra las características de cada mazorca.',
          tarjeta: false,
          child: Column(
            children: [
              for (var i = 0; i < submuestras.length; i++)
                formularioSubmuestra(i),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: guardando
                      ? null
                      : () => setState(
                          () => submuestras.add(
                            _SubmuestraForm(numero: submuestras.length + 1),
                          ),
                        ),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: Text(
                    'Agregar submuestra',
                    style: GoogleFonts.spaceMono(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: verde,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: borde, style: BorderStyle.solid),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Puedes agregar tantas submuestras como necesites.',
                  style: GoogleFonts.spaceMono(color: secundario, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.only(top: 15),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: borde)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Resumen del registro',
                      style: GoogleFonts.spaceMono(
                        color: secundario,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    '1 muestra · ${submuestras.length} submuestra(s)',
                    style: GoogleFonts.spaceMono(
                      color: verde,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: guardando ? null : guardarMuestra,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: verde,
                    foregroundColor: sobreVerde,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: guardando
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: sobreVerde,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Registrar muestra',
                              style: GoogleFonts.spaceMono(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget listaMuestras() {
    final filasLocales = <MuestraNutrimentalModel>[];
    final estadoPorCodigo = <String, Map<String, dynamic>>{};
    for (final fila in _enviosLocales) {
      try {
        final modelo = MuestraNutrimentalModel.fromJson(
          Map<String, dynamic>.from(
            jsonDecode(fila['contenido'].toString()) as Map,
          ),
        );
        filasLocales.add(modelo);
        estadoPorCodigo[modelo.codigoMuestra] = fila;
      } catch (e) {
        debugPrint('Muestra local invalida: $e');
      }
    }
    final codigosLocales = filasLocales.map((e) => e.codigoMuestra).toSet();
    final registrosVisibles = <MuestraNutrimentalModel>[
      ...filasLocales,
      ...muestras.where((e) => !codigosLocales.contains(e.codigoMuestra)),
    ];
    final sinEnviar = _enviosLocales
        .where((e) => e['estado'] != 'sincronizado')
        .toList();
    if (registrosVisibles.isEmpty && sinEnviar.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: superficieTarjeta,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: borde),
        ),
        child: Column(
          children: [
            Icon(Icons.science_outlined, size: 30, color: secundario),
            const SizedBox(height: 8),
            Text(
              'Aún no hay muestras nutrimentales registradas.',
              style: GoogleFonts.spaceMono(fontSize: 12, color: secundario),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    String nombreGermoplasma(String id) {
      final encontrado = germoplasmas.where((e) => e.id == id);
      if (encontrado.isEmpty) return 'No encontrado';

      final item = encontrado.first;

      final codigo = item.codigoAccesion?.toString() ?? '';
      final nombre = item.nombreLocal?.toString() ?? '';

      if (codigo.isNotEmpty && nombre.isNotEmpty) {
        return '$codigo · $nombre';
      }

      if (nombre.isNotEmpty) return nombre;
      if (codigo.isNotEmpty) return codigo;

      return 'Sin nombre';
    }

    String nombreParcela(String id) {
      final encontrado = parcelas.where((e) => e.id == id);
      if (encontrado.isEmpty) return 'No encontrada';

      return encontrado.first.nombre ?? 'Sin nombre';
    }

    String nombreComunidad(String id) {
      final encontrado = comunidades.where((e) => e.id?.toString() == id);
      if (encontrado.isEmpty) return 'No encontrada';

      return encontrado.first.nombre ?? 'Sin nombre';
    }

    Widget dato(String etiqueta, String valor, {IconData? icono}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icono != null) ...[
              Icon(icono, size: 17, color: secundario),
              const SizedBox(width: 8),
            ],
            Expanded(
              flex: 2,
              child: Text(
                etiqueta,
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: secundario,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                valor.isEmpty ? 'Sin registrar' : valor,
                textAlign: TextAlign.right,
                style: GoogleFonts.spaceMono(fontSize: 11, color: texto),
              ),
            ),
          ],
        ),
      );
    }

    Widget submuestraDetalle(
      SubmuestraNutrimentalModel submuestra,
      String claveMuestra,
    ) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 9),
        decoration: BoxDecoration(
          color: fondoInput,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: borde),
        ),
        child: Theme(
          data: theme.copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: PageStorageKey<String>(
              'detalle_submuestra_${claveMuestra}_${submuestra.numeroSubmuestra}',
            ),
            initiallyExpanded: false,
            maintainState: false,
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 2,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(13, 0, 13, 12),
            backgroundColor: fondoInput,
            collapsedBackgroundColor: fondoInput,
            iconColor: verde,
            collapsedIconColor: verde,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
            collapsedShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
            leading: Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: verdeSuave,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${submuestra.numeroSubmuestra.toString().padLeft(2, '0')}',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: sobreVerdeSuave,
                ),
              ),
            ),
            title: Text(
              'Submuestra ${submuestra.numeroSubmuestra}',
              style: GoogleFonts.spaceMono(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: texto,
              ),
            ),
            children: [
              Divider(height: 1, color: borde),
              const SizedBox(height: 12),
              dato(
                'Color de mazorca',
                submuestra.colorMazorca,
                icono: Icons.palette_outlined,
              ),
              dato(
                'Color de olote',
                submuestra.colorOlote,
                icono: Icons.circle_outlined,
              ),
              dato(
                'Largo',
                '${submuestra.largoCm.toStringAsFixed(2)} cm',
                icono: Icons.straighten_outlined,
              ),
              dato(
                'Diámetro',
                '${submuestra.diametroCm.toStringAsFixed(2)} cm',
                icono: Icons.width_normal_outlined,
              ),
              dato(
                'Peso',
                '${submuestra.pesoMazorcaG.toStringAsFixed(2)} g',
                icono: Icons.scale_outlined,
              ),
              dato(
                'Número de hileras',
                '${submuestra.numeroHileras}',
                icono: Icons.view_module_outlined,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      key: const PageStorageKey('lista_muestras'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
      itemCount: registrosVisibles.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          final porVerificar = sinEnviar
              .where((e) => e['estado'] == 'verificar')
              .length;
          return Padding(
            padding: const EdgeInsets.only(bottom: 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Muestras registradas',
                  style: GoogleFonts.dmSerifDisplay(fontSize: 25, color: texto),
                ),
                const SizedBox(height: 8),
                if (sinEnviar.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: superficieTarjeta,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borde),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${sinEnviar.length} muestra(s) sin confirmar',
                          style: GoogleFonts.spaceMono(
                            color: texto,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'Guardadas en SQLite. Se sincronizan cuando el servidor '
                          'esta disponible.',
                          style: GoogleFonts.spaceMono(
                            color: secundario,
                            fontSize: 10,
                          ),
                        ),
                        if (_avisoSincronizacion != null) ...[
                          const SizedBox(height: 7),
                          Text(
                            _avisoSincronizacion!,
                            style: GoogleFonts.spaceMono(
                              color: secundario,
                              fontSize: 10,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _sincronizando
                                ? null
                                : () => _sincronizarPendientes(),
                            icon: _sincronizando
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.sync_rounded),
                            label: Text(
                              _sincronizando
                                  ? 'Sincronizando...'
                                  : 'Sincronizar pendientes',
                              style: GoogleFonts.spaceMono(fontSize: 11),
                            ),
                          ),
                        ),
                        if (porVerificar > 0) ...[
                          const SizedBox(height: 6),
                          TextButton.icon(
                            onPressed: _sincronizando
                                ? null
                                : _confirmarReintento,
                            icon: const Icon(Icons.info_outline, size: 17),
                            label: Text(
                              'Revisar envios sin confirmar ($porVerificar)',
                              style: GoogleFonts.spaceMono(fontSize: 10),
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
        final muestra = registrosVisibles[index - 1];
        final filaLocal = estadoPorCodigo[muestra.codigoMuestra];
        final estadoLocal = filaLocal?['estado']?.toString();
        final estadoTexto = estadoLocal == 'pendiente'
            ? ' · PENDIENTE'
            : estadoLocal == 'verificar'
            ? ' · POR VERIFICAR'
            : estadoLocal == 'error'
            ? ' · REVISAR ERROR'
            : '';

        final germoplasma = nombreGermoplasma(muestra.germoplasmaId);
        final parcela = nombreParcela(muestra.parcelaId);
        final comunidad = nombreComunidad(muestra.comunidadId);

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: superficieTarjeta,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: borde),
          ),
          child: Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: PageStorageKey<String>(
                'muestra_${muestra.id?.toString() ?? muestra.codigoMuestra}',
              ),
              tilePadding: const EdgeInsets.fromLTRB(14, 6, 12, 6),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              collapsedShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),

              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: verdeSuave,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(Icons.science_rounded, color: verde),
              ),

              title: Text(
                muestra.codigoMuestra,
                style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: texto),
              ),

              subtitle: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  '${muestra.fechaColecta} · '
                  '${muestra.submuestras.length} submuestra(s)$estadoTexto',
                  style: GoogleFonts.spaceMono(fontSize: 11, color: secundario),
                ),
              ),

              children: [
                const Divider(height: 1),
                const SizedBox(height: 14),
                if (filaLocal != null && estadoLocal != 'sincronizado') ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: fondoInput,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borde),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          estadoLocal == 'verificar'
                              ? 'Envio pendiente de verificacion'
                              : estadoLocal == 'error'
                              ? 'Error de sincronizacion'
                              : 'Guardada en el dispositivo',
                          style: GoogleFonts.spaceMono(
                            color: texto,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if ((filaLocal['ultimo_error'] ?? '')
                            .toString()
                            .isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            filaLocal['ultimo_error'].toString(),
                            style: GoogleFonts.spaceMono(
                              color: secundario,
                              fontSize: 10,
                            ),
                          ),
                        ],
                        if (estadoLocal == 'pendiente' ||
                            estadoLocal == 'error')
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: _sincronizando
                                  ? null
                                  : () => _eliminarRegistroPendiente(filaLocal),
                              icon: Icon(
                                Icons.delete_outline,
                                color: colores.error,
                                size: 16,
                              ),
                              label: Text(
                                'Eliminar pendiente',
                                style: GoogleFonts.spaceMono(
                                  color: colores.error,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],

                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Información de la muestra',
                    style: GoogleFonts.spaceMono(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: verde,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                dato(
                  'Código',
                  muestra.codigoMuestra,
                  icono: Icons.qr_code_2_rounded,
                ),

                dato(
                  'Fecha de colecta',
                  muestra.fechaColecta,
                  icono: Icons.calendar_today_outlined,
                ),

                dato(
                  'Peso de muestra',
                  muestra.pesoMuestraG > 0
                      ? '${_formatearNumero(muestra.pesoMuestraG)} g'
                      : 'Sin registrar',
                  icono: Icons.scale_outlined,
                ),

                dato(
                  'Condición',
                  muestra.condicionMuestra,
                  icono: Icons.inventory_2_outlined,
                ),

                dato(
                  'Laboratorio',
                  muestra.laboratorio,
                  icono: Icons.science_outlined,
                ),

                dato(
                  'Fecha de análisis',
                  muestra.fechaAnalisis,
                  icono: Icons.event_available_outlined,
                ),

                if (muestra.notas.isNotEmpty)
                  dato('Notas', muestra.notas, icono: Icons.notes_outlined),

                const SizedBox(height: 6),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Registros relacionados',
                    style: GoogleFonts.spaceMono(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: verde,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                dato('Germoplasma', germoplasma, icono: Icons.grass_rounded),

                dato('Parcela', parcela, icono: Icons.location_on_outlined),

                dato(
                  'Comunidad',
                  comunidad,
                  icono: Icons.location_city_outlined,
                ),

                const SizedBox(height: 8),

                Row(
                  children: [
                    Text(
                      'Submuestras',
                      style: GoogleFonts.spaceMono(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: verde,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: verdeSuave,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${muestra.submuestras.length}',
                        style: GoogleFonts.spaceMono(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: sobreVerdeSuave,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (muestra.submuestras.isEmpty)
                  Text(
                    'No hay submuestras registradas.',
                    style: GoogleFonts.spaceMono(
                      fontSize: 11,
                      color: secundario,
                    ),
                  )
                else
                  ...muestra.submuestras.map(
                    (sub) => submuestraDetalle(
                      sub,
                      muestra.id?.toString() ?? muestra.codigoMuestra,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatearNumero(double value) {
    if (value.abs() >= 1000000000) {
      return value.toStringAsExponential(3);
    }
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: fondo,
      appBar: AppBar(
        backgroundColor: verde,
        foregroundColor: sobreVerde,
        elevation: 0,
        title: Text(
          'AgroMaíz',
          style: GoogleFonts.dmSerifDisplay(fontSize: 26, color: sobreVerde),
        ),
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 17),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: verdeSuave,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'CAMPO',
                style: GoogleFonts.spaceMono(
                  color: sobreVerdeSuave,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BarraNavegacionAgromaiz(
        paginaActual: vistaActual,
        paginas: const [
          OpcionBarraAgromaiz(
            etiqueta: 'Registrar',
            icono: Icons.edit_note_outlined,
            iconoSeleccionado: Icons.edit_note_rounded,
          ),
          OpcionBarraAgromaiz(
            etiqueta: 'Registros',
            icono: Icons.list_alt_outlined,
            iconoSeleccionado: Icons.list_alt_rounded,
          ),
        ],
        onSeleccionar: _seleccionarVista,
      ),
      body: SafeArea(
        child: vistaActual == 0
            ? RefreshIndicator(
                onRefresh: cargarDatos,
                child: ListView(
                  key: const PageStorageKey('formulario_muestra'),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    _cabeceraFormulario(),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 24, 18, 30),
                          child: formulario(),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: cargarDatos,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: listaMuestras(),
                  ),
                ),
              ),
      ),
    );
  }

  void _seleccionarVista(int indice) {
    if (indice == vistaActual) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => vistaActual = indice);
  }
}

class _SubmuestraForm {
  int numero;
  final colorMazorca = TextEditingController();
  final colorOlote = TextEditingController();
  final largo = TextEditingController();
  final diametro = TextEditingController();
  final peso = TextEditingController();
  final hileras = TextEditingController();

  _SubmuestraForm({required this.numero});

  SubmuestraNutrimentalModel? crearModelo() {
    final largoValue = double.tryParse(largo.text.trim().replaceAll(',', '.'));
    final diametroValue = double.tryParse(
      diametro.text.trim().replaceAll(',', '.'),
    );
    final pesoValue = double.tryParse(peso.text.trim().replaceAll(',', '.'));
    final hilerasValue = int.tryParse(hileras.text.trim());

    if (colorMazorca.text.trim().isEmpty ||
        colorOlote.text.trim().isEmpty ||
        largoValue == null ||
        diametroValue == null ||
        pesoValue == null ||
        hilerasValue == null) {
      return null;
    }

    return SubmuestraNutrimentalModel(
      numeroSubmuestra: numero,
      colorMazorca: colorMazorca.text.trim(),
      colorOlote: colorOlote.text.trim(),
      largoCm: largoValue,
      diametroCm: diametroValue,
      pesoMazorcaG: pesoValue,
      numeroHileras: hilerasValue,
    );
  }

  void dispose() {
    colorMazorca.dispose();
    colorOlote.dispose();
    largo.dispose();
    diametro.dispose();
    peso.dispose();
    hileras.dispose();
  }
}