class Tecnico {
  final String username;
  final String email;
  final String password;
  final String nombreCompleto;
  final String institucion;
  final String especialidad;
  final String notas;

  Tecnico({
    required this.username,
    required this.email,
    required this.password,
    required this.nombreCompleto,
    required this.institucion,
    required this.especialidad,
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
      'notas': notas,
    };
  }

  factory Tecnico.fromJson(Map<String, dynamic> json) {
    return Tecnico(
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      password: '',
      nombreCompleto:
          json['nombre_completo']?.toString() ?? '',
      institucion:
          json['institucion']?.toString() ?? '',
      especialidad:
          json['especialidad']?.toString() ?? '',
      notas: json['notas']?.toString() ?? '',
    );
  }
}