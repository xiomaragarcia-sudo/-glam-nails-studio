import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/database_helper.dart';
import '../../data/models/cita.dart';
import '../../data/repositories.dart';
import '../../widgets/comunes.dart';
import '../agenda/cita_detalle_sheet.dart';
import '../agenda/cita_form_screen.dart';
import '../shell.dart';
import 'ajustes_sheet.dart';

/// Panel de inicio: saludo, indicadores, gráfico de ingresos y próximas citas.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with RecargaAutomatica {
  ResumenDashboard? _r;
  List<Cita> _proximas = [];
  String _nombre = '';

  @override
  ValueNotifier<int> get notificador => DatabaseHelper.instance.cambios;

  @override
  Future<void> recargar() async {
    final r = await reportesRepo.resumen();
    final prox = await citasRepo.proximas();
    final nombre = await ajustesRepo.leer('nombre_usuaria') ?? '';
    if (!mounted) return;
    setState(() {
      _r = r;
      _proximas = prox;
      _nombre = nombre;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ahora = DateTime.now();
    final r = _r;
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab-dashboard',
        tooltip: 'Nueva cita',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CitaFormScreen()),
        ),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: r == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 100),
                children: [
                  // ───── Encabezado ─────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                Formato.fechaLarga(ahora),
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _nombre.isEmpty
                                    ? Formato.saludo(ahora)
                                    : '${Formato.saludo(ahora)}, ${_nombre.split(' ').first}',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Ajustes',
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primarySoft,
                          ),
                          onPressed: () => mostrarAjustes(context),
                          icon: const Icon(
                            Icons.tune_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ───── Tarjeta principal de ingresos ─────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: _TarjetaIngresos(
                      resumen: r,
                      mes: Formato.mes(ahora),
                    ),
                  ),

                  // ───── Indicadores ─────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: _Indicador(
                            icono: Icons.event_available_rounded,
                            valor: '${r.citasHoy}',
                            etiqueta: 'Citas hoy',
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Indicador(
                            icono: Icons.pending_actions_rounded,
                            valor: '${r.pendientesHoy}',
                            etiqueta: 'Por atender',
                            color: AppColors.pendiente,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Indicador(
                            icono: Icons.people_alt_rounded,
                            valor: '${r.totalClientas}',
                            etiqueta: 'Clientas',
                            color: const Color(0xFF6A4FB0),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ───── Gráfico de la semana ─────
                  const TituloSeccion('Ingresos de los últimos 7 días'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
                        child: SizedBox(
                          height: 180,
                          child: _GraficoSemana(valores: r.ingresos7Dias),
                        ),
                      ),
                    ),
                  ),

                  // ───── Próximas citas ─────
                  TituloSeccion(
                    'Próximas citas',
                    accion: 'Ver agenda',
                    onAccion: () => tabActual.value = 1,
                  ),
                  if (_proximas.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Icon(
                                Icons.event_busy_rounded,
                                color: AppColors.muted,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'No tienes citas pendientes próximas.',
                                  style: TextStyle(color: AppColors.muted),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    ..._proximas.map(
                      (c) => Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: _ProximaCita(cita: c),
                      ),
                    ),

                  // ───── Servicios más solicitados ─────
                  if (r.topServicios.isNotEmpty) ...[
                    const TituloSeccion('Servicios más solicitados'),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                          child: Column(
                            children: [
                              for (final (i, s) in r.topServicios.indexed)
                                _BarraServicio(
                                  nombre: s.key,
                                  cantidad: s.value,
                                  maximo: r.topServicios.first.value,
                                  color: Color(
                                    AppColors.servicios[i %
                                        AppColors.servicios.length],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _TarjetaIngresos extends StatelessWidget {
  const _TarjetaIngresos({required this.resumen, required this.mes});
  final ResumenDashboard resumen;
  final String mes;

  @override
  Widget build(BuildContext context) {
    final semana = resumen.ingresos7Dias.fold<double>(0, (a, b) => a + b);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppColors.gradiente,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -30,
            top: -40,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Ingresos de $mes',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                Formato.soles(resumen.ingresosMes),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _pildora(
                    Icons.check_circle_outline_rounded,
                    '${resumen.atendidasMes} citas atendidas',
                  ),
                  const SizedBox(width: 8),
                  _pildora(
                    Icons.trending_up_rounded,
                    'Semana: ${Formato.soles(semana)}',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pildora(IconData i, String t) => Flexible(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(i, color: AppColors.gold, size: 15),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              t,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 11.5),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Indicador extends StatelessWidget {
  const _Indicador({
    required this.icono,
    required this.valor,
    required this.etiqueta,
    required this.color,
  });
  final IconData icono;
  final String valor;
  final String etiqueta;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icono, color: color, size: 18),
            ),
            const SizedBox(height: 12),
            Text(
              valor,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            Text(
              etiqueta,
              style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _GraficoSemana extends StatelessWidget {
  const _GraficoSemana({required this.valores});
  final List<double> valores;

  @override
  Widget build(BuildContext context) {
    final hoy = DateTime.now();
    final maximo = valores.fold<double>(0, (a, b) => a > b ? a : b);
    // Escala "redonda" para el eje Y (pasos de 25, 50, 100...).
    const pasos = [25.0, 50.0, 100.0, 200.0, 250.0, 500.0, 1000.0];
    final paso = pasos.firstWhere(
      (p) => p * 4 >= maximo * 1.1,
      orElse: () => 2000.0,
    );
    final techo = paso * 4;
    return BarChart(
      BarChartData(
        maxY: techo,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: techo / 4,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: AppColors.border,
            strokeWidth: 1,
            dashArray: [4, 4],
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.text,
            getTooltipItem: (g, _, rod, _) => BarTooltipItem(
              Formato.soles(rod.toY),
              const TextStyle(
                color: Colors.white,
                fontFamily: 'Poppins',
                fontSize: 12,
              ),
            ),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: techo / 4,
              getTitlesWidget: (v, _) => Text(
                '${v.toInt()}',
                style: const TextStyle(color: AppColors.muted, fontSize: 10.5),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              getTitlesWidget: (v, _) {
                final d = hoy.subtract(Duration(days: 6 - v.toInt()));
                final esHoy = v.toInt() == 6;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    esHoy ? 'Hoy' : Formato.diaSemanaCorto(d),
                    style: TextStyle(
                      color: esHoy ? AppColors.primary : AppColors.muted,
                      fontWeight: esHoy ? FontWeight.w600 : FontWeight.w400,
                      fontSize: 11,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < valores.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: valores[i],
                  width: 18,
                  borderRadius: BorderRadius.circular(6),
                  color: i == 6
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.35),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: techo,
                    color: AppColors.background,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ProximaCita extends StatelessWidget {
  const _ProximaCita({required this.cita});
  final Cita cita;

  @override
  Widget build(BuildContext context) {
    final fecha = Formato.desdeBD(cita.fecha);
    final hoy = DateTime.now();
    final esHoy =
        fecha.year == hoy.year &&
        fecha.month == hoy.month &&
        fecha.day == hoy.day;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => mostrarDetalleCita(context, cita),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 58,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      cita.hora,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      esHoy ? 'Hoy' : '${fecha.day}/${fecha.month}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cita.clientaNombre,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${cita.servicioNombre} · ${Formato.duracion(cita.duracion)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                Formato.soles(cita.precio),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarraServicio extends StatelessWidget {
  const _BarraServicio({
    required this.nombre,
    required this.cantidad,
    required this.maximo,
    required this.color,
  });
  final String nombre;
  final int cantidad;
  final int maximo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  nombre,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '$cantidad ${cantidad == 1 ? 'cita' : 'citas'}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: maximo == 0 ? 0 : cantidad / maximo,
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}
