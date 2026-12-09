class DatoCaracterizacion {
  const DatoCaracterizacion({
    this.estado = 'no_registrado',
    this.valor,
    this.unidad,
  });
  final String estado;
  final dynamic valor;
  final String? unidad;

  Map<String, dynamic> toJson() => {
    'estado': estado,
    'valor': estado == 'conocido' ? valor : null,
    'unidad': estado == 'conocido' ? unidad : null,
  };

  factory DatoCaracterizacion.fromJson(dynamic data) {
    final m = data is Map
        ? Map<String, dynamic>.from(data)
        : <String, dynamic>{};
    return DatoCaracterizacion(
      estado: m['estado']?.toString() ?? 'no_registrado',
      valor: m['valor'],
      unidad: m['unidad']?.toString(),
    );
  }
}

class CaracterizacionMaizModel {
  CaracterizacionMaizModel({
    this.id,
    required this.parcelaId,
    required this.germoplasmaId,
    required this.planta,
    required this.mazorca,
    required this.grano,
    this.observacionesGenerales,
  });

  final String? id;
  final String parcelaId;
  final String germoplasmaId;
  final Map<String, DatoCaracterizacion> planta;
  final Map<String, DatoCaracterizacion> mazorca;
  final Map<String, DatoCaracterizacion> grano;
  final String? observacionesGenerales;

  Map<String, dynamic> toJson() => {
    'parcela_id': parcelaId,
    'germoplasma_id': germoplasmaId,
    'planta': planta.map((k, v) => MapEntry(k, v.toJson())),
    'mazorca': mazorca.map((k, v) => MapEntry(k, v.toJson())),
    'grano': grano.map((k, v) => MapEntry(k, v.toJson())),
    'observaciones_generales': observacionesGenerales,
  };

  factory CaracterizacionMaizModel.fromJson(Map<String, dynamic> json) {
    Map<String, DatoCaracterizacion> grupo(String key) {
      final raw = json[key];
      if (raw is! Map) return {};
      return raw.map(
        (k, v) => MapEntry(k.toString(), DatoCaracterizacion.fromJson(v)),
      );
    }

    return CaracterizacionMaizModel(
      id: json['id']?.toString(),
      parcelaId: json['parcela_id']?.toString() ?? '',
      germoplasmaId: json['germoplasma_id']?.toString() ?? '',
      planta: grupo('planta'),
      mazorca: grupo('mazorca'),
      grano: grupo('grano'),
      observacionesGenerales: json['observaciones_generales']?.toString(),
    );
  }
}
