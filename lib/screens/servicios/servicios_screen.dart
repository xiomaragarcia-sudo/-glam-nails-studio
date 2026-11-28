import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/database_helper.dart';
import '../../data/models/servicio.dart';
import '../../data/repositories.dart';
import '../../widgets/comunes.dart';
import 'servicio_form_screen.dart';

/// Catálogo de servicios del salón (READ).
class ServiciosScreen extends StatefulWidget {
  const ServiciosScreen({super.key});

  @override
  State<ServiciosScreen> createState() => _ServiciosScreenState();
}

class _ServiciosScreenState extends State<ServiciosScreen>
    with RecargaAutomatica {
  List<Servicio> _servicios = [];
  bool _cargando = true;

  @override
  ValueNotifier<int> get notificador => DatabaseHelper.instance.cambios;

  @override
  Future<void> recargar() async {
    final l = await serviciosRepo.listar();
    if (!mounted) return;
    setState(() {
      _servicios = l;
      _cargando = false;
    });
  }

  void _abrir([Servicio? s]) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ServicioFormScreen(servicio: s)),
  );

  @override
  Widget build(BuildContext context) {
    final activos = _servicios.where((s) => s.activo).length;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Servicios'),
            Text(
              '$activos activos de ${_servicios.length}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.muted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-servicios',
        onPressed: _abrir,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Nuevo servicio',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _servicios.isEmpty
          ? EstadoVacio(
              icono: Icons.spa_outlined,
              titulo: 'Sin servicios',
              mensaje: 'Agrega los servicios que ofrece tu salón.',
              accion: 'Agregar servicio',
              onAccion: _abrir,
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 176,
              ),
              itemCount: _servicios.length,
              itemBuilder: (_, i) => _TarjetaServicio(
                servicio: _servicios[i],
                onTap: () => _abrir(_servicios[i]),
              ),
            ),
    );
  }
}

class _TarjetaServicio extends StatelessWidget {
  const _TarjetaServicio({required this.servicio, required this.onTap});
  final Servicio servicio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = servicio;
    return Opacity(
      opacity: s.activo ? 1 : 0.55,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconoServicio(color: s.color, icono: s.icono, tamano: 42),
                    const Spacer(),
                    if (!s.activo)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Inactivo',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  s.nombre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      Formato.duracion(s.duracion),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        Formato.soles(s.precio),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                          color: Color(s.color),
                        ),
                      ),
                    ),
                    Text(
                      '${s.vecesSolicitado} ${s.vecesSolicitado == 1 ? 'cita' : 'citas'}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
