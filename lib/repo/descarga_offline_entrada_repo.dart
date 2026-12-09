import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:Agromaiz/models/usuario_model.dart';
import 'package:Agromaiz/screens/dashboard_screen.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/screens/descarga_inicial_screen.dart';
import 'package:Agromaiz/models/tipo_comunidad_model.dart';

class DescargaOfflineEntrada extends StatelessWidget {
  const DescargaOfflineEntrada({
    super.key,
    required this.usuario,
    required this.rol,
    required this.database,
  });
  final Usuario usuario;
  final String rol;
  final Future<Database> database;

  static List<Map<String, dynamic>> _productores(dynamic respuesta) {
    dynamic lista = respuesta;
    if (lista is Map)
      lista =
          lista['resultados'] ??
          lista['results'] ??
          lista['data'] ??
          lista['productores'];
    if (lista is! List)
      throw const FormatException(
        'La API no devolvió una lista de productores',
      );
    return lista.map<Map<String, dynamic>>((item) {
      final m = Map<String, dynamic>.from(item as Map);
      final id = (m['id'] ?? m['productor_id'])?.toString();
      if (id == null || id.isEmpty)
        throw const FormatException('Productor sin id');
      return {
        'id': id,
        'nombres': m['nombres'] ?? '',
        'apellido_paterno': m['apellido_paterno'],
        'apellido_materno': m['apellido_materno'],
        'fecha_nacimiento': m['fecha_nacimiento'],
        'genero': m['genero'],
        'estado_civil': m['estado_civil'],
        'anios_experiencia': m['anios_experiencia'],
        'telefono': m['telefono'],
        'correo_electronico': m['correo_electronico'],
        'tipo_productor_id': m['tipo_productor_id'],
        'comunidad_id': m['comunidad_id']?.toString(),
        'municipio_id': m['municipio_id'],
        'localidad_id': m['localidad_id'],
        'ubicacion_id': m['ubicacion_id']?.toString(),
        'user_id': m['user_id']?.toString(),
        'username': m['username'],
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiService();

    return DescargaInicialScreen(
      database: database,

      descargarRazasMaiz: () async {
        final razas = await api.obtenerRazasMaiz();

        return razas.map<Map<String, dynamic>>((raza) {
          return {'id': raza.id, 'nombre': raza.nombre};
        }).toList();
      },

      descargarTiposComunidad: () async => (await api.obtenerTiposComunidades())
          .map((tipo) => TipoComunidadModel.fromJson(tipo).toJson())
          .toList(),

      descargarColoresGrano: () async => (await api.obtenerColoresGrano())
          .map(
            (x) => <String, dynamic>{
              'id': x.id,
              'nombre': x.nombre,
              'descripcion': x.descripcion,
              'es_nativo': x.esNativo,
              'creado_en': x.creadoEn,
              'actualizado_en': x.actualizadoEn,
            },
          )
          .toList(),
      descargarEstadosConservacion: () async =>
          (await api.obtenerEstadosConservacion())
              .map(
                (x) => <String, dynamic>{
                  'id': x.id,
                  'nombre': x.nombre,
                  'descripcion': x.descripcion,
                  'nivel_riesgo': x.nivelRiesgo,
                  'creado_en': x.creadoEn,
                  'actualizado_en': x.actualizadoEn,
                },
              )
              .toList(),
      descargarProductores: () async =>
          _productores(await api.obtenerProductores()),
      descargarComunidades: () async => (await api.obtenerComunidades())
          .map(
            (x) => <String, dynamic>{
              'id': x.id,
              'nombre': x.nombre,
              'nombre_lengua_orig': x.nombreLenguaOrig,
              'tipo': x.tipo,
              'municipio_id': x.municipioId,
              'ubicacion_id': x.ubicacionId,
              'presencia_maiz_nativo': x.presenciaMaizNativo,
              'presencia_historica_maiz': x.presenciaHistoricaMaiz,
              'diversidad_ecologica_score': x.diversidadEcologicaScore,
              'riqueza_cultural_score': x.riquezaCulturalScore,
              'prioridad_muestreo': x.prioridadMuestreo,
              'poblacion_total': x.poblacionTotal,
              'num_localidades': x.numLocalidades,
              'fuente': x.fuente,
              'activo': x.activo,
            },
          )
          .toList(),
      descargarMunicipios: () async =>
          (await api.obtenerMunicipiosComunidades())
              .map((x) => <String, dynamic>{'id': x.id, 'nombre': x.nombre})
              .toList(),
      descargarUbicaciones: () async => (await api.obtenerUbicaciones())
          .map(
            (x) => <String, dynamic>{
              'id': x.id,
              'nombre': x.nombre,
              'tipo_ubicacion': x.tipoUbicacion,
              'descripcion': x.descripcion,
              'latitud': x.latitud,
              'longitud': x.longitud,
              'altitud_m': x.altitudM,
              'altitud_fuente': x.altitudFuente,
              'precision_gps': x.precisionGps,
              'municipio_id': x.municipioId,
              'sistema_referencia': x.sistemaReferencia,
              'fuente_captura_id': x.fuenteCapturaId,
              'tags_json': x.tags?.toString(),
              'activo': x.activo,
              'creado_en': x.creadoEn,
              'actualizado_en': x.actualizadoEn,
              'geom': x.geom,
            },
          )
          .toList(),
      descargarParcelas: () async =>
          (await api.obtenerParcelas()).map((x) => x.toMap()).toList(),
      descargarGermoplasmas: () async => (await api.obtenerGermoplasmas())
          .map(
            (x) => <String, dynamic>{
              'id': x.id ?? x.identificador,
              'identificador': x.identificador,
              'codigo_accesion': x.codigoAccesion,
              'nombre_local': x.nombreLocal,
              'nombre_asignado_productor': x.nombreAsignadoProductor,
              'nombre_lengua_orig': x.nombreLenguaOrig,
              'raza_id': x.razaId,
              'color_grano_id': x.colorGranoId,
              'ciclo_vegetativo': x.cicloVegetativo,
              'duracion_dias': x.duracionDias,
              'estado_conservacion_id': x.estadoConservacionId,
              'origen_muestra_id': x.origenMuestraId,
              'comunidad_id': x.comunidadId,
              'ubicacion_id': x.ubicacionId,
              'tecnico_id': x.tecnicoId,
              'productor_id': x.productorId,
              'fuente_id': x.fuenteId,
              'notas': x.notas,
              'estado': x.estado,
              'fecha_registro': x.fechaRegistro,
            },
          )
          .toList(),

      descargarEtapasFenologicas: () async =>
          (await api.obtenerEtapasFenologicas())
              .map(
                (e) => <String, dynamic>{
                  'id': e['id'],
                  'codigo': e['codigo'],
                  'nombre': e['nombre'],
                  'descripcion': e['descripcion'],
                },
              )
              .toList(),
      onContinuar: () => Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DashboardScreen(
            modoAcceso: ModoAcceso.online,
            rol: rol,
            usuario: usuario,
          ),
        ),
      ),
    );
  }
}