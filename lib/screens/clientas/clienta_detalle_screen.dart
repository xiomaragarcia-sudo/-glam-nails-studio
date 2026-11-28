import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/database_helper.dart';
import '../../data/models/cita.dart';
import '../../data/models/clienta.dart';
import '../../data/repositories.dart';
import '../../widgets/comunes.dart';
import '../agenda/cita_detalle_sheet.dart';
import '../agenda/cita_form_screen.dart';
import 'clienta_form_screen.dart';

/// Perfil de la clienta: estadísticas, preferencias e historial de citas (JOIN).
class ClientaDetalleScreen extends StatefulWidget {
  const ClientaDetalleScreen({super.key, required this.clientaId});
  final int clientaId;

  @override
  State<ClientaDetalleScreen> createState() => _ClientaDetalleScreenState();
}

class _ClientaDetalleScreenState extends State<ClientaDetalleScreen>
    with RecargaAutomatica {
  Clienta? _clienta;
  List<Cita> _historial = [];
  bool _eliminando = false;

  @override
  ValueNotifier<int> get notificador => DatabaseHelper.instance.cambios;

  @override
  Future<void> recargar() async {
    final c = await clientasRepo.obtener(widget.clientaId);
    final h = await citasRepo.porClienta(widget.clientaId);
    if (!mounted) return;
    if (c == null) {
      if (!_eliminando) {
        Navigator.pop(context); // fue eliminada desde otra pantalla
      }
      return;
    }
    setState(() {
      _clienta = c;
      _historial = h;
    });
  }

  Future<void> _eliminar() async {
    final c = _clienta!;
    final n = await clientasRepo.contarCitas(c.id!);
    if (!mounted) return;
    final ok = await confirmar(
      context,
      titulo: '¿Eliminar clienta?',
      mensaje: n == 0
          ? 'Se eliminará a ${c.nombre} de forma permanente.'
          : 'Se eliminará a ${c.nombre} y también sus $n citas registradas.',
    );
    if (!ok) return;
    _eliminando = true;
    await clientasRepo.eliminar(c.id!); // DELETE (con ON DELETE CASCADE)
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Text('Clienta eliminada'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _clienta;
    if (c == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final proximas = _historial.where((x) => x.estado == 'Pendiente').length;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ClientaFormScreen(clienta: c)),
            ),
          ),
          IconButton(
            tooltip: 'Eliminar',
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFB3261E),
            ),
            onPressed: _eliminar,
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-clienta',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CitaFormScreen(clientaInicial: c)),
        ),
        icon: const Icon(Icons.event_available_rounded),
        label: const Text(
          'Agendar cita',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
        children: [
          Center(child: AvatarIniciales(c.nombre, radio: 42)),
          const SizedBox(height: 14),
          Center(
            child: Text(
              c.nombre,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.phone_outlined,
                  size: 16,
                  color: AppColors.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  c.telefono,
                  style: const TextStyle(color: AppColors.muted),
                ),
                const Text('  ·  ', style: TextStyle(color: AppColors.muted)),
                Text(
                  'Desde ${Formato.fechaCorta(Formato.desdeBD(c.creadoEn))}',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _Stat(valor: '${c.visitas}', etiqueta: 'Visitas'),
              const SizedBox(width: 10),
              _Stat(
                valor: Formato.soles(c.totalGastado),
                etiqueta: 'Invertido',
              ),
              const SizedBox(width: 10),
              _Stat(valor: '$proximas', etiqueta: 'Pendientes'),
            ],
          ),
          if (c.notas.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.favorite_border_rounded,
                    color: AppColors.gold,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(c.notas, style: const TextStyle(height: 1.5)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            'Historial de citas',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          if (_historial.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Todavía no tiene citas registradas.',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (final (i, h) in _historial.indexed) ...[
                    if (i > 0) const Divider(indent: 72),
                    ListTile(
                      onTap: () => mostrarDetalleCita(context, h),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      leading: IconoServicio(
                        color: h.servicioColor,
                        icono: h.servicioIcono,
                        tamano: 42,
                      ),
                      title: Text(
                        h.servicioNombre,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        '${Formato.fechaCorta(Formato.desdeBD(h.fecha))} · ${h.hora} · ${Formato.soles(h.precio)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: EstadoBadge(h.estado),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.valor, required this.etiqueta});
  final String valor;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              FittedBox(
                child: Text(
                  valor,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                etiqueta,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
