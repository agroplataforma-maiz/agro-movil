class ObservacionFenologicaModel {
  final String? id;
  final String parcelaId;
  final String germoplasmaId;
  final int etapaFenologicaId;
  final String partePlanta;
  final String severidad;
  final String? diagnostico;
  final String notas;
  final List<Map<String, dynamic>> fotografias;
  final String? estado;

  const ObservacionFenologicaModel({
    this.id,
    required this.parcelaId,
    required this.germoplasmaId,
    required this.etapaFenologicaId,
    required this.partePlanta,
    required this.severidad,
    this.diagnostico,
    this.notas = '',
    this.fotografias = const [],
    this.estado,
  });

  Map<String, dynamic> toJson() => {
    'parcela_id': parcelaId,
    'germoplasma_id': germoplasmaId,
    'etapa_fenologica_id': etapaFenologicaId,
    'parte_planta': partePlanta,
    'severidad': severidad,
    'diagnostico': diagnostico,
    'notas': notas,
    'fotografias': fotografias,
  };

  factory ObservacionFenologicaModel.fromJson(Map<String, dynamic> json) {
    final fotos = json['fotografias'];
    return ObservacionFenologicaModel(
      id: (json['mongo_id'] ?? json['_id'] ?? json['id'])?.toString(),
      parcelaId: json['parcela_id']?.toString() ?? '',
      germoplasmaId: json['germoplasma_id']?.toString() ?? '',
      etapaFenologicaId:
          int.tryParse('${json['etapa_fenologica_id'] ?? ''}') ?? 0,
      partePlanta: json['parte_planta']?.toString() ?? '',
      severidad: json['severidad']?.toString() ?? '',
      diagnostico: json['diagnostico']?.toString(),
      notas: json['notas']?.toString() ?? '',
      fotografias: fotos is List
          ? fotos
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : [],
      estado: json['estado']?.toString(),
    );
  }
}
