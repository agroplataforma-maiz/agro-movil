class AsignacionTecnicoProductor {
  final String id;
  final String tecnicoCampoId;
  final String productorId;
  final String estado;
  final DateTime? fechaAsignacion;
  final DateTime? fechaFinalizacion;
  final String notas;
  final String motivoFinalizacion;
  final String asignadoPorUsuarioId;
  final String finalizadoPorUsuarioId;
  final DateTime? creadoEn;
  final DateTime? actualizadoEn;

  AsignacionTecnicoProductor({
    required this.id,
    required this.tecnicoCampoId,
    required this.productorId,
    required this.estado,
    this.fechaAsignacion,
    this.fechaFinalizacion,
    required this.notas,
    required this.motivoFinalizacion,
    required this.asignadoPorUsuarioId,
    required this.finalizadoPorUsuarioId,
    this.creadoEn,
    this.actualizadoEn,
  });

  factory AsignacionTecnicoProductor.fromJson(
    Map<String, dynamic> json,
  ) {
    return AsignacionTecnicoProductor(
      id: json['id']?.toString() ?? '',
      tecnicoCampoId: json['tecnico_campo_id']?.toString() ?? '',
      productorId: json['productor_id']?.toString() ?? '',
      estado: json['estado']?.toString() ?? '',
      fechaAsignacion: json['fecha_asignacion'] != null
          ? DateTime.tryParse(
              json['fecha_asignacion'].toString(),
            )
          : null,
      fechaFinalizacion: json['fecha_finalizacion'] != null
          ? DateTime.tryParse(
              json['fecha_finalizacion'].toString(),
            )
          : null,
      notas: json['notas']?.toString() ?? '',
      motivoFinalizacion:
          json['motivo_finalizacion']?.toString() ?? '',
      asignadoPorUsuarioId:
          json['asignado_por_usuario_id']?.toString() ?? '',
      finalizadoPorUsuarioId:
          json['finalizado_por_usuario_id']?.toString() ?? '',
      creadoEn: json['creado_en'] != null
          ? DateTime.tryParse(
              json['creado_en'].toString(),
            )
          : null,
      actualizadoEn: json['actualizado_en'] != null
          ? DateTime.tryParse(
              json['actualizado_en'].toString(),
            )
          : null,
    );
  }
}