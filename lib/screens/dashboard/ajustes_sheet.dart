import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/database_helper.dart';
import '../../data/repositories.dart';
import '../../widgets/comunes.dart';

/// Hoja inferior de ajustes: nombre, datos de demostración, restablecer e info de la BD.
Future<void> mostrarAjustes(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _AjustesSheet(),
  );
}

class _AjustesSheet extends StatefulWidget {
  const _AjustesSheet();

  @override
  State<_AjustesSheet> createState() => _AjustesSheetState();
}

class _AjustesSheetState extends State<_AjustesSheet> {
  final _nombre = TextEditingController();
  Map<String, int> _conteo = {};

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    _nombre.text = await ajustesRepo.leer('nombre_usuaria') ?? '';
    final db = await DatabaseHelper.instance.database;
    final c = <String, int>{};
    for (final t in ['clientas', 'servicios', 'citas']) {
      c[t] =
          Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM $t')) ??
          0;
    }
    if (mounted) setState(() => _conteo = c);
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Ajustes', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 20),
            TextField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Tu nombre',
                prefixIcon: const Icon(Icons.person_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: 'Guardar nombre',
                  icon: const Icon(
                    Icons.check_rounded,
                    color: AppColors.primary,
                  ),
                  onPressed: () async {
                    await ajustesRepo.guardar(
                      'nombre_usuaria',
                      _nombre.text.trim(),
                    );
                    if (context.mounted) {
                      FocusManager.instance.primaryFocus?.unfocus();
                      mostrarMensaje(context, 'Nombre actualizado');
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.storage_rounded, color: AppColors.primary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Base de datos local (SQLite)',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'glam_nails.db · ${_conteo['clientas'] ?? 0} clientas · '
                          '${_conteo['servicios'] ?? 0} servicios · ${_conteo['citas'] ?? 0} citas',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _iconoTile(Icons.auto_awesome_rounded, AppColors.gold),
              title: const Text(
                'Cargar datos de demostración',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: const Text(
                'Agrega clientas y citas de ejemplo',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () async {
                await cargarDatosDemo();
                await _cargar();
                if (context.mounted) {
                  mostrarMensaje(context, 'Datos de demostración cargados');
                }
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _iconoTile(
                Icons.restart_alt_rounded,
                const Color(0xFFB3261E),
              ),
              title: const Text(
                'Restablecer datos',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: Color(0xFFB3261E),
                ),
              ),
              subtitle: const Text(
                'Elimina clientas y citas, y restaura los servicios',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () async {
                final ok = await confirmar(
                  context,
                  titulo: '¿Restablecer datos?',
                  mensaje: 'Se eliminarán todas las clientas y citas. Esta acción no se puede deshacer.',
                  accion: 'Restablecer',
                );
                if (!ok) return;
                await DatabaseHelper.instance.restablecer();
                await _cargar();
                if (context.mounted) {
                  mostrarMensaje(context, 'Datos restablecidos');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconoTile(IconData i, Color c) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(i, color: c, size: 22),
  );
}

/// Inserta clientas y citas de ejemplo en una sola transacción.
/// Citas pasadas = Atendidas (algunas canceladas); citas futuras = Pendientes.
Future<void> cargarDatosDemo() async {
  final db = await DatabaseHelper.instance.database;
  const clientas = [
    ['Valeria Quispe', '987654321', 'Prefiere tonos nude.'],
    ['Camila Rojas', '912345678', 'Alérgica a la acetona.'],
    ['Lucía Mendoza', '956781234', ''],
    ['Daniela Flores', '934567812', 'Le gustan los diseños florales.'],
    ['Andrea Castillo', '978123456', ''],
    ['Fernanda Torres', '965432187', 'Uñas cortas, forma almendra.'],
    ['Mariana Salazar', '923456781', ''],
    ['Sofía Huamán', '945612378', 'Cliente frecuente.'],
  ];
  final hoy = DateTime.now();
  final base = DateTime(hoy.year, hoy.month, hoy.day);

  await db.transaction((txn) async {
    final servicios = await txn.query(
      'servicios',
      where: 'activo = 1',
      orderBy: 'id',
    );
    if (servicios.isEmpty) return;
    final ids = <int>[];
    for (final c in clientas) {
      final existente = await txn.query(
        'clientas',
        where: 'telefono = ?',
        whereArgs: [c[1]],
      );
      ids.add(
        existente.isNotEmpty
            ? existente.first['id'] as int
            : await txn.insert('clientas', {
                'nombre': c[0],
                'telefono': c[1],
                'notas': c[2],
                'creado_en': Formato.fechaBD(
                  base.subtract(const Duration(days: 30)),
                ),
              }),
      );
    }

    var k = 0;
    for (var d = -6; d <= 4; d++) {
      final dia = base.add(Duration(days: d));
      final cantidad = 2 + (d + 7) % 3; // 2 a 4 citas por día
      var minuto = 9 * 60 + 30 * ((d + 7) % 2);
      for (var j = 0; j < cantidad; j++) {
        final s = servicios[(k * 5 + j) % servicios.length];
        final dur = s['duracion'] as int;
        String estado;
        if (d < 0) {
          estado = (k % 9 == 4) ? 'Cancelada' : 'Atendida';
        } else if (d == 0) {
          estado = j == 0 ? 'Atendida' : 'Pendiente';
        } else {
          estado = 'Pendiente';
        }
        await txn.insert('citas', {
          'clienta_id': ids[k % ids.length],
          'servicio_id': s['id'],
          'fecha': Formato.fechaBD(dia),
          'hora': Formato.hora(minuto),
          'duracion': dur,
          'precio': s['precio'],
          'estado': estado,
          'notas': '',
        });
        minuto += dur + 30;
        k++;
      }
    }
  });
  DatabaseHelper.instance.notificar();
}
