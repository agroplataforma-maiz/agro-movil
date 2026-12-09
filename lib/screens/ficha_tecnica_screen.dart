import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Agromaiz/models/germoplasma_model.dart';
import 'package:Agromaiz/models/imagen_germoplasma_servidor_model.dart';
import 'package:Agromaiz/services/api_service.dart';

class FichaTecnicaGermoplasmaScreen extends StatefulWidget {
  const FichaTecnicaGermoplasmaScreen({
    super.key,

    required this.germoplasma,

    required this.nombreComunidad,

    this.nombreRaza,
    this.nombreColorGrano,
    this.nombreEstadoConservacion,
    this.nombreOrigenMuestra,
    this.nombreTecnico,
    this.nombreProductor,
    this.nombreUbicacion,
    this.latitud,
    this.longitud,
  });

  final GermoplasmaModel germoplasma;
  final String nombreComunidad;
  final String? nombreRaza;
  final String? nombreColorGrano;
  final String? nombreEstadoConservacion;
  final String? nombreOrigenMuestra;
  final String? nombreTecnico;
  final String? nombreProductor;
  final String? nombreUbicacion;
  final double? latitud;
  final double? longitud;

  @override
  State<FichaTecnicaGermoplasmaScreen> createState() =>
      _FichaTecnicaGermoplasmaScreenState();
}

class _FichaTecnicaGermoplasmaScreenState
    extends State<FichaTecnicaGermoplasmaScreen> {
  final ApiService _api = ApiService();

  List<ImagenGermoplasmaServidorModel> _fotos = [];

  bool _cargandoFotos = true;

  String? _errorFotos;

  GermoplasmaModel get g => widget.germoplasma;

  ColorScheme get cs => Theme.of(context).colorScheme;

  Color get ink => cs.onSurface;

  Color get muted => cs.onSurfaceVariant;

  Color get border => Theme.of(context).dividerColor;

  @override
  void initState() {
    super.initState();

    _cargarFotos();
  }

  Future<void> _cargarFotos() async {
    if (g.id == null || g.id!.isEmpty) {
      setState(() {
        _cargandoFotos = false;
        _errorFotos =
            'Este registro aún no tiene un identificador del servidor.';
      });

      return;
    }

    try {
      final result = await _api.obtenerImagenesGermoplasma(g.id!);

      if (!mounted) return;

      setState(() {
        _fotos = result;
        _cargandoFotos = false;
        _errorFotos = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _cargandoFotos = false;
        _errorFotos = 'Fotografías del servidor no disponibles sin conexión.';
      });
    }
  }

  String _v(String? value, [String fallback = 'Sin registrar']) =>
      value == null || value.trim().isEmpty ? fallback : value.trim();

  String _ciclo(String value) => value.isEmpty
      ? 'Sin registrar'
      : '${value[0].toUpperCase()}${value.substring(1)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Ficha técnica',
          style: GoogleFonts.dmSerifDisplay(fontSize: 23),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: ink,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            _hero(),
            const SizedBox(height: 14),
            _card(
              'IDENTIFICACIÓN',
              'Datos del germoplasma',
              Icons.grass_rounded,
              [
                _pair(
                  'Nombre local',
                  g.nombreLocal,
                  'Nombre asignado por productor',
                  g.nombreAsignadoProductor,
                ),
                _pair(
                  'Identificador único',
                  g.identificador,
                  'Código de accesión',
                  g.codigoAccesion,
                ),
                _line('Nombre en lengua originaria', _v(g.nombreLenguaOrig)),
                _pair(
                  'Raza',
                  widget.nombreRaza ?? _id(g.razaId),
                  'Color del grano',
                  widget.nombreColorGrano ?? _id(g.colorGranoId),
                ),
                _pair(
                  'Ciclo vegetativo',
                  _ciclo(g.cicloVegetativo),
                  'Duración',
                  g.duracionDias == null
                      ? 'Sin registrar'
                      : '${g.duracionDias} días',
                ),
                _pair(
                  'Estado de conservación',
                  widget.nombreEstadoConservacion ??
                      _id(g.estadoConservacionId),
                  'Origen de la muestra',
                  widget.nombreOrigenMuestra ?? _id(g.origenMuestraId),
                ),
                _line('Estado del registro', _v(g.estado, 'Activo')),
                _line('Fecha de registro', _v(g.fechaRegistro)),
                _line('Notas', _v(g.notas)),
              ],
            ),
            const SizedBox(height: 14),
            _card(
              'ORIGEN Y TERRITORIO',
              'Ubicación y responsables',
              Icons.location_on_outlined,
              [
                Container(
                  height: 145,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withOpacity(.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: widget.latitud != null && widget.longitud != null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.location_on,
                              size: 36,
                              color: cs.primary,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${widget.latitud!.toStringAsFixed(5)}, ${widget.longitud!.toStringAsFixed(5)}',
                              style: TextStyle(
                                color: ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Coordenadas registradas',
                              style: TextStyle(color: muted, fontSize: 12),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.map_outlined,
                              size: 32,
                              color: cs.primary,
                            ),
                            const SizedBox(height: 7),
                            Text(
                              'Ubicación geográfica',
                              style: TextStyle(
                                color: ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Mapa disponible en una siguiente mejora',
                              style: TextStyle(color: muted, fontSize: 11),
                            ),
                          ],
                        ),
                ),

                const SizedBox(height: 12),

                _line('Comunidad', widget.nombreComunidad),
                _line('Ubicación', _v(widget.nombreUbicacion)),
                _line('Técnico responsable', _v(widget.nombreTecnico)),
                _line('Productor', _v(widget.nombreProductor)),
                _line('Fuente', _id(g.fuenteId)),
              ],
            ),

            const SizedBox(height: 14),

            _condiciones(),
          ],
        ),
      ),
    );
  }

  String _id(int? id) => id == null ? 'Sin registrar' : 'ID $id';

  Widget _imagenPrincipal() {
    if (_cargandoFotos) {
      return Container(
        height: 250,
        width: double.infinity,
        color: cs.surfaceContainerHighest,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    final foto = _fotos.isNotEmpty ? _fotos.first : null;
    if (foto?.urlTemporal == null || foto!.urlTemporal!.isEmpty) {
      return Container(
        height: 230,
        width: double.infinity,
        color: cs.primaryContainer.withOpacity(.45),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.eco_outlined, size: 58, color: cs.primary),
            const SizedBox(height: 10),
            Text(
              _errorFotos == null
                  ? 'Fotografía principal no registrada'
                  : 'No se pudo cargar la fotografía',
              style: TextStyle(color: muted, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          child: InteractiveViewer(
            child: Image.network(foto.urlTemporal!, fit: BoxFit.contain),
          ),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 270,
        child: Image.network(
          foto.urlTemporal!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: cs.primaryContainer.withOpacity(.45),
            child: Icon(
              Icons.broken_image_outlined,
              size: 54,
              color: cs.primary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero() => Container(
    clipBehavior: Clip.antiAlias,

    decoration: BoxDecoration(
      color: cs.surface,

      borderRadius: BorderRadius.circular(18),

      border: Border.all(color: border),
    ),

    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _imagenPrincipal(),

        Container(
          width: double.infinity,

          padding: const EdgeInsets.all(20),

          decoration: BoxDecoration(color: cs.primaryContainer.withOpacity(.5)),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'GERMOPLASMA',
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: g.estado.toLowerCase() == 'activo'
                          ? cs.primaryContainer
                          : cs.tertiaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _v(g.estado, 'Activo'),
                      style: TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Text(
                _v(g.nombreLocal, 'Germoplasma sin nombre'),
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 31,
                  color: ink,
                  height: 1.1,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                _v(
                  g.nombreLenguaOrig,
                  'Nombre en lengua originaria no registrado',
                ),
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                  color: muted,
                ),
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: cs.surface.withOpacity(.8),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  _v(g.identificador, 'Identificador pendiente'),
                  style: TextStyle(
                    color: cs.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.all(14),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _metric(
                Icons.spa_outlined,
                'Raza',
                widget.nombreRaza ?? _id(g.razaId),
              ),

              _metric(
                Icons.grain,
                'Color de grano',
                widget.nombreColorGrano ?? _id(g.colorGranoId),
              ),

              _metric(
                Icons.calendar_month_outlined,
                'Ciclo vegetativo',
                _ciclo(g.cicloVegetativo),
              ),

              _metric(
                Icons.timelapse_outlined,
                'Duración',
                g.duracionDias == null
                    ? 'Sin registrar'
                    : '${g.duracionDias} días',
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _metric(IconData icon, String label, String value) => SizedBox(
    width: (MediaQuery.sizeOf(context).width - 66) / 2,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: cs.primaryContainer.withOpacity(.65),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: cs.primary, size: 20),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: muted)),
              const SizedBox(height: 3),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  color: ink,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _card(
    String eyebrow,
    String title,
    IconData icon,
    List<Widget> children,
  ) => Container(
    padding: const EdgeInsets.all(16),

    decoration: BoxDecoration(
      color: cs.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: border),
    ),

    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: cs.primary, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                eyebrow,
                style: TextStyle(
                  color: muted,
                  fontSize: 10,
                  letterSpacing: .7,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 5),
        Text(
          title,
          style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: ink),
        ),

        const SizedBox(height: 12),
        Divider(color: border, height: 1),

        ...children,
      ],
    ),
  );

  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: muted)),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            color: ink,
            fontWeight: FontWeight.w500,
          ),
        ),
        Divider(color: border, height: 17),
      ],
    ),
  );

  Widget _pair(String l1, String v1, String l2, String v2) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l1, style: TextStyle(fontSize: 11, color: muted)),
              const SizedBox(height: 4),
              Text(
                _v(v1),
                style: TextStyle(
                  color: ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(width: 1, height: 40, color: border),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l2, style: TextStyle(fontSize: 11, color: muted)),
              const SizedBox(height: 4),
              Text(
                _v(v2),
                style: TextStyle(
                  color: ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _condiciones() => Container(
    padding: const EdgeInsets.all(16),

    decoration: BoxDecoration(
      color: cs.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: border),
    ),

    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.wb_sunny_outlined, color: cs.secondary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'CONDICIONES DEL SITIO',
                style: TextStyle(
                  color: muted,
                  fontSize: 10,
                  letterSpacing: .7,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: cs.secondaryContainer.withOpacity(.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Futuro: datos climáticos',
                style: TextStyle(fontSize: 10),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: _condition(
                Icons.thermostat_outlined,
                'Temperatura media',
                'Pendiente',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _condition(
                Icons.water_drop_outlined,
                'Precipitación',
                'Pendiente',
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: _condition(
                Icons.landscape_outlined,
                'Tipo de suelo',
                'Sin registrar',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _condition(
                Icons.eco_outlined,
                'Sistema de cultivo',
                'Sin registrar',
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),
        Text(
          'Los datos de temperatura y precipitación se conectarán a una fuente climática en una próxima versión.',
          style: TextStyle(color: muted, fontSize: 11, height: 1.4),
        ),
      ],
    ),
  );

  Widget _condition(IconData icon, String label, String value) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: cs.surfaceContainerHighest.withOpacity(.65),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: cs.primary, size: 21),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(color: muted, fontSize: 10)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: ink,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
    ),
  );
}
