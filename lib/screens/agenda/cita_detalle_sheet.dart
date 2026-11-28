import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/models/cita.dart';
import '../../data/repositories.dart';
import '../../widgets/comunes.dart';
import 'cita_form_screen.dart';

/// Muestra el detalle de una cita con acciones: cambiar estado, editar y eliminar.
Future<void> mostrarDetalleCita(BuildContext context, Cita cita) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _DetalleCita(cita: cita),
  );
}

class _DetalleCita extends StatefulWidget {
  const _DetalleCita({required this.cita});
  final Cita cita;

  @override
  State<_DetalleCita> createState() => _DetalleCitaState();
}

class _DetalleCitaState extends State<_DetalleCita> {
  late Cita _cita = widget.cita;

  Future<void> _cambiarEstado(String estado) async {
    if (estado == _cita.estado) return;
    try {
      if (estado != 'Cancelada') {
        // Al reactivar una cita cancelada se vuelve a validar el horario.
        final cruce = await citasRepo.buscarCruce(
          _cita.copyWith(estado: estado),
        );
        if (cruce != null) {
          throw ReglaNegocioException(
            'El horario se cruza con la cita de ${cruce.clientaNombre}.',
          );
        }
      }
      await citasRepo.cambiarEstado(_cita.id!, estado); // UPDATE parcial
      setState(() => _cita = _cita.copyWith(estado: estado));
      if (mounted) mostrarMensaje(context, 'Cita marcada como $estado');
    } on ReglaNegocioException catch (e) {
      if (mounted) mostrarMensaje(context, e.mensaje, error: true);
    }
  }

  Future<void> _eliminar() async {
    final ok = await confirmar(
      context,
      titulo: '¿Eliminar cita?',
      mensaje:
          'Se eliminará la cita de ${_cita.clientaNombre} del '
          '${Formato.fechaCorta(Formato.desdeBD(_cita.fecha))} a las ${_cita.hora}.',
    );
    if (!ok || !mounted) return;
    await citasRepo.eliminar(_cita.id!); // DELETE
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Text('Cita eliminada'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _cita;
    final ini = Formato.aMinutos(c.hora);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconoServicio(
                  color: c.servicioColor,
                  icono: c.servicioIcono,
                  tamano: 52,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.servicioNombre,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      EstadoBadge(c.estado),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  _Fila(
                    Icons.person_outline_rounded,
                    'Clienta',
                    c.clientaNombre,
                  ),
                  _Fila(Icons.phone_outlined, 'Teléfono', c.clientaTelefono),
                  _Fila(
                    Icons.event_outlined,
                    'Fecha',
                    Formato.fechaLarga(Formato.desdeBD(c.fecha)),
                  ),
                  _Fila(
                    Icons.schedule_rounded,
                    'Horario',
                    '${c.hora} – ${Formato.hora(ini + c.duracion)} (${Formato.duracion(c.duracion)})',
                  ),
                  _Fila(
                    Icons.payments_outlined,
                    'Precio',
                    Formato.soles(c.precio),
                  ),
                  if (c.notas.isNotEmpty)
                    _Fila(Icons.notes_rounded, 'Notas', c.notas),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Estado de la cita',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: AppColors.estado(c.estado)
                      .withValues(alpha: 0.14),
                  selectedForegroundColor: AppColors.estado(c.estado),
                  side: const BorderSide(color: AppColors.border),
                  textStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
                segments: const [
                  ButtonSegment(value: 'Pendiente', label: Text('Pendiente')),
                  ButtonSegment(value: 'Atendida', label: Text('Atendida')),
                  ButtonSegment(value: 'Cancelada', label: Text('Cancelada')),
                ],
                selected: {c.estado},
                onSelectionChanged: (s) => _cambiarEstado(s.first),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB3261E),
                    ),
                    onPressed: _eliminar,
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Eliminar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CitaFormScreen(cita: c),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila(this.icono, this.etiqueta, this.valor);
  final IconData icono;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 19, color: AppColors.muted),
          const SizedBox(width: 12),
          SizedBox(
            width: 72,
            child: Text(
              etiqueta,
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
