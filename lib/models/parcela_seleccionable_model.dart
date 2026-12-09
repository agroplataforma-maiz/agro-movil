import 'parcela_local_model.dart';

class ParcelaSeleccionableModel {
  final String id;
  final String nombre;
  final String? productorId;

  ParcelaSeleccionableModel({
    required this.id,
    required this.nombre,
    this.productorId,
  });

  factory ParcelaSeleccionableModel.fromJson(Map<String, dynamic> json) {
    return ParcelaSeleccionableModel(
      id: json['id'].toString(),
      nombre: json['nombre']?.toString() ?? 'Sin nombre',
      productorId: json['productor_id']?.toString(),
    );
  }

  ParcelaLocalModel toLocal(String usuarioId) {
    return ParcelaLocalModel(
      id: id,
      usuarioId: usuarioId,
      nombre: nombre,
      productorId: productorId,
    );
  }
}