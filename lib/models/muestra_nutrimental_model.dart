class SubmuestraNutrimentalModel {
  final int numeroSubmuestra;
  final String colorMazorca;
  final String colorOlote;
  final double largoCm;
  final double diametroCm;
  final double pesoMazorcaG;
  final int numeroHileras;

  const SubmuestraNutrimentalModel({
    required this.numeroSubmuestra,
    required this.colorMazorca,
    required this.colorOlote,
    required this.largoCm,
    required this.diametroCm,
    required this.pesoMazorcaG,
    required this.numeroHileras,
  });

  factory SubmuestraNutrimentalModel.fromJson(Map<String, dynamic> json) {
    return SubmuestraNutrimentalModel(
      numeroSubmuestra: _toInt(json['numero_submuestra']) ?? 1,
      colorMazorca: json['color_mazorca']?.toString() ?? '',
      colorOlote: json['color_olote']?.toString() ?? '',
      largoCm: _toDouble(json['largo_cm']) ?? 0,
      diametroCm: _toDouble(json['diametro_cm']) ?? 0,
      pesoMazorcaG: _toDouble(json['peso_mazorca_g']) ?? 0,
      numeroHileras: _toInt(json['numero_hileras']) ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
    'numero_submuestra': numeroSubmuestra,
    'color_mazorca': colorMazorca,
    'color_olote': colorOlote,
    'largo_cm': largoCm,
    'diametro_cm': diametroCm,
    'peso_mazorca_g': pesoMazorcaG,
    'numero_hileras': numeroHileras,
  };

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}

class MuestraNutrimentalModel {
  final String codigoMuestra;
  final String germoplasmaId;
  final String parcelaId;
  final String comunidadId;
  final String fechaColecta;
  final double pesoMuestraG;
  final String condicionMuestra;
  final String laboratorio;
  final String fechaAnalisis;
  final String notas;
  final int? id;
  final List<SubmuestraNutrimentalModel> submuestras;
  final String? createdAt;
  final String? updatedAt;

  const MuestraNutrimentalModel({
    required this.codigoMuestra,
    required this.germoplasmaId,
    required this.parcelaId,
    required this.comunidadId,
    required this.fechaColecta,
    required this.pesoMuestraG,
    required this.condicionMuestra,
    required this.laboratorio,
    required this.fechaAnalisis,
    required this.notas,
    this.id,
    this.submuestras = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory MuestraNutrimentalModel.fromJson(Map<String, dynamic> json) {
    final lista = json['submuestras'];

    return MuestraNutrimentalModel(
      codigoMuestra: json['codigo_muestra']?.toString() ?? '',
      germoplasmaId: json['germoplasma_id']?.toString() ?? '',
      parcelaId: json['parcela_id']?.toString() ?? '',
      comunidadId: json['comunidad_id']?.toString() ?? '',
      fechaColecta: json['fecha_colecta']?.toString() ?? '',
      pesoMuestraG: _toDouble(json['peso_muestra_g']) ?? 0,
      condicionMuestra: json['condicion_muestra']?.toString() ?? '',
      laboratorio: json['laboratorio']?.toString() ?? '',
      fechaAnalisis: json['fecha_analisis']?.toString() ?? '',
      notas: json['notas']?.toString() ?? '',
      id: _toInt(json['id']),
      submuestras: lista is List
          ? lista
                .whereType<Map<String, dynamic>>()
                .map(SubmuestraNutrimentalModel.fromJson)
                .toList()
          : const [],
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'codigo_muestra': codigoMuestra,
    'germoplasma_id': germoplasmaId,
    'parcela_id': parcelaId,
    'comunidad_id': comunidadId,
    'fecha_colecta': fechaColecta,
    'peso_muestra_g': pesoMuestraG,
    'condicion_muestra': condicionMuestra,
    'laboratorio': laboratorio,
    'fecha_analisis': fechaAnalisis,
    'notas': notas,
    'submuestras': submuestras.map((e) => e.toJson()).toList(),
  };

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
