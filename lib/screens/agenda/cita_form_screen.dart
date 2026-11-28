import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/models/cita.dart';
import '../../data/models/clienta.dart';
import '../../data/models/servicio.dart';
import '../../data/repositories.dart';
import '../../widgets/comunes.dart';
import '../clientas/clienta_form_screen.dart';

/// Formulario para CREAR o EDITAR una cita.
class CitaFormScreen extends StatefulWidget {
  const CitaFormScreen({
    super.key,
    this.cita,
    this.fechaInicial,
    this.clientaInicial,
  });

  final Cita? cita; // null = nueva cita
  final DateTime? fechaInicial;
  final Clienta? clientaInicial;

  @override
  State<CitaFormScreen> createState() => _CitaFormScreenState();
}

class _CitaFormScreenState extends State<CitaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _precioCtrl = TextEditingController();
  final _notasCtrl = TextEditingController();

  List<Servicio> _servicios = [];
  int? _clientaId;
  String _clientaNombre = '';
  Servicio? _servicio;
  late DateTime _fecha;
  late TimeOfDay _hora;
  String _estado = 'Pendiente';
  bool _guardando = false;
  bool _intentoGuardar = false;

  bool get _esEdicion => widget.cita != null;

  @override
  void initState() {
    super.initState();
    final c = widget.cita;
    _fecha = c != null
        ? Formato.desdeBD(c.fecha)
        : (widget.fechaInicial ?? DateTime.now());
    if (c != null) {
      final m = Formato.aMinutos(c.hora);
      _hora = TimeOfDay(hour: m ~/ 60, minute: m % 60);
      _clientaId = c.clientaId;
      _clientaNombre = c.clientaNombre;
      _precioCtrl.text = c.precio.toStringAsFixed(2);
      _notasCtrl.text = c.notas;
      _estado = c.estado;
    } else {
      _hora = const TimeOfDay(hour: 10, minute: 0);
      if (widget.clientaInicial != null) {
        _clientaId = widget.clientaInicial!.id;
        _clientaNombre = widget.clientaInicial!.nombre;
      }
    }
    _cargarServicios();
  }

  Future<void> _cargarServicios() async {
    final lista = await serviciosRepo.listar();
    if (!mounted) return;
    setState(() {
      // En edición se muestra también el servicio aunque esté desactivado.
      _servicios = lista
          .where((s) => s.activo || s.id == widget.cita?.servicioId)
          .toList();
      if (widget.cita != null) {
        _servicio = _servicios
            .where((s) => s.id == widget.cita!.servicioId)
            .firstOrNull;
      }
    });
  }

  @override
  void dispose() {
    _precioCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  int get _duracion => _servicio?.duracion ?? widget.cita?.duracion ?? 0;

  Future<void> _elegirClienta() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final elegida = await showModalBottomSheet<Clienta>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _SelectorClienta(),
    );
    if (elegida != null) {
      setState(() {
        _clientaId = elegida.id;
        _clientaNombre = elegida.nombre;
      });
    }
  }

  Future<void> _elegirFecha() async {
    final f = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (f != null) setState(() => _fecha = f);
  }

  Future<void> _elegirHora() async {
    final h = await showTimePicker(context: context, initialTime: _hora);
    if (h != null) setState(() => _hora = h);
  }

  Future<void> _guardar() async {
    setState(() => _intentoGuardar = true);
    final formOk = _formKey.currentState!.validate();
    if (!formOk || _clientaId == null || _servicio == null) {
      mostrarMensaje(context, 'Completa los campos obligatorios', error: true);
      return;
    }
    setState(() => _guardando = true);
    final cita = Cita(
      id: widget.cita?.id,
      clientaId: _clientaId!,
      servicioId: _servicio!.id!,
      fecha: Formato.fechaBD(_fecha),
      hora: Formato.hora(_hora.hour * 60 + _hora.minute),
      duracion: _duracion,
      precio: double.parse(_precioCtrl.text.replaceAll(',', '.')),
      estado: _estado,
      notas: _notasCtrl.text.trim(),
    );
    try {
      if (_esEdicion) {
        await citasRepo.actualizar(cita); // UPDATE
      } else {
        await citasRepo.insertar(cita); // CREATE
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, true);
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                _esEdicion
                    ? 'Cita actualizada correctamente'
                    : 'Cita agendada correctamente',
              ),
            ],
          ),
        ),
      );
    } on ReglaNegocioException catch (e) {
      if (mounted) {
        setState(() => _guardando = false);
        mostrarMensaje(context, e.mensaje, error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inicio = _hora.hour * 60 + _hora.minute;
    return Scaffold(
      appBar: AppBar(title: Text(_esEdicion ? 'Editar cita' : 'Nueva cita')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            // ───── Clienta ─────
            const _Etiqueta('Clienta'),
            _Selector(
              icono: Icons.person_outline_rounded,
              texto: _clientaId == null
                  ? 'Seleccionar clienta'
                  : _clientaNombre,
              vacio: _clientaId == null,
              error: _intentoGuardar && _clientaId == null
                  ? 'Selecciona una clienta'
                  : null,
              leading: _clientaId == null
                  ? null
                  : AvatarIniciales(_clientaNombre, radio: 16),
              onTap: _elegirClienta,
            ),

            // ───── Servicio ─────
            const _Etiqueta('Servicio'),
            if (_intentoGuardar && _servicio == null)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Selecciona un servicio',
                  style: TextStyle(color: Color(0xFFB3261E), fontSize: 12),
                ),
              ),
            ..._servicios.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _OpcionServicio(
                  servicio: s,
                  seleccionado: _servicio?.id == s.id,
                  onTap: () => setState(() {
                    _servicio = s;
                    _precioCtrl.text = s.precio.toStringAsFixed(
                      2,
                    ); // precio sugerido
                  }),
                ),
              ),
            ),

            // ───── Fecha y hora ─────
            const _Etiqueta('Fecha y hora'),
            Row(
              children: [
                Expanded(
                  child: _Selector(
                    icono: Icons.event_outlined,
                    texto: Formato.fechaCorta(_fecha),
                    onTap: _elegirFecha,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Selector(
                    icono: Icons.schedule_rounded,
                    texto: Formato.hora(inicio),
                    onTap: _elegirHora,
                  ),
                ),
              ],
            ),
            if (_servicio != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Duración ${Formato.duracion(_duracion)} · termina a las ${Formato.hora(inicio + _duracion)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),

            // ───── Precio y notas ─────
            const _Etiqueta('Detalles'),
            TextFormField(
              controller: _precioCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Precio (S/)',
                prefixIcon: Icon(Icons.payments_outlined),
                helperText:
                    'Se completa con el precio del servicio; puedes ajustarlo.',
              ),
              validator: (v) {
                final n = double.tryParse((v ?? '').replaceAll(',', '.'));
                if (n == null || n <= 0) return 'Ingresa un precio válido';
                if (n > 2000) return 'El precio parece demasiado alto';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notasCtrl,
              maxLines: 3,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notas (opcional)',
                hintText: 'Color, diseño, indicaciones…',
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 44),
                  child: Icon(Icons.notes_rounded),
                ),
              ),
            ),
            if (_esEdicion) ...[
              const _Etiqueta('Estado'),
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: AppColors.estado(_estado)
                      .withValues(alpha: 0.14),
                  selectedForegroundColor: AppColors.estado(_estado),
                  side: const BorderSide(color: AppColors.border),
                  textStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
                segments: [
                  for (final e in kEstados)
                    ButtonSegment(value: e, label: Text(e)),
                ],
                selected: {_estado},
                onSelectionChanged: (s) => setState(() => _estado = s.first),
              ),
            ],
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _guardando ? null : _guardar,
              child: _guardando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Text(_esEdicion ? 'Guardar cambios' : 'Agendar cita'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 10),
    child: Text(
      texto.toUpperCase(),
      style: const TextStyle(
        fontSize: 11.5,
        letterSpacing: 1,
        fontWeight: FontWeight.w600,
        color: AppColors.muted,
      ),
    ),
  );
}

