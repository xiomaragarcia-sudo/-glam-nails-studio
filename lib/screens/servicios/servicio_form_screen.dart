import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/models/servicio.dart';
import '../../data/repositories.dart';
import '../../widgets/comunes.dart';

/// Formulario para CREAR, EDITAR o ELIMINAR un servicio, con vista previa en vivo.
class ServicioFormScreen extends StatefulWidget {
  const ServicioFormScreen({super.key, this.servicio});
  final Servicio? servicio;

  @override
  State<ServicioFormScreen> createState() => _ServicioFormScreenState();
}

class _ServicioFormScreenState extends State<ServicioFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.servicio?.nombre);
  late final _descripcion = TextEditingController(
    text: widget.servicio?.descripcion,
  );
  late final _precio = TextEditingController(
    text: widget.servicio?.precio.toStringAsFixed(2),
  );
  late int _duracion = widget.servicio?.duracion ?? 60;
  late int _color = widget.servicio?.color ?? AppColors.servicios.first;
  late int _icono = widget.servicio?.icono ?? 0;
  late bool _activo = widget.servicio?.activo ?? true;

  static const _duraciones = [30, 45, 60, 90, 120];

  bool get _esEdicion => widget.servicio != null;

  @override
  void initState() {
    super.initState();
    _nombre.addListener(() => setState(() {}));
    _precio.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nombre.dispose();
    _descripcion.dispose();
    _precio.dispose();
    super.dispose();
  }

  void _cerrarConMensaje(String texto) {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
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
            Text(texto),
          ],
        ),
      ),
    );
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    final s = Servicio(
      id: widget.servicio?.id,
      nombre: _nombre.text.trim(),
      descripcion: _descripcion.text.trim(),
      precio: double.parse(_precio.text.replaceAll(',', '.')),
      duracion: _duracion,
      color: _color,
      icono: _icono,
      activo: _activo,
    );
    try {
      if (_esEdicion) {
        await serviciosRepo.actualizar(s); // UPDATE
      } else {
        await serviciosRepo.insertar(s); // CREATE
      }
      if (mounted) {
        _cerrarConMensaje(
          _esEdicion ? 'Servicio actualizado' : 'Servicio creado',
        );
      }
    } on ReglaNegocioException catch (e) {
      if (mounted) mostrarMensaje(context, e.mensaje, error: true);
    }
  }

  Future<void> _eliminar() async {
    final ok = await confirmar(
      context,
      titulo: '¿Eliminar servicio?',
      mensaje: 'Se eliminará "${widget.servicio!.nombre}" del catálogo.',
    );
    if (!ok) return;
    try {
      await serviciosRepo.eliminar(
        widget.servicio!.id!,
      ); // DELETE (ON DELETE RESTRICT)
      if (mounted) _cerrarConMensaje('Servicio eliminado');
    } on ReglaNegocioException catch (e) {
      if (mounted) mostrarMensaje(context, e.mensaje, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final precio = double.tryParse(_precio.text.replaceAll(',', '.')) ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(_esEdicion ? 'Editar servicio' : 'Nuevo servicio'),
        actions: [
          if (_esEdicion)
            IconButton(
              tooltip: 'Eliminar servicio',
              onPressed: _eliminar,
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFB3261E),
              ),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            // Vista previa
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(_color).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Color(_color).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  IconoServicio(color: _color, icono: _icono, tamano: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _nombre.text.isEmpty
                              ? 'Nombre del servicio'
                              : _nombre.text,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15.5,
                          ),
                        ),
                        Text(
                          '${Formato.duracion(_duracion)} · ${Formato.soles(precio)}',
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
            const SizedBox(height: 22),
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                prefixIcon: Icon(Icons.spa_outlined),
              ),
              validator: (v) => (v ?? '').trim().length < 3
                  ? 'Ingresa al menos 3 caracteres'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descripcion,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
                prefixIcon: Icon(Icons.description_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _precio,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Precio (S/)',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              validator: (v) {
                final n = double.tryParse((v ?? '').replaceAll(',', '.'));
                return (n == null || n <= 0)
                    ? 'Ingresa un precio mayor a 0'
                    : null;
              },
            ),
            const SizedBox(height: 22),
            const Text(
              'Duración',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in _duraciones)
                  ChoiceChip(
                    label: Text(Formato.duracion(d)),
                    selected: _duracion == d,
                    onSelected: (_) => setState(() => _duracion = d),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            const Text('Color', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final c in AppColors.servicios)
                  GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: Container(
                      margin: const EdgeInsets.only(right: 12),
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _color == c
                              ? AppColors.text
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: _color == c
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 20,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            const Text('Icono', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final e in kIconosServicio.entries)
                  GestureDetector(
                    onTap: () => setState(() => _icono = e.key),
                    child: Container(
                      margin: const EdgeInsets.only(right: 10),
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: _icono == e.key
                            ? Color(_color).withValues(alpha: 0.15)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _icono == e.key
                              ? Color(_color)
                              : AppColors.border,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        e.value,
                        color: _icono == e.key
                            ? Color(_color)
                            : AppColors.muted,
                        size: 22,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: SwitchListTile(
                value: _activo,
                onChanged: (v) => setState(() => _activo = v),
                activeThumbColor: AppColors.primary,
                title: const Text(
                  'Servicio activo',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                subtitle: const Text(
                  'Los servicios inactivos no aparecen al agendar',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _guardar,
              child: Text(_esEdicion ? 'Guardar cambios' : 'Crear servicio'),
            ),
          ],
        ),
      ),
    );
  }
}
