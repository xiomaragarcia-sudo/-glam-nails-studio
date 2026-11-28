import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/database_helper.dart';
import '../../data/models/cita.dart';
import '../../data/repositories.dart';
import '../../widgets/comunes.dart';
import 'cita_detalle_sheet.dart';
import 'cita_form_screen.dart';

/// Agenda: selector semanal + línea de tiempo con las citas del día (READ).
class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> with RecargaAutomatica {
  DateTime _dia = _soloFecha(DateTime.now());
  String? _filtro;
  List<Cita> _citas = [];
  Map<String, int> _conteo = {};
  bool _cargando = true;

  static DateTime _soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);
  DateTime get _lunes => _dia.subtract(Duration(days: _dia.weekday - 1));

  @override
  ValueNotifier<int> get notificador => DatabaseHelper.instance.cambios;

  @override
  Future<void> recargar() async {
    final citas = await citasRepo.porDia(_dia, estado: _filtro);
    final conteo = await citasRepo.conteoPorDia(
      _lunes,
      _lunes.add(const Duration(days: 6)),
    );
    if (!mounted) return;
    setState(() {
      _citas = citas;
      _conteo = conteo;
      _cargando = false;
    });
  }

  void _irA(DateTime d) {
    setState(() => _dia = _soloFecha(d));
    recargar();
  }

  Future<void> _elegirFecha() async {
    final f = await showDatePicker(
      context: context,
      initialDate: _dia,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (f != null) _irA(f);
  }

  @override
  Widget build(BuildContext context) {
    final hoy = _soloFecha(DateTime.now());
    final activas = _citas.where((c) => c.estado != 'Cancelada');
    final estimado = activas.fold<double>(0, (a, c) => a + c.precio);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Agenda'),
            Text(
              Formato.mesAnio(_dia),
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.muted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          if (_dia != hoy)
            TextButton(onPressed: () => _irA(hoy), child: const Text('Hoy')),
          IconButton(
            tooltip: 'Elegir fecha',
            onPressed: _elegirFecha,
            icon: const Icon(Icons.calendar_today_outlined, size: 22),
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-agenda',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CitaFormScreen(fechaInicial: _dia)),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Nueva cita',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Column(
        children: [
          // ───── Selector semanal ─────
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Semana anterior',
                  onPressed: () => _irA(_dia.subtract(const Duration(days: 7))),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Row(
                    children: List.generate(7, (i) {
                      final d = _lunes.add(Duration(days: i));
                      return Expanded(
                        child: _DiaChip(
                          dia: d,
                          seleccionado: d == _dia,
                          esHoy: d == hoy,
                          citas: _conteo[Formato.fechaBD(d)] ?? 0,
                          onTap: () => _irA(d),
                        ),
                      );
                    }),
                  ),
                ),
                IconButton(
                  tooltip: 'Semana siguiente',
                  onPressed: () => _irA(_dia.add(const Duration(days: 7))),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),

          // ───── Resumen del día y filtros ─────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _dia == hoy
                            ? 'Hoy, ${Formato.fechaLarga(_dia).toLowerCase()}'
                            : Formato.fechaLarga(_dia),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '${activas.length} ${activas.length == 1 ? 'cita' : 'citas'} · '
                        '${Formato.soles(estimado)} estimados',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [null, ...kEstados].map((e) {
                final sel = _filtro == e;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(e == null ? 'Todas' : '${e}s'),
                    selected: sel,
                    onSelected: (_) {
                      setState(() => _filtro = e);
                      recargar();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),

          // ───── Línea de tiempo ─────
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _citas.isEmpty
                ? SingleChildScrollView(
                    child: EstadoVacio(
                      icono: Icons.event_available_rounded,
                      titulo: _filtro == null
                          ? 'Día libre'
                          : 'Sin citas ${_filtro!.toLowerCase()}s',
                      mensaje: _filtro == null
                          ? 'No hay citas programadas para este día.'
                          : 'No hay citas con este estado en el día seleccionado.',
                      accion: _filtro == null ? 'Agendar cita' : null,
                      onAccion: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CitaFormScreen(fechaInicial: _dia),
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 20, 100),
                    itemCount: _citas.length,
                    itemBuilder: (_, i) => _ItemLinea(
                      cita: _citas[i],
                      ultimo: i == _citas.length - 1,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DiaChip extends StatelessWidget {
  const _DiaChip({
    required this.dia,
    required this.seleccionado,
    required this.esHoy,
    required this.citas,
    required this.onTap,
  });
  final DateTime dia;
  final bool seleccionado;
  final bool esHoy;
  final int citas;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = seleccionado ? Colors.white : AppColors.text;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: seleccionado ? AppColors.gradiente : null,
          color: seleccionado ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: seleccionado
                ? Colors.transparent
                : (esHoy ? AppColors.primary : AppColors.border),
          ),
        ),
        child: Column(
          children: [
            Text(
              Formato.diaSemanaCorto(dia),
              style: TextStyle(
                fontSize: 11,
                color: seleccionado ? Colors.white70 : AppColors.muted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${dia.day}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: citas == 0
                    ? Colors.transparent
                    : (seleccionado ? AppColors.gold : AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemLinea extends StatelessWidget {
  const _ItemLinea({required this.cita, required this.ultimo});
  final Cita cita;
  final bool ultimo;

  @override
  Widget build(BuildContext context) {
    final ini = Formato.aMinutos(cita.hora);
    final colorEstado = AppColors.estado(cita.estado);
    final cancelada = cita.estado == 'Cancelada';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 52,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    cita.hora,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    Formato.hora(ini + cita.duracion),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 28,
            child: Column(
              children: [
                const SizedBox(height: 18),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: colorEstado, width: 3),
                  ),
                ),
                if (!ultimo)
                  Expanded(child: Container(width: 2, color: AppColors.border)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Opacity(
                opacity: cancelada ? 0.6 : 1,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => mostrarDetalleCita(context, cita),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            color: Color(cita.servicioColor),
                            width: 4,
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  cita.clientaNombre,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14.5,
                                    decoration: cancelada
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                              EstadoBadge(cita.estado),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                kIconosServicio[cita.servicioIcono],
                                size: 15,
                                color: Color(cita.servicioColor),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  cita.servicioNombre,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 15,
                                color: AppColors.muted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                Formato.duracion(cita.duracion),
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12.5,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                Formato.soles(cita.precio),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
