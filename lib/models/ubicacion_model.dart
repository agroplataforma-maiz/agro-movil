class UbicacionModel {
  final String id;
  final String nombre;
  final String tipoUbicacion;
  final String? descripcion;
  final double latitud;
  final double longitud;
  final double? altitudM;
  final String? altitudFuente;
  final double? precisionGps;
  final int? municipioId;
  final String sistemaReferencia;
  final int? fuenteCapturaId;
  final List<dynamic>? tags;
  final bool activo;
  final String? creadoEn;
  final String? actualizadoEn;
  final String? geom;

  UbicacionModel({
    required this.id,
    required this.nombre,
    required this.tipoUbicacion,
    this.descripcion,
    required this.latitud,
    required this.longitud,
    this.altitudM,
    this.altitudFuente,
    this.precisionGps,
    this.municipioId,
    required this.sistemaReferencia,
    this.fuenteCapturaId,
    this.tags,
    required this.activo,
    this.creadoEn,
    this.actualizadoEn,
    this.geom,
  });

  factory UbicacionModel.fromJson(Map<String, dynamic> json) {
    return UbicacionModel(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      tipoUbicacion: json['tipo_ubicacion']?.toString() ?? '',
      descripcion: json['descripcion']?.toString(),

      latitud: _toDouble(json['latitud']) ?? 0.0,
      longitud: _toDouble(json['longitud']) ?? 0.0,

      altitudM: _toDouble(json['altitud_m']),

      altitudFuente: json['altitud_fuente']?.toString(),

      precisionGps: _toDouble(json['precision_gps']),

      municipioId: _toInt(json['municipio_id']),

      sistemaReferencia: json['sistema_referencia']?.toString() ?? 'WGS84',

      fuenteCapturaId: _toInt(json['fuente_captura_id']),

      tags: json['tags'] is List ? List<dynamic>.from(json['tags']) : null,

      activo: json['activo'] == true,

      creadoEn: json['creado_en']?.toString(),
      actualizadoEn: json['actualizado_en']?.toString(),
      geom: json['geom']?.toString(),
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;

    if (value is num) {
      return value.toDouble();
    }

    if (value is String) {
      return double.tryParse(value);
    }

    return null;
  }

  static int? _toInt(dynamic value) {
    if (value == null) return null;

    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    if (value is String) {
      return int.tryParse(value);
    }

    return null;
  }
}