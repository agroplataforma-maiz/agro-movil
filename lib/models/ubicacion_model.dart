class UbicacionModel {
  final int? id;
  final String parcelaId;
  final String? ubicacionId;
  final int orden;
  final double latitud;
  final double longitud;
  final double? altitudM;
  final double? precisionGps;
  final String? tipoUbicacion;
  final String? descripcion;
  final String fechaCaptura;
  final int sincronizado;

  UbicacionModel({
    this.id,
    required this.parcelaId,
    this.ubicacionId,
    required this.orden,
    required this.latitud,
    required this.longitud,
    this.altitudM,
    this.precisionGps,
    this.tipoUbicacion,
    this.descripcion,
    required this.fechaCaptura,
    this.sincronizado = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'parcela_id': parcelaId,
      'ubicacion_id': ubicacionId,
      'orden': orden,
      'latitud': latitud,
      'longitud': longitud,
      'altitud_m': altitudM,
      'precision_gps': precisionGps,
      'tipo_ubicacion': tipoUbicacion,
      'descripcion': descripcion,
      'fecha_captura': fechaCaptura,
      'sincronizado': sincronizado,
    };
  }

  factory UbicacionModel.fromMap(
    Map<String, dynamic> map,
  ) {
    return UbicacionModel(
      id: map['id'],
      parcelaId: map['parcela_id'],
      ubicacionId: map['ubicacion_id'],
      orden: map['orden'],
      latitud: (map['latitud'] as num).toDouble(),
      longitud: (map['longitud'] as num).toDouble(),
      altitudM:
          (map['altitud_m'] as num?)?.toDouble(),
      precisionGps:
          (map['precision_gps'] as num?)?.toDouble(),
      tipoUbicacion: map['tipo_ubicacion'],
      descripcion: map['descripcion'],
      fechaCaptura: map['fecha_captura'],
      sincronizado: map['sincronizado'] ?? 0,
    );
  }
}