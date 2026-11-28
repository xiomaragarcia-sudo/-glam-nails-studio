import 'package:material_ui/material_ui.dart';

import '../core/formato.dart';
import '../core/theme.dart';

/// Etiqueta de estado de una cita (Pendiente / Atendida / Cancelada).
class EstadoBadge extends StatelessWidget {
  const EstadoBadge(this.estado, {super.key});
  final String estado;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.estado(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            estado,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar circular con las iniciales de la clienta.
class AvatarIniciales extends StatelessWidget {
  const AvatarIniciales(this.nombre, {super.key, this.radio = 22});
  final String nombre;
  final double radio;

  static const _fondos = [
    Color(0xFFF6E8EE),
    Color(0xFFEDE7F6),
    Color(0xFFFFF1E6),
    Color(0xFFE6F4EF),
    Color(0xFFE8F1FA),
  ];
  static const _textos = [
    Color(0xFF8E3B5F),
    Color(0xFF6A4FB0),
    Color(0xFFB8672F),
    Color(0xFF2E8063),
    Color(0xFF3C77B0),
  ];

  @override
  Widget build(BuildContext context) {
    final i = nombre.codeUnits.fold<int>(0, (a, b) => a + b) % _fondos.length;
    return CircleAvatar(
      radius: radio,
      backgroundColor: _fondos[i],
      child: Text(
        Formato.iniciales(nombre),
        style: TextStyle(
          color: _textos[i],
          fontWeight: FontWeight.w600,
          fontSize: radio * 0.72,
        ),
      ),
    );
  }
}

/// Icono de servicio dentro de un recuadro de su color.
class IconoServicio extends StatelessWidget {
  const IconoServicio({
    super.key,
    required this.color,
    required this.icono,
    this.tamano = 44,
  });
  final int color;
  final int icono;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final c = Color(color);
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(tamano * 0.32),
      ),
      child: Icon(
        kIconosServicio[icono] ?? Icons.spa_outlined,
        color: c,
        size: tamano * 0.5,
      ),
    );
  }
}

/// Título de sección con acción opcional a la derecha.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.titulo, {super.key, this.accion, this.onAccion});
  final String titulo;
  final String? accion;
  final VoidCallback? onAccion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          ),
          if (accion != null)
            TextButton(
              onPressed: onAccion,
              child: Text(
                accion!,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}

/// Estado vacío con icono, título y descripción.
class EstadoVacio extends StatelessWidget {
  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    required this.mensaje,
    this.accion,
    this.onAccion,
  });
  final IconData icono;
  final String titulo;
  final String mensaje;
  final String? accion;
  final VoidCallback? onAccion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icono, size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, height: 1.5),
            ),
            if (accion != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: 200,
                child: FilledButton.icon(
                  onPressed: onAccion,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(accion!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Campo de búsqueda redondeado.
class BarraBusqueda extends StatelessWidget {
  const BarraBusqueda({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.muted),
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: ValueListenableBuilder(
          valueListenable: controller,
          builder: (_, v, _) => v.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Limpiar',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                    FocusManager.instance.primaryFocus?.unfocus();
                  },
                ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}

/// Muestra un SnackBar con icono.
void mostrarMensaje(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: error ? const Color(0xFFB3261E) : AppColors.text,
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(texto)),
          ],
        ),
      ),
    );
}

/// Diálogo de confirmación para acciones destructivas.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  String accion = 'Eliminar',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Container(
        padding: const EdgeInsets.all(14),
        decoration: const BoxDecoration(
          color: Color(0xFFFDECEA),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Color(0xFFB3261E),
          size: 28,
        ),
      ),
      title: Text(
        titulo,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600,
          fontSize: 19,
        ),
      ),
      content: Text(
        mensaje,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.muted, height: 1.5),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFB3261E),
            minimumSize: const Size(120, 46),
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(accion),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Mixin que recarga la pantalla cuando cambian los datos en SQLite.
mixin RecargaAutomatica<T extends StatefulWidget> on State<T> {
  ValueNotifier<int> get notificador;
  Future<void> recargar();

  @override
  void initState() {
    super.initState();
    notificador.addListener(_onCambio);
    recargar();
  }

  void _onCambio() {
    if (mounted) recargar();
  }

  @override
  void dispose() {
    notificador.removeListener(_onCambio);
    super.dispose();
  }
}
