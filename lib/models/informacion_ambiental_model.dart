class MedicionAmbientalModel {
  final String variable;
  final String valor;
  final String? unidad;
  final String? metodoMedicion;
  final String? responsable;

  const MedicionAmbientalModel({
    required this.variable,
    required this.valor,
    this.unidad,
    this.metodoMedicion,
    this.responsable,
  });

  factory MedicionAmbientalModel.fromJson(Map<String, dynamic> json) =>
      MedicionAmbientalModel(
        variable: json['variable']?.toString() ?? '',
        valor: json['valor']?.toString() ?? '',
        unidad: json['unidad']?.toString(),
        metodoMedicion: json['metodo_medicion']?.toString(),
        responsable: json['responsable']?.toString(),
      );

  Map<String, dynamic> toJson() => {
    'variable': variable,
    'valor': valor,
    if (unidad != null) 'unidad': unidad,
    if (metodoMedicion != null) 'metodo_medicion': metodoMedicion,
    if (responsable != null) 'responsable': responsable,
  };
}

class InformacionAmbientalModel {
  final String? id;
  final String parcelaId;
  final String fecha;
  final List<MedicionAmbientalModel> mediciones;
  final String fuenteDatos;
  final String? identificadorFuente;

  const InformacionAmbientalModel({
    this.id,
    required this.parcelaId,
    required this.fecha,
    required this.mediciones,
    this.fuenteDatos = 'manual',
    this.identificadorFuente,
  });

  factory InformacionAmbientalModel.fromJson(Map<String, dynamic> json) {
    final raw = json['mediciones'];
    return InformacionAmbientalModel(
      id: (json['id'] ?? json['_id'] ?? json['mongo_id'])?.toString(),
      parcelaId: json['parcela_id']?.toString() ?? '',
      fecha: json['fecha']?.toString() ?? '',
      mediciones: raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (e) => MedicionAmbientalModel.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : <MedicionAmbientalModel>[],
      fuenteDatos: json['fuente_datos']?.toString() ?? 'manual',
      identificadorFuente: json['identificador_fuente']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'parcela_id': parcelaId,
    'fecha': fecha,
    'mediciones': mediciones.map((e) => e.toJson()).toList(),
    'fuente_datos': fuenteDatos,
    if (identificadorFuente != null)
      'identificador_fuente': identificadorFuente,
  };
}
