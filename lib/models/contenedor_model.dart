class ContenedorModel {
  final String id;
  final String nombre;
  final String fechaCreacion;
  final String estado;
  final String usuarioId;
  final String parcelaId;

  ContenedorModel({
    required this.id,
    required this.nombre,
    required this.fechaCreacion,
    required this.usuarioId,
    required this.parcelaId,
    this.estado = 'abierto',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'fecha_creacion': fechaCreacion,
      'estado': estado,
      'usuario_id': usuarioId,
      'parcela_id': parcelaId,
    };
  }

  factory ContenedorModel.fromMap(Map<String, dynamic> map) {
    return ContenedorModel(
      id: map['id'].toString(),
      nombre: map['nombre'].toString(),
      fechaCreacion: map['fecha_creacion'].toString(),
      estado: map['estado']?.toString() ?? 'abierto',
      usuarioId: map['usuario_id'].toString(),
      parcelaId: map['parcela_id'].toString(),
    );
  }

  ContenedorModel copyWith({
    String? nombre,
    String? estado,
    String? parcelaId,
  }) {
    return ContenedorModel(
      id: id,
      nombre: nombre ?? this.nombre,
      fechaCreacion: fechaCreacion,
      estado: estado ?? this.estado,
      usuarioId: usuarioId,
      parcelaId: parcelaId ?? this.parcelaId,
    );
  }
}
