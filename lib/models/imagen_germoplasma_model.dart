class ImagenGermoplasmaModel {
  final int? id;
  final String germoplasmaId;
  final String usuarioId;
  final String rutaArchivo;
  final String nombreArchivo;
  final String? subtipo;
  final String? descripcion;
  final String fechaCreacion;
  final int? pesoKb;
  final int sincronizado;

  const ImagenGermoplasmaModel({
    this.id,
    required this.germoplasmaId,
    required this.usuarioId,
    required this.rutaArchivo,
    required this.nombreArchivo,
    this.subtipo,
    this.descripcion,
    required this.fechaCreacion,
    this.pesoKb,
    this.sincronizado = 0,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'germoplasma_id': germoplasmaId,
    'usuario_id': usuarioId,
    'ruta_archivo': rutaArchivo,
    'nombre_archivo': nombreArchivo,
    'subtipo': subtipo,
    'descripcion': descripcion,
    'fecha_creacion': fechaCreacion,
    'peso_kb': pesoKb,
    'sincronizado': sincronizado,
  };

  factory ImagenGermoplasmaModel.fromMap(Map<String, dynamic> m) =>
      ImagenGermoplasmaModel(
        id: (m['id'] as num?)?.toInt(),
        germoplasmaId: m['germoplasma_id'].toString(),
        usuarioId: m['usuario_id'].toString(),
        rutaArchivo: m['ruta_archivo'].toString(),
        nombreArchivo: m['nombre_archivo'].toString(),
        subtipo: m['subtipo'] as String?,
        descripcion: m['descripcion'] as String?,
        fechaCreacion: m['fecha_creacion'].toString(),
        pesoKb: (m['peso_kb'] as num?)?.toInt(),
        sincronizado: (m['sincronizado'] as num?)?.toInt() ?? 0,
      );
}
