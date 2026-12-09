class InformacionAgronomicaModel {
  final String? id;
  final String parcelaId;
  final String variable;
  final String valor;
  final String? unidad;
  final String fecha;
  final String? metodoMedicion;
  final String? responsable;
  final String? ciclo;
  final int? etapaFenologicaId;

  const InformacionAgronomicaModel({
    this.id,
    required this.parcelaId,
    required this.variable,
    required this.valor,
    this.unidad,
    required this.fecha,
    this.metodoMedicion,
    this.responsable,
    this.ciclo,
    this.etapaFenologicaId,
  });

  factory InformacionAgronomicaModel.fromJson(Map<String, dynamic> json) {
    int? entero(dynamic v) => v == null ? null : int.tryParse(v.toString());
    return InformacionAgronomicaModel(
      id: (json['id'] ?? json['_id'])?.toString(),
      parcelaId: (json['parcela_id'] ?? '').toString(),
      variable: (json['variable'] ?? '').toString(),
      valor: (json['valor'] ?? '').toString(),
      unidad: json['unidad']?.toString(),
      fecha: (json['fecha'] ?? '').toString(),
      metodoMedicion: json['metodo_medicion']?.toString(),
      responsable: json['responsable']?.toString(),
      ciclo: json['ciclo']?.toString(),
      etapaFenologicaId: entero(json['etapa_fenologica_id']),
    );
  }

  Map<String, dynamic> toJson() => {
    'parcela_id': parcelaId,
    'variable': variable,
    'valor': valor,
    'unidad': unidad,
    'fecha': fecha,
    'metodo_medicion': metodoMedicion,
    'responsable': responsable,
    'ciclo': ciclo,
    'etapa_fenologica_id': etapaFenologicaId,
  };
}
