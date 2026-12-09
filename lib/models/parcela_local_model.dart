class ParcelaLocalModel {
  final String id;
  final String usuarioId;
  final String nombre;
  final String? productorId;

  ParcelaLocalModel({
    required this.id,
    required this.usuarioId,
    required this.nombre,
    this.productorId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'nombre': nombre,
      'productor_id': productorId,
    };
  }

  factory ParcelaLocalModel.fromMap(Map<String, dynamic> map) {
    return ParcelaLocalModel(
      id: map['id'].toString(),
      usuarioId: map['usuario_id'].toString(),
      nombre: map['nombre'].toString(),
      productorId: map['productor_id']?.toString(),
    );
  }
}
