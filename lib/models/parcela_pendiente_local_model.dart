class ParcelaPendienteLocalModel {
  final String id;
  final String usuarioId;
  final String rol;
  final String nombre;
  final double? superficieHa;
  final int? sistemaManejoId;
  final String? tenencia;
  final String? topografia;
  final String? productorId;
  final int? municipioId;
  final String poligono;
  final double? densidadPlantasHa;
  final String? observacionesSitio;
  final String? descripcionUbicacion;
  final double latitudCentro;
  final double longitudCentro;
  final String creadoEn;
  final int sincronizado;

  const ParcelaPendienteLocalModel({
    required this.id,
    required this.usuarioId,
    required this.rol,
    required this.nombre,
    required this.superficieHa,
    required this.sistemaManejoId,
    required this.tenencia,
    required this.topografia,
    required this.productorId,
    required this.municipioId,
    required this.poligono,
    required this.densidadPlantasHa,
    required this.observacionesSitio,
    required this.descripcionUbicacion,
    required this.latitudCentro,
    required this.longitudCentro,
    required this.creadoEn,
    this.sincronizado = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'rol': rol,
      'nombre': nombre,
      'superficie_ha': superficieHa,
      'sistema_manejo_id': sistemaManejoId,
      'tenencia': tenencia,
      'topografia': topografia,
      'productor_id': productorId,
      'municipio_id': municipioId,
      'poligono': poligono,
      'densidad_plantas_ha': densidadPlantasHa,
      'observaciones_sitio': observacionesSitio,
      'descripcion_ubicacion': descripcionUbicacion,
      'latitud_centro': latitudCentro,
      'longitud_centro': longitudCentro,
      'creado_en': creadoEn,
      'sincronizado': sincronizado,
    };
  }

  factory ParcelaPendienteLocalModel.fromMap(Map<String, dynamic> map) {
    return ParcelaPendienteLocalModel(
      id: map['id'].toString(),
      usuarioId: map['usuario_id'].toString(),
      rol: map['rol'].toString(),
      nombre: map['nombre']?.toString() ?? 'Parcela',
      superficieHa: map['superficie_ha'] == null
          ? null
          : (map['superficie_ha'] as num).toDouble(),
      sistemaManejoId: map['sistema_manejo_id'] == null
          ? null
          : (map['sistema_manejo_id'] as num).toInt(),
      tenencia: map['tenencia']?.toString(),
      topografia: map['topografia']?.toString(),
      productorId: map['productor_id']?.toString(),
      municipioId: map['municipio_id'] == null
          ? null
          : (map['municipio_id'] as num).toInt(),
      poligono: map['poligono']?.toString() ?? '',
      densidadPlantasHa: map['densidad_plantas_ha'] == null
          ? null
          : (map['densidad_plantas_ha'] as num).toDouble(),
      observacionesSitio: map['observaciones_sitio']?.toString(),
      descripcionUbicacion: map['descripcion_ubicacion']?.toString(),
      latitudCentro: (map['latitud_centro'] as num).toDouble(),
      longitudCentro: (map['longitud_centro'] as num).toDouble(),
      creadoEn: map['creado_en']?.toString() ?? '',
      sincronizado: map['sincronizado'] == null
          ? 0
          : (map['sincronizado'] as num).toInt(),
    );
  }
}
