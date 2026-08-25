class ImagenParcelaModel {
  final int? id;
  final String parcelaId;
  final String rutaArchivo;
  final String nombreArchivo;
  final String subtipo;
  final String descripcion;
  final String fechaCreacion;
  final int sincronizado;

  ImagenParcelaModel({
    this.id,
    required this.parcelaId,
    required this.rutaArchivo,
    required this.nombreArchivo,
    required this.subtipo,
    required this.descripcion,
    required this.fechaCreacion,
    this.sincronizado = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'parcela_id': parcelaId,
      'ruta_archivo': rutaArchivo,
      'nombre_archivo': nombreArchivo,
      'subtipo': subtipo,
      'descripcion': descripcion,
      'fecha_creacion': fechaCreacion,
      'sincronizado': sincronizado,
    };
  }

  factory ImagenParcelaModel.fromMap(Map<String, dynamic> map) {
    return ImagenParcelaModel(
      id: map['id'],
      parcelaId: map['parcela_id'],
      rutaArchivo: map['ruta_archivo'],
      nombreArchivo: map['nombre_archivo'],
      subtipo: map['subtipo'],
      descripcion: map['descripcion'],
      fechaCreacion: map['fecha_creacion'],
      sincronizado: map['sincronizado'] ?? 0,
    );
  }
}