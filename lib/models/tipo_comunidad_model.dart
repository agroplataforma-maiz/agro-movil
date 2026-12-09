/// Valor de catálogo recibido de GET core/comunidades/tipos.
class TipoComunidadModel {
  final String tipo;
  const TipoComunidadModel({required this.tipo});

  factory TipoComunidadModel.fromJson(dynamic json) {
    final valor = json is String ? json : (json is Map ? json['tipo'] : null);
    if (valor is! String || valor.trim().isEmpty) {
      throw const FormatException('Tipo de comunidad inválido');
    }
    return TipoComunidadModel(tipo: valor.trim());
  }

  Map<String, dynamic> toJson() => {'tipo': tipo};
  @override
  String toString() => tipo;
}