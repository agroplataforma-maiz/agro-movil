class ImagenGermoplasmaServidorModel {
  final String germoplasmaId;
  final String? codigoAccesion;
  final String? nombreLocal;
  final String? tipoMedio;
  final String? subtipo;
  final String? nombreArchivo;
  final String? nombreGuardado;
  final String? formato;
  final double? pesoKb;
  final String? bucket;
  final String? objectKey;
  final String? descripcion;
  final String? registradoPor;
  final String? creadoEn;
  final String? actualizadoEn;
  final String id;
  final String? urlTemporal;

  const ImagenGermoplasmaServidorModel({
    required this.germoplasmaId,
    this.codigoAccesion,
    this.nombreLocal,
    this.tipoMedio,
    this.subtipo,
    this.nombreArchivo,
    this.nombreGuardado,
    this.formato,
    this.pesoKb,
    this.bucket,
    this.objectKey,
    this.descripcion,
    this.registradoPor,
    this.creadoEn,
    this.actualizadoEn,
    required this.id,
    this.urlTemporal,
  });

  factory ImagenGermoplasmaServidorModel.fromJson(Map<String, dynamic> json) {
    String? nullableString(dynamic value) => value?.toString();
    return ImagenGermoplasmaServidorModel(
      germoplasmaId: (json['germoplasma_id'] ?? '').toString(),
      codigoAccesion: nullableString(json['codigo_accesion']),
      nombreLocal: nullableString(json['nombre_local']),
      tipoMedio: nullableString(json['tipo_medio']),
      subtipo: nullableString(json['subtipo']),
      nombreArchivo: nullableString(json['nombre_archivo']),
      nombreGuardado: nullableString(json['nombre_guardado']),
      formato: nullableString(json['formato']),
      pesoKb: (json['peso_kb'] as num?)?.toDouble(),
      bucket: nullableString(json['bucket']),
      objectKey: nullableString(json['object_key']),
      descripcion: nullableString(json['descripcion']),
      registradoPor: nullableString(json['registrado_por']),
      creadoEn: nullableString(json['creado_en']),
      actualizadoEn: nullableString(json['actualizado_en']),
      id: (json['id'] ?? '').toString(),
      urlTemporal: nullableString(json['url_temporal']),
    );
  }
}
