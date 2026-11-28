import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/formato.dart';
import '../../data/models/clienta.dart';
import '../../data/repositories.dart';
import '../../widgets/comunes.dart';

/// Formulario para CREAR o EDITAR una clienta. Devuelve la clienta guardada.
class ClientaFormScreen extends StatefulWidget {
  const ClientaFormScreen({super.key, this.clienta});
  final Clienta? clienta;

  @override
  State<ClientaFormScreen> createState() => _ClientaFormScreenState();
}

class _ClientaFormScreenState extends State<ClientaFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.clienta?.nombre);
  late final _telefono = TextEditingController(text: widget.clienta?.telefono);
  late final _notas = TextEditingController(text: widget.clienta?.notas);
  bool _guardando = false;

  bool get _esEdicion => widget.clienta != null;

  @override
  void initState() {
    super.initState();
    _nombre.addListener(
      () => setState(() {}),
    ); // refresca el avatar de vista previa
  }

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _notas.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);
    final c = Clienta(
      id: widget.clienta?.id,
      nombre: _nombre.text.trim().replaceAll(RegExp(r'\s+'), ' '),
      telefono: _telefono.text.trim(),
      notas: _notas.text.trim(),
      creadoEn: widget.clienta?.creadoEn ?? Formato.fechaBD(DateTime.now()),
    );
    try {
      Clienta guardada;
      if (_esEdicion) {
        await clientasRepo.actualizar(c); // UPDATE
        guardada = c;
      } else {
        final id = await clientasRepo.insertar(c); // CREATE
        guardada = Clienta(
          id: id,
          nombre: c.nombre,
          telefono: c.telefono,
          notas: c.notas,
          creadoEn: c.creadoEn,
        );
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, guardada);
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
                    ? 'Datos de la clienta actualizados'
                    : 'Clienta registrada',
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_esEdicion ? 'Editar clienta' : 'Nueva clienta'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Center(
              child: AvatarIniciales(
                _nombre.text.isEmpty ? '?' : _nombre.text,
                radio: 44,
              ),
            ),
            const SizedBox(height: 28),
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nombre completo',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.length < 3) return 'Ingresa al menos 3 caracteres';
                if (!RegExp(r"^[A-Za-zÁÉÍÓÚáéíóúÑñÜü' ]+$").hasMatch(t)) {
                  return 'Solo se permiten letras y espacios';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _telefono,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              maxLength: 9,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Celular',
                prefixIcon: Icon(Icons.phone_outlined),
                counterText: '',
              ),
              validator: (v) => RegExp(r'^9\d{8}$').hasMatch((v ?? '').trim())
                  ? null
                  : 'Debe tener 9 dígitos y empezar con 9',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notas,
              maxLines: 3,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Preferencias o notas (opcional)',
                hintText: 'Colores favoritos, forma de uña, alergias…',
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 44),
                  child: Icon(Icons.favorite_border_rounded),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _guardando ? null : _guardar,
              child: Text(_esEdicion ? 'Guardar cambios' : 'Registrar clienta'),
            ),
          ],
        ),
      ),
    );
  }
}