/// Campo "tocable" con el mismo estilo que los TextField.
class _Selector extends StatelessWidget {
  const _Selector({
    required this.icono,
    required this.texto,
    required this.onTap,
    this.vacio = false,
    this.error,
    this.leading,
  });
  final IconData icono;
  final String texto;
  final VoidCallback onTap;
  final bool vacio;
  final String? error;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: error != null ? const Color(0xFFB3261E) : AppColors.border,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              child: Row(
                children: [
                  leading ?? Icon(icono, color: AppColors.muted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      texto,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        color: vacio ? AppColors.muted : AppColors.text,
                        fontWeight: vacio ? FontWeight.w400 : FontWeight.w500,
                      ),
                    ),
                  ),
                  const Icon(Icons.expand_more_rounded, color: AppColors.muted),
                ],
              ),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(left: 14, top: 6),
            child: Text(
              error!,
              style: const TextStyle(color: Color(0xFFB3261E), fontSize: 12),
            ),
          ),
      ],
    );
  }
}

class _OpcionServicio extends StatelessWidget {
  const _OpcionServicio({
    required this.servicio,
    required this.seleccionado,
    required this.onTap,
  });
  final Servicio servicio;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: seleccionado ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: seleccionado ? AppColors.primary : AppColors.border,
          width: seleccionado ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              IconoServicio(
                color: servicio.color,
                icono: servicio.icono,
                tamano: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      servicio.nombre,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      Formato.duracion(servicio.duracion),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                Formato.soles(servicio.precio),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 8),
              Icon(
                seleccionado
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: seleccionado ? AppColors.primary : AppColors.border,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hoja inferior para buscar y elegir una clienta (o crear una nueva).
class _SelectorClienta extends StatefulWidget {
  const _SelectorClienta();

  @override
  State<_SelectorClienta> createState() => _SelectorClientaState();
}

class _SelectorClientaState extends State<_SelectorClienta> {
  final _busqueda = TextEditingController();
  List<Clienta> _lista = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final l = await clientasRepo.listar(busqueda: _busqueda.text);
    if (mounted) setState(() => _lista = l);
  }

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Seleccionar clienta',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final nueva = await Navigator.push<Clienta>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ClientaFormScreen(),
                      ),
                    );
                    if (nueva != null && context.mounted) {
                      Navigator.pop(context, nueva);
                    }
                  },
                  icon: const Icon(Icons.person_add_alt_rounded, size: 20),
                  label: const Text('Nueva'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: BarraBusqueda(
              controller: _busqueda,
              hint: 'Buscar por nombre o teléfono',
              onChanged: (_) => _cargar(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _lista.isEmpty
                ? const EstadoVacio(
                    icono: Icons.person_search_rounded,
                    titulo: 'Sin resultados',
                    mensaje: 'Registra una clienta nueva con el botón "Nueva".',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: _lista.length,
                    separatorBuilder: (_, _) =>
                        const Divider(indent: 72, endIndent: 16),
                    itemBuilder: (_, i) {
                      final c = _lista[i];
                      return ListTile(
                        leading: AvatarIniciales(c.nombre),
                        title: Text(
                          c.nombre,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        subtitle: Text(
                          c.telefono,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        onTap: () => Navigator.pop(context, c),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
