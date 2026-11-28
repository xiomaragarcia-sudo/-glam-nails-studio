import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/database_helper.dart';
import '../../data/models/clienta.dart';
import '../../data/repositories.dart';
import '../../widgets/comunes.dart';
import 'clienta_detalle_screen.dart';
import 'clienta_form_screen.dart';

/// Lista de clientas con búsqueda (READ).
class ClientasScreen extends StatefulWidget {
  const ClientasScreen({super.key});

  @override
  State<ClientasScreen> createState() => _ClientasScreenState();
}

class _ClientasScreenState extends State<ClientasScreen>
    with RecargaAutomatica {
  final _busqueda = TextEditingController();
  List<Clienta> _clientas = [];
  bool _cargando = true;

  @override
  ValueNotifier<int> get notificador => DatabaseHelper.instance.cambios;

  @override
  Future<void> recargar() async {
    final l = await clientasRepo.listar(busqueda: _busqueda.text);
    if (!mounted) return;
    setState(() {
      _clientas = l;
      _cargando = false;
    });
  }

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  void _nueva() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ClientaFormScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Clientas'),
            Text(
              '${_clientas.length} ${_clientas.length == 1 ? 'registrada' : 'registradas'}',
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
        heroTag: 'fab-clientas',
        onPressed: _nueva,
        icon: const Icon(Icons.person_add_alt_rounded),
        label: const Text(
          'Nueva clienta',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: BarraBusqueda(
              controller: _busqueda,
              hint: 'Buscar por nombre o teléfono',
              onChanged: (_) => recargar(),
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _clientas.isEmpty
                ? SingleChildScrollView(
                    child: EstadoVacio(
                      icono: _busqueda.text.isEmpty
                          ? Icons.people_outline_rounded
                          : Icons.person_search_rounded,
                      titulo: _busqueda.text.isEmpty
                          ? 'Aún no tienes clientas'
                          : 'Sin resultados',
                      mensaje: _busqueda.text.isEmpty
                          ? 'Registra a tu primera clienta para empezar a agendar citas.'
                          : 'No se encontró ninguna clienta con "${_busqueda.text}".',
                      accion: _busqueda.text.isEmpty
                          ? 'Registrar clienta'
                          : null,
                      onAccion: _nueva,
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    itemCount: _clientas.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) =>
                        _TarjetaClienta(clienta: _clientas[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaClienta extends StatelessWidget {
  const _TarjetaClienta({required this.clienta});
  final Clienta clienta;

  @override
  Widget build(BuildContext context) {
    final c = clienta;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ClientaDetalleScreen(clientaId: c.id!),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              AvatarIniciales(c.nombre, radio: 24),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.nombre,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 14,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          c.telefono,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Formato.soles(c.totalGastado),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    '${c.visitas} ${c.visitas == 1 ? 'visita' : 'visitas'}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
