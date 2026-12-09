class ColorGranoModel {
  final int id;
  final String nombre;
  final String? descripcion;
  final bool? esNativo;
  final String? creadoEn;
  final String? actualizadoEn;

  const ColorGranoModel({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.esNativo,
    this.creadoEn,
    this.actualizadoEn,
  });

  factory ColorGranoModel.fromJson(Map<String, dynamic> json) =>
      ColorGranoModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        nombre: json['nombre']?.toString() ?? '',
        descripcion: json['descripcion']?.toString(),
        esNativo: json['es_nativo'] as bool?,
        creadoEn: json['creado_en']?.toString(),
        actualizadoEn: json['actualizado_en']?.toString(),
      );
}
