class TecnicoProductorModel {
  final String tecnicoCampoId;
  final String productorId;
  final String? estado;
  final String? notas;

  TecnicoProductorModel({
    required this.tecnicoCampoId,
    required this.productorId,
    this.estado,
    this.notas,
  });

  factory TecnicoProductorModel.fromJson(Map<String, dynamic> json) {
    return TecnicoProductorModel(
      tecnicoCampoId: json['tecnico_campo_id']?.toString() ?? '',
      productorId: json['productor_id']?.toString() ?? '',
      estado: json['estado']?.toString(),
      notas: json['notas']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'tecnico_campo_id': tecnicoCampoId,
      'productor_id': productorId,
      'estado': estado,
      'notas': notas,
    };
  }

  factory TecnicoProductorModel.fromMap(Map<String, dynamic> map) {
    return TecnicoProductorModel(
      tecnicoCampoId: map['tecnico_campo_id']?.toString() ?? '',
      productorId: map['productor_id']?.toString() ?? '',
      estado: map['estado']?.toString(),
      notas: map['notas']?.toString(),
    );
  }
}
