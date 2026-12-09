class Investigador {
  final String username;
  final String email;
  final String password;
  final String nombreCompleto;
  final String institucion;
  final String especialidad;
  final String orcid;
  final String pais;
  final String notas;

  Investigador({
    required this.username,
    required this.email,
    required this.password,
    required this.nombreCompleto,
    required this.institucion,
    required this.especialidad,
    required this.orcid,
    required this.pais,
    required this.notas,
  });

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'email': email,
      'password': password,
      'nombre_completo': nombreCompleto,
      'institucion': institucion,
      'especialidad': especialidad,
      'orcid': orcid,
      'pais': pais,
      'notas': notas,
    };
  }
}