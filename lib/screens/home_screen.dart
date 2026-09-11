import 'package:flutter/material.dart';
import '../models/usuario_model.dart';
import '../repo/usuario_repo.dart';
import '../services/sync_service.dart';
import 'login_screen.dart';
import 'camara_screen.dart';
import '../services/api_service.dart';
import 'dart:convert';

class HomeScreen extends StatefulWidget {
  final Usuario usuario;

  const HomeScreen({super.key, required this.usuario});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final UsuarioRepo _usuarioRepo = UsuarioRepo();

  final SyncService _syncService = SyncService.instance;

  final ApiService _apiService = ApiService();

  dynamic usuariosServidor;
  bool cargandoServidor = false;

  List<Usuario> usuarios = [];

  bool cargando = true;
  bool sincronizando = false;

  @override
  void initState() {
    super.initState();
    cargarUsuarios();
  }

  Future<void> cargarUsuarios() async {
    try {
      final resultado = await _usuarioRepo.obtenerUsuarios();

      if (!mounted) return;

      setState(() {
        usuarios = resultado;
        cargando = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al cargar usuarios: $e')));
    }
  }

  Future<void> sincronizarUsuarios() async {
    setState(() {
      sincronizando = true;
    });

    try {
      await _syncService.sincronizarUsuarios();

      await cargarUsuarios();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sincronizacion completada')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al sincronizar: $e')));
    } finally {
      if (!mounted) return;

      setState(() {
        sincronizando = false;
      });
    }
  }

  void cerrarSesion() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

Future<void> cargarUsuariosServidor() async {
  if (cargandoServidor) return;

  setState(() {
    cargandoServidor = true;
  });

  try {
    final datos = await _apiService.obtenerUsuariosServidor();

    if (!mounted) return;

    setState(() {
      usuariosServidor = datos;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Usuarios del servidor obtenidos correctamente'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(e.toString()),
      ),
    );
  } finally {
    if (!mounted) return;

    setState(() {
      cargandoServidor = false;
    });
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Usuarios registrados',)),
      body: SafeArea(
        child: cargando
            ? const Center(child: CircularProgressIndicator())
            : usuarios.isEmpty
            ? const Center(child: Text('No hay usuarios registrados'))
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(16),
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('ID')),
                    DataColumn(label: Text('Nombre')),
                    DataColumn(label: Text('Usuario')),
                    DataColumn(label: Text('Correo')),
                    DataColumn(label: Text('Rol')),
                    DataColumn(label: Text('Sincronizado')),
                    DataColumn(label: Text('Sync_id'))
                  ],
                  rows: usuarios.map((usuario) {
                    return DataRow(
                      cells: [
                        DataCell(Text(usuario.id?.toString() ?? '')),
                        DataCell(Text(usuario.nombreCompleto)),
                        DataCell(Text(usuario.username)),
                        DataCell(Text(usuario.email)),
                        DataCell(Text(usuario.rol)),
                        DataCell(Text(usuario.sincronizado.toString())),
                        DataCell(Text(usuario.syncId)),
                      ],
                    );
                  }).toList(),
                ),
              ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: sincronizando ? null : sincronizarUsuarios,
                  icon: sincronizando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync),
                  label: Text(
                    sincronizando ? 'Sincronizando...' : 'Sincronizar usuarios',
                  ),
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CamaraScreen(),
                      ),
                    );
                  },
                  child: const Text('Usar camara'),
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: cerrarSesion,
                  icon: const Icon(Icons.logout),
                  label: const Text('Cerrar sesion'),
                ),
              ),

              Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Datos del servidor',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: cargandoServidor
                              ? null
                              : cargarUsuariosServidor,
                          child: Text(
                            cargandoServidor
                                ? 'Consultando...'
                                : 'Obtener usuarios del servidor',
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      if (usuariosServidor != null)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Text(
                            const JsonEncoder.withIndent(
                              '  ',
                            ).convert(usuariosServidor),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
