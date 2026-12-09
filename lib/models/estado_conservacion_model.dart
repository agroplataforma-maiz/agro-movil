class EstadoConservacionModel {
  final int id;
  final String nombre;
  final String? descripcion;
  final int? nivelRiesgo;
  final String? creadoEn;
  final String? actualizadoEn;

  const EstadoConservacionModel({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.nivelRiesgo,
    this.creadoEn,
    this.actualizadoEn,
  });

  factory EstadoConservacionModel.fromJson(Map<String, dynamic> json) =>
      EstadoConservacionModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        nombre: json['nombre']?.toString() ?? '',
        descripcion: json['descripcion']?.toString(),
        nivelRiesgo: (json['nivel_riesgo'] as num?)?.toInt(),
        creadoEn: json['creado_en']?.toString(),
        actualizadoEn: json['actualizado_en']?.toString(),
      );
}
