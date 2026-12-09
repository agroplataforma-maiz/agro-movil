class ImagenParcelaModel {
  final int? id;
  final String? contenedorId;
  final String parcelaId;
  final String rutaArchivo;
  final String nombreArchivo;
  final String? subtipo;
  final String? descripcion;
  final String? uuidEnvio;
  final double latitud;
  final double longitud;
  final double? altitudM;
  final double? precisionGps;
  final String fechaCreacion;
  final int? pesoKb;
  final int sincronizado;

  ImagenParcelaModel({
    this.id,
    this.contenedorId,
    required this.parcelaId,
    required this.rutaArchivo,
    required this.nombreArchivo,
    required this.subtipo,
    required this.descripcion,
    required this.uuidEnvio,
    required this.latitud,
    required this.longitud,
    required this.altitudM,
    required this.precisionGps,
    required this.fechaCreacion,
    required this.pesoKb,
    this.sincronizado = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'contenedor_id': contenedorId,
      'parcela_id': parcelaId,
      'ruta_archivo': rutaArchivo,
      'nombre_archivo': nombreArchivo,
      'subtipo': subtipo,
      'descripcion': descripcion,
      'uuid_envio': uuidEnvio,
      'latitud': latitud,
      'longitud': longitud,
      'altitud_m': altitudM,
      'precision_gps': precisionGps,
      'fecha_creacion': fechaCreacion,
      'peso_kb': pesoKb,
      'sincronizado': sincronizado,
    };
  }

  factory ImagenParcelaModel.fromMap(Map<String, dynamic> map) {
    return ImagenParcelaModel(
      id: map['id'],
      contenedorId: map['contenedor_id'] as String?,
      parcelaId: map['parcela_id'] as String,
      rutaArchivo: map['ruta_archivo'] as String,
      nombreArchivo: map['nombre_archivo'] as String,
      subtipo: map['subtipo'] as String?,
      descripcion: map['descripcion'] as String?,
      uuidEnvio: map['uuid_envio'] as String?,
      latitud: (map['latitud'] as num).toDouble(),
      longitud: (map['longitud'] as num).toDouble(),
      altitudM: (map['altitud_m'] as num?)?.toDouble(),
      precisionGps: (map['precision_gps'] as num?)?.toDouble(),
      fechaCreacion: map['fecha_creacion'] as String,
      pesoKb: (map['peso_kb'] as num?)?.toInt(),
      sincronizado: (map['sincronizado'] as num?)?.toInt() ?? 0,
    );
  }
}
