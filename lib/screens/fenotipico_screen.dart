import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Agromaiz/models/usuario_model.dart';
import 'package:Agromaiz/screens/germoplasma_screen.dart';
import 'package:Agromaiz/screens/muestras_screen.dart';
import 'package:Agromaiz/screens/caracterizacion_fenotipica_screen.dart';
import 'package:Agromaiz/screens/caracterizacion_maiz_screen.dart';
import 'package:Agromaiz/screens/informacion_agronomica_screen.dart';
import 'package:Agromaiz/screens/ambiental_screen.dart';
import 'package:Agromaiz/screens/historial_screen.dart';

class FenotipicoMenuScreen extends StatelessWidget {
  const FenotipicoMenuScreen({super.key, required this.usuario});

  final Usuario usuario;

  void _abrir(BuildContext context, Widget pantalla) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => pantalla));
  }

  void _abrirModulo(BuildContext context, int indice) {
    switch (indice) {
      case 0:
        _abrir(context, GermoplasmaScreen(usuario: usuario));
        break;
      case 1:
        _abrir(context, MuestraScreen(usuario: usuario));
        break;
      case 2:
        _abrir(context, CaracterizacionScreen(usuario: usuario));
        break;
      case 3:
        _abrir(context, const CaracterizacionMaizScreen());
        break;
      case 4:
        _abrir(context, InformacionAgronomicaScreen(usuario: usuario));
        break;
      case 5:
        _abrir(context, AmbientalScreen(usuario: usuario));
        break;
      case 6:
        _abrir(context, HistorialScreen(usuario: usuario));
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final fondo = Theme.of(context).scaffoldBackgroundColor;
    final titulos = GoogleFonts.dmSerifDisplay(color: esquema.onSurface);
    final monospace = GoogleFonts.spaceMono(color: esquema.onSurfaceVariant);

    return Scaffold(
      backgroundColor: fondo,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, restricciones) {
            final amplio = restricciones.maxWidth >= 720;

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          amplio ? 28 : 18,
                          16,
                          amplio ? 28 : 18,
                          10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'AGROMAIZ  /  ESTUDIO DE MAÍZ',
                                  style: monospace.copyWith(
                                    fontSize: 10,
                                    letterSpacing: 1.1,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            _Portada(
                              esquema: esquema,
                              titulos: titulos,
                              monospace: monospace,
                            ),
                            const SizedBox(height: 27),
                            Text(
                              'Explora los módulos',
                              style: titulos.copyWith(fontSize: 28),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Elige la actividad que necesitas realizar. Puedes volver aquí en cualquier momento.',
                              style: monospace.copyWith(
                                fontSize: 10.5,
                                height: 1.55,
                              ),
                            ),
                            const SizedBox(height: 17),
                            if (amplio)
                              Column(
                                children: [
                                  for (int fila = 0; fila < 4; fila++) ...[
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        for (
                                          int columna = 0;
                                          columna < 2;
                                          columna++
                                        ) ...[
                                          if (fila * 2 + columna < 7)
                                            Expanded(
                                              child: _ModuloCard(
                                                indice: fila * 2 + columna,
                                                esquema: esquema,
                                                onTap: () => _abrirModulo(
                                                  context,
                                                  fila * 2 + columna,
                                                ),
                                              ),
                                            )
                                          else
                                            const Expanded(
                                              child: SizedBox.shrink(),
                                            ),
                                          if (columna == 0)
                                            const SizedBox(width: 12),
                                        ],
                                      ],
                                    ),
                                    if (fila != 3) const SizedBox(height: 12),
                                  ],
                                ],
                              )
                            else
                              Column(
                                children: [
                                  for (int i = 0; i < 7; i++) ...[
                                    _ModuloCard(
                                      indice: i,
                                      esquema: esquema,
                                      onTap: () => _abrirModulo(context, i),
                                    ),
                                    if (i != 6) const SizedBox(height: 12),
                                  ],
                                ],
                              ),
                            const SizedBox(height: 24),
                            _GuiaBreve(esquema: esquema),
                            const SizedBox(height: 25),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Portada extends StatelessWidget {
  const _Portada({
    required this.esquema,
    required this.titulos,
    required this.monospace,
  });

  final ColorScheme esquema;
  final TextStyle titulos;
  final TextStyle monospace;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: esquema.primary,
      borderRadius: BorderRadius.circular(25),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        Positioned(
          right: -34,
          top: -52,
          child: Icon(
            Icons.grass_rounded,
            size: 220,
            color: esquema.onPrimary.withValues(alpha: .09),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  color: esquema.onPrimary.withValues(alpha: .13),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.science_outlined,
                      color: esquema.onPrimary,
                      size: 16,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'CENTRO DE REGISTROS',
                      style: monospace.copyWith(
                        color: esquema.onPrimary,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Fenotípico',
                style: GoogleFonts.dmSerifDisplay(
                  color: esquema.onPrimary,
                  fontSize: 38,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 450),
                child: Text(
                  'Siete herramientas para documentar germoplasma, muestras nutrimentales, observaciones, caracterización del maíz, información agronómica, ambiental e historial temporal de parcelas.',
                  style: monospace.copyWith(
                    color: esquema.onPrimary.withValues(alpha: .9),
                    fontSize: 11,
                    height: 1.7,
                  ),
                ),
              ),
              const SizedBox(height: 21),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _etiqueta('01 · Germoplasma'),
                  _etiqueta('02 · Nutrición'),
                  _etiqueta('03 · Observaciones'),
                  _etiqueta('04 · Caracterización'),
                  _etiqueta('05 · Agronomía'),
                  _etiqueta('06 · Ambiente'),
                  _etiqueta('07 · Historial'),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _etiqueta(String texto) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      border: Border.all(color: esquema.onPrimary.withValues(alpha: .3)),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      texto,
      style: GoogleFonts.spaceMono(fontSize: 9, color: esquema.onPrimary),
    ),
  );
}

class _ModuloCard extends StatelessWidget {
  const _ModuloCard({
    required this.indice,
    required this.esquema,
    required this.onTap,
  });

  final int indice;
  final ColorScheme esquema;
  final VoidCallback onTap;

  static const titulos = [
    'Germoplasma',
    'Muestras nutrimentales',
    'Observaciones',
    'Caracterización de maíz',
    'Información agronómica',
    'Información ambiental',
    'Historial temporal',
  ];

  static const subtitulos = [
    'Material genético',
    'Análisis de muestras',
    'Rasgos del maíz',
    'Planta, mazorca y grano',
    'Datos de cultivo',
    'Condiciones ambientales',
    'Eventos de la parcela',
  ];

  static const descripciones = [
    'Registra y consulta accesiones, su procedencia y la información del material recolectado.',
    'Captura y revisa muestras nutrimentales asociadas a los registros de campo.',
    'Organiza fichas por parcela y germoplasma y registra características de planta, mazorca y grano.',
    'Crea fichas de caracterización del maíz y registra mediciones y rasgos de planta, mazorca y grano, con almacenamiento local y sincronización.',
    'Registra y consulta fechas, prácticas, mediciones y otras variables agronómicas por parcela.',
    'Registra y consulta mediciones ambientales por parcela, fecha y fuente de datos.',
    'Documenta eventos de cada parcela, como siembra, lluvia, monitoreo, muestreo y cosecha.',
  ];

  static const iconos = [
    Icons.spa_outlined,
    Icons.biotech_outlined,
    Icons.fact_check_outlined,
    Icons.grass_rounded,
    Icons.agriculture_outlined,
    Icons.thermostat_outlined,
    Icons.history_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final mono = GoogleFonts.spaceMono;

    return Material(
      color: esquema.surface,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: esquema.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: esquema.primaryContainer,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      iconos[indice],
                      color: esquema.primary,
                      size: 25,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${(indice + 1).toString().padLeft(2, '0')} / 07',
                    style: mono(fontSize: 10, color: esquema.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Text(
                subtitulos[indice].toUpperCase(),
                style: mono(
                  fontSize: 9,
                  letterSpacing: .8,
                  color: esquema.secondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                titulos[indice],
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 23,
                  color: esquema.onSurface,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                descripciones[indice],
                style: mono(
                  fontSize: 10,
                  height: 1.6,
                  color: esquema.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  Text(
                    'Abrir módulo',
                    style: mono(
                      fontSize: 10,
                      color: esquema.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_outward_rounded,
                    size: 20,
                    color: esquema.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuiaBreve extends StatelessWidget {
  const _GuiaBreve({required this.esquema});

  final ColorScheme esquema;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: esquema.secondaryContainer.withValues(alpha: .45),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: esquema.secondary.withValues(alpha: .22)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.route_outlined,
              color: esquema.onSecondaryContainer,
              size: 21,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'Ruta sugerida de trabajo',
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 20,
                  color: esquema.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        _paso(
          '1',
          'Identifica el material',
          'Comienza en Germoplasma si necesitas registrar una accesión.',
        ),
        _paso(
          '2',
          'Registra las muestras',
          'En Muestras nutrimentales captura los datos que correspondan.',
        ),
        _paso(
          '3',
          'Describe sus características',
          'En Observaciones selecciona una ficha y captura los rasgos observados.',
        ),
        _paso(
          '4',
          'Caracteriza el maíz',
          'En Caracterización de maíz registra las mediciones y características de planta, mazorca y grano.',
        ),
        _paso(
          '5',
          'Documenta el manejo agronómico',
          'En Información agronómica registra variables y observaciones asociadas a la parcela.',
        ),
        _paso(
          '6',
          'Registra las condiciones ambientales',
          'En Información ambiental captura mediciones y su fuente de datos para cada parcela.',
        ),
        _paso(
          '7',
          'Consulta el historial temporal',
          'En Historial temporal registra y revisa eventos asociados a cada parcela.',
        ),
        const SizedBox(height: 9),
        Text(
          'Esta secuencia es orientativa; puedes acceder a cualquier módulo cuando lo necesites.',
          style: GoogleFonts.spaceMono(
            fontSize: 9.5,
            height: 1.5,
            color: esquema.onSecondaryContainer,
          ),
        ),
      ],
    ),
  );

  Widget _paso(String numero, String titulo, String descripcion) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: esquema.secondary,
          child: Text(
            numero,
            style: GoogleFonts.spaceMono(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: esquema.onSecondary,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: GoogleFonts.spaceMono(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: esquema.onSecondaryContainer,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                descripcion,
                style: GoogleFonts.spaceMono(
                  fontSize: 9.5,
                  height: 1.5,
                  color: esquema.onSecondaryContainer,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}