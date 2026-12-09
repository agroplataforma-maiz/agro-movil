import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class MiPerfilScreen extends StatefulWidget {
  const MiPerfilScreen({super.key});

  @override
  State<MiPerfilScreen> createState() => _MiPerfilScreenState();
}

class _MiPerfilScreenState extends State<MiPerfilScreen> {
  final ApiService _apiService = ApiService();

  int pestanaSeleccionada = 0;

  Map<String, dynamic>? _perfil;

  bool _cargandoPerfil = true;
  bool _errorPerfil = false;

  final TextEditingController _passwordActualController =
      TextEditingController();

  final TextEditingController _passwordNuevoController =
      TextEditingController();

  final TextEditingController _confirmarPasswordController =
      TextEditingController();

  bool _cambiandoPassword = false;

  bool _mostrarPasswordActual = false;
  bool _mostrarPasswordNuevo = false;
  bool _mostrarConfirmarPassword = false;

  static const verdeCultivo = Color(0xFF356B4F);
  static const tierra = Color(0xFFF4EFE4);
  static const doradoMaiz = Color(0xFFD4A73A);
  static const textoPrincipal = Color(0xFF26332C);
  static const textoSecundario = Color(0xFF68736C);
  static const borde = Color(0xFFD7DED8);

  @override
  void initState() {
    super.initState();
    _cargarPerfil();
  }

  @override
  void dispose() {
    _passwordActualController.dispose();
    _passwordNuevoController.dispose();
    _confirmarPasswordController.dispose();
    super.dispose();
  }

  String get nombre {
    return (_perfil?['nombre_completo'] ?? '').toString();
  }

  String get username {
    return (_perfil?['username'] ?? '').toString();
  }

  String get email {
    return (_perfil?['email'] ?? '').toString();
  }

  String get ultimoAcceso {
    return _formatearFechaHora((_perfil?['ultimo_acceso'] ?? '').toString());
  }

  String get fechaCreacion {
    return _formatearFecha((_perfil?['creado_en'] ?? '').toString());
  }

  bool get cuentaActiva {
    return _perfil?['activo'] == true;
  }

  Widget _pantallaCargando() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: verdeCultivo),
          const SizedBox(height: 18),
          Text(
            'Cargando perfil...',
            style: GoogleFonts.spaceMono(fontSize: 10, color: textoSecundario),
          ),
        ],
      ),
    );
  }

  Widget _pantallaError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borde),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0EA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.person_off_outlined,
                  color: Color(0xFFB85C38),
                  size: 28,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'No pudimos cargar tu perfil',
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 22,
                  color: textoPrincipal,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'No fue posible obtener la informacion '
                'actual de tu cuenta.',
                textAlign: TextAlign.center,
                style: GoogleFonts.spaceMono(
                  fontSize: 9,
                  height: 1.5,
                  color: textoSecundario,
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _cargarPerfil,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(
                    'Reintentar',
                    style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: verdeCultivo,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _cargarPerfil() async {
    if (mounted) {
      setState(() {
        _cargandoPerfil = true;
        _errorPerfil = false;
      });
    }

    try {
      final perfil = await _apiService.obtenerMiPerfil();

      if (!mounted) return;

      setState(() {
        _perfil = perfil;
        _cargandoPerfil = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _cargandoPerfil = false;
        _errorPerfil = true;
      });
    }
  }

  String obtenerInicial() {
    final texto = nombre.trim();

    if (texto.isEmpty) {
      return 'U';
    }

    return texto[0].toUpperCase();
  }

  String obtenerRolFormateado() {
    final rol = (_perfil?['rol'] ?? '').toString().trim();

    if (rol.isEmpty) {
      return 'Sin rol';
    }

    return rol
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (palabra) => palabra.isEmpty
              ? ''
              : '${palabra[0].toUpperCase()}'
                    '${palabra.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  String _formatearFecha(String? fechaTexto) {
    if (fechaTexto == null || fechaTexto.isEmpty) {
      return 'No disponible';
    }

    try {
      final fecha = DateTime.parse(fechaTexto).toLocal();

      return '${fecha.day.toString().padLeft(2, '0')}/'
          '${fecha.month.toString().padLeft(2, '0')}/'
          '${fecha.year}';
    } catch (_) {
      return 'No disponible';
    }
  }

  String _formatearFechaHora(String? fechaTexto) {
    if (fechaTexto == null || fechaTexto.isEmpty) {
      return 'No disponible';
    }

    try {
      final fecha = DateTime.parse(fechaTexto).toLocal();

      return '${fecha.day.toString().padLeft(2, '0')}/'
          '${fecha.month.toString().padLeft(2, '0')}/'
          '${fecha.year} '
          '${fecha.hour.toString().padLeft(2, '0')}:'
          '${fecha.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'No disponible';
    }
  }

  Future<void> _cambiarPassword() async {
    FocusScope.of(context).unfocus();

    final passwordActual = _passwordActualController.text.trim();

    final passwordNuevo = _passwordNuevoController.text.trim();

    final confirmarPassword = _confirmarPasswordController.text.trim();

    if (passwordActual.isEmpty) {
      _mostrarMensaje('Ingresa tu contraseña actual.', esError: true);
      return;
    }

    if (passwordNuevo.isEmpty) {
      _mostrarMensaje('Ingresa una nueva contraseña.', esError: true);
      return;
    }

    if (passwordNuevo.length < 8) {
      _mostrarMensaje(
        'La nueva contraseña debe tener al menos 8 caracteres.',
        esError: true,
      );
      return;
    }

    if (confirmarPassword.isEmpty) {
      _mostrarMensaje('Confirma tu nueva contraseña.', esError: true);
      return;
    }

    if (passwordNuevo != confirmarPassword) {
      _mostrarMensaje('Las contraseñas nuevas no coinciden.', esError: true);
      return;
    }

    if (passwordActual == passwordNuevo) {
      _mostrarMensaje(
        'La nueva contraseña debe ser diferente a la actual.',
        esError: true,
      );
      return;
    }

    setState(() {
      _cambiandoPassword = true;
    });

    try {
      await _apiService.cambiarPassword(
        passwordActual: passwordActual,
        passwordNuevo: passwordNuevo,
      );

      if (!mounted) return;

      _passwordActualController.clear();
      _passwordNuevoController.clear();
      _confirmarPasswordController.clear();

      _mostrarMensaje('Contraseña actualizada correctamente.', esError: false);
    } catch (e) {
      if (!mounted) return;

      String mensaje = e.toString();

      if (mensaje.startsWith('Exception: ')) {
        mensaje = mensaje.substring('Exception: '.length);
      }

      _mostrarMensaje(mensaje, esError: true);
    } finally {
      if (mounted) {
        setState(() {
          _cambiandoPassword = false;
        });
      }
    }
  }

  void _mostrarMensaje(String mensaje, {required bool esError}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        backgroundColor: esError ? const Color(0xFFB85C38) : verdeCultivo,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 4),
        content: Row(
          children: [
            Icon(
              esError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                mensaje,
                style: GoogleFonts.spaceMono(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tierra,
      body: SafeArea(
        child: _cargandoPerfil
            ? _pantallaCargando()
            : _errorPerfil
            ? _pantallaError()
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _encabezado(),

                    const SizedBox(height: 18),

                    _pestanas(),

                    const SizedBox(height: 18),

                    if (pestanaSeleccionada == 0)
                      _informacionPersonal()
                    else
                      _seccionPassword(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _encabezado() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: verdeCultivo,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: doradoMaiz.withValues(alpha: 0.7),
                    width: 2,
                  ),
                  color: Colors.white.withValues(alpha: 0.08),
                ),
                child: Center(
                  child: Text(
                    obtenerInicial(),
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 40,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MI CUENTA',
                      style: GoogleFonts.spaceMono(
                        fontSize: 9,
                        color: Colors.white.withValues(alpha: 0.65),
                        letterSpacing: 1.2,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      nombre.isEmpty ? 'Mi perfil' : nombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSerifDisplay(
                        fontSize: 27,
                        color: doradoMaiz,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Wrap(
                      spacing: 7,
                      runSpacing: 6,
                      children: [_etiquetaRol(), _etiquetaUsuario()],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Container(
            width: double.infinity,
            height: 1,
            color: Colors.white.withValues(alpha: 0.10),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _estadistica(
                  valor: fechaCreacion.split('/').last,
                  titulo: 'REGISTRO',
                ),
              ),

              Container(
                width: 1,
                height: 42,
                color: Colors.white.withValues(alpha: 0.12),
              ),

              Expanded(
                child: _estadistica(
                  valor: cuentaActiva ? 'ACTIVA' : 'INACTIVA',
                  titulo: 'ESTADO',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _etiquetaRol() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: doradoMaiz.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: doradoMaiz.withValues(alpha: 0.35)),
      ),
      child: Text(
        obtenerRolFormateado(),
        style: GoogleFonts.spaceMono(
          fontSize: 8,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _etiquetaUsuario() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Text(
        '@$username',
        style: GoogleFonts.spaceMono(
          fontSize: 8,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _estadistica({required String valor, required String titulo}) {
    return Column(
      children: [
        Text(
          valor,
          style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: doradoMaiz),
        ),

        const SizedBox(height: 2),

        Text(
          titulo,
          style: GoogleFonts.spaceMono(
            fontSize: 7,
            fontWeight: FontWeight.bold,
            color: Colors.white.withValues(alpha: 0.55),
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }

  Widget _pestanas() {
    return Container(
      height: 58,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borde),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _botonPestana(
              indice: 0,
              icono: Icons.person_outline,
              texto: 'Información',
            ),
          ),

          Expanded(
            child: _botonPestana(
              indice: 1,
              icono: Icons.key_outlined,
              texto: 'Contraseña',
            ),
          ),
        ],
      ),
    );
  }

  Widget _botonPestana({
    required int indice,
    required IconData icono,
    required String texto,
  }) {
    final seleccionado = pestanaSeleccionada == indice;

    return GestureDetector(
      onTap: () {
        setState(() {
          pestanaSeleccionada = indice;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: double.infinity,
        decoration: BoxDecoration(
          color: seleccionado ? tierra : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: seleccionado
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icono,
              size: 19,
              color: seleccionado ? verdeCultivo : textoSecundario,
            ),

            const SizedBox(width: 8),

            Text(
              texto,
              style: GoogleFonts.spaceMono(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: seleccionado ? textoPrincipal : textoSecundario,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _informacionPersonal() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borde),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Información personal',
                        style: GoogleFonts.dmSerifDisplay(
                          fontSize: 23,
                          color: textoPrincipal,
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        'DATOS DE TU CUENTA',
                        style: GoogleFonts.spaceMono(
                          fontSize: 8,
                          color: textoSecundario,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),

                /*TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: Text(
                    'Editar',
                    style: GoogleFonts.spaceMono(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: TextButton.styleFrom(foregroundColor: verdeCultivo),
                ),*/
              ],
            ),
          ),

          const Divider(height: 1, color: borde),

          _filaDato(
            titulo: 'NOMBRE COMPLETO',
            valor: nombre,
            icono: Icons.person_outline,
          ),

          _filaDato(
            titulo: 'USERNAME',
            valor: '@$username',
            icono: Icons.alternate_email,
            resaltado: true,
          ),

          _filaDato(
            titulo: 'CORREO ELECTRÓNICO',
            valor: email,
            icono: Icons.email_outlined,
          ),

          _filaDato(
            titulo: 'ROL ASIGNADO',
            valor: obtenerRolFormateado(),
            icono: Icons.badge_outlined,
          ),

          _filaDato(
            titulo: 'ÚLTIMO ACCESO',
            valor: ultimoAcceso,
            icono: Icons.login_outlined,
          ),

          _filaDato(
            titulo: 'MIEMBRO DESDE',
            valor: fechaCreacion,
            icono: Icons.calendar_today_outlined,
            ultima: true,
          ),
        ],
      ),
    );
  }

  Widget _filaDato({
    required String titulo,
    required String valor,
    required IconData icono,
    bool resaltado = false,
    bool ultima = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
      decoration: BoxDecoration(
        border: ultima ? null : const Border(bottom: BorderSide(color: borde)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tierra,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icono, size: 19, color: verdeCultivo),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: GoogleFonts.spaceMono(
                    fontSize: 7,
                    fontWeight: FontWeight.bold,
                    color: textoSecundario,
                    letterSpacing: 0.8,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  valor.isEmpty ? 'No disponible' : valor,
                  softWrap: true,
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    fontWeight: resaltado ? FontWeight.bold : FontWeight.normal,
                    color: resaltado ? textoPrincipal : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _seccionPassword() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borde),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tierra,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: verdeCultivo,
                  size: 22,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Contraseña',
                      style: GoogleFonts.dmSerifDisplay(
                        fontSize: 23,
                        color: textoPrincipal,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      'SEGURIDAD DE TU CUENTA',
                      style: GoogleFonts.spaceMono(
                        fontSize: 8,
                        color: textoSecundario,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: tierra.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: doradoMaiz.withValues(alpha: 0.35)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 18, color: doradoMaiz),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    'Por seguridad, necesitas ingresar tu '
                    'contraseña actual antes de establecer una nueva.',
                    style: GoogleFonts.spaceMono(
                      fontSize: 8,
                      height: 1.5,
                      color: textoSecundario,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          Text(
            'Contraseña actual',
            style: GoogleFonts.spaceMono(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: textoPrincipal,
            ),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: _passwordActualController,
            obscureText: !_mostrarPasswordActual,
            textInputAction: TextInputAction.next,
            decoration: _decoracionInput(
              hint: 'Ingresa tu contraseña actual',
              icono: Icons.lock_outline,
              mostrarPassword: _mostrarPasswordActual,
              onMostrarPassword: () {
                setState(() {
                  _mostrarPasswordActual = !_mostrarPasswordActual;
                });
              },
            ),
          ),

          const SizedBox(height: 18),

          Text(
            'Nueva contraseña',
            style: GoogleFonts.spaceMono(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: textoPrincipal,
            ),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: _passwordNuevoController,
            obscureText: !_mostrarPasswordNuevo,
            textInputAction: TextInputAction.next,
            decoration: _decoracionInput(
              hint: 'Ingresa la nueva contraseña',
              icono: Icons.lock_reset_outlined,
              mostrarPassword: _mostrarPasswordNuevo,
              onMostrarPassword: () {
                setState(() {
                  _mostrarPasswordNuevo = !_mostrarPasswordNuevo;
                });
              },
            ),
          ),

          const SizedBox(height: 18),

          Text(
            'Confirmar contraseña',
            style: GoogleFonts.spaceMono(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: textoPrincipal,
            ),
          ),

          const SizedBox(height: 8),

          TextField(
            controller: _confirmarPasswordController,
            obscureText: !_mostrarConfirmarPassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              if (!_cambiandoPassword) {
                _cambiarPassword();
              }
            },
            decoration: _decoracionInput(
              hint: 'Repite la nueva contraseña',
              icono: Icons.lock_outline,
              mostrarPassword: _mostrarConfirmarPassword,
              onMostrarPassword: () {
                setState(() {
                  _mostrarConfirmarPassword = !_mostrarConfirmarPassword;
                });
              },
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _cambiandoPassword ? null : _cambiarPassword,
              icon: _cambiandoPassword
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.lock_reset_outlined, size: 19),
              label: Text(
                _cambiandoPassword
                    ? 'ACTUALIZANDO...'
                    : 'ACTUALIZAR CONTRASEÑA',
                style: GoogleFonts.spaceMono(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: verdeCultivo,
                disabledBackgroundColor: verdeCultivo.withValues(alpha: 0.55),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          Center(
            child: Text(
              'MANTEN SEGURA TU CUENTA AGROMAIZ',
              textAlign: TextAlign.center,
              style: GoogleFonts.spaceMono(
                fontSize: 7,
                fontWeight: FontWeight.bold,
                color: textoSecundario,
                letterSpacing: 0.7,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoracionInput({
    required String hint,
    required IconData icono,
    required bool mostrarPassword,
    required VoidCallback onMostrarPassword,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.spaceMono(
        fontSize: 9,
        color: const Color(0xFF9AA39D),
      ),
      prefixIcon: Icon(icono, color: verdeCultivo, size: 20),
      suffixIcon: IconButton(
        onPressed: onMostrarPassword,
        icon: Icon(
          mostrarPassword
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          color: textoSecundario,
          size: 19,
        ),
      ),
      filled: true,
      fillColor: const Color(0xFFF8FAF8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: verdeCultivo, width: 1.4),
      ),
    );
  }
}