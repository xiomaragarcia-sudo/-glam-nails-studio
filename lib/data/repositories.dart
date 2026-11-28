import 'package:sqflite/sqflite.dart';

import '../core/formato.dart';
import 'database_helper.dart';
import 'models/cita.dart';
import 'models/clienta.dart';
import 'models/servicio.dart';

final _helper = DatabaseHelper.instance;

/// Error de negocio con un mensaje listo para mostrar al usuario.
class ReglaNegocioException implements Exception {
  final String mensaje;
  ReglaNegocioException(this.mensaje);
  @override
  String toString() => mensaje;
}

// ═══════════════════════════ CLIENTAS ═══════════════════════════
class ClientaRepository {
  /// READ con agregados: número de visitas, total gastado y última visita.
  Future<List<Clienta>> listar({String busqueda = ''}) async {
    final db = await _helper.database;
    final filtro = '%${busqueda.trim()}%';
    final filas = await db.rawQuery(
      '''
      SELECT c.*,
             SUM(CASE WHEN ci.estado = 'Atendida' THEN 1 ELSE 0 END)          AS visitas,
             IFNULL(SUM(CASE WHEN ci.estado = 'Atendida' THEN ci.precio END), 0) AS total_gastado,
             MAX(CASE WHEN ci.estado = 'Atendida' THEN ci.fecha END)          AS ultima_visita
      FROM clientas c
      LEFT JOIN citas ci ON ci.clienta_id = c.id
      WHERE c.nombre LIKE ? OR c.telefono LIKE ?
      GROUP BY c.id
      ORDER BY c.nombre COLLATE NOCASE
    ''',
      [filtro, filtro],
    );
    return filas.map(Clienta.fromMap).toList();
  }

  Future<Clienta?> obtener(int id) async {
    final lista = await (await _helper.database).rawQuery(
      '''
      SELECT c.*,
             SUM(CASE WHEN ci.estado = 'Atendida' THEN 1 ELSE 0 END)          AS visitas,
             IFNULL(SUM(CASE WHEN ci.estado = 'Atendida' THEN ci.precio END), 0) AS total_gastado,
             MAX(CASE WHEN ci.estado = 'Atendida' THEN ci.fecha END)          AS ultima_visita
      FROM clientas c LEFT JOIN citas ci ON ci.clienta_id = c.id
      WHERE c.id = ? GROUP BY c.id''',
      [id],
    );
    return lista.isEmpty ? null : Clienta.fromMap(lista.first);
  }

  /// CREATE
  Future<int> insertar(Clienta c) async {
    try {
      final id = await (await _helper.database).insert('clientas', c.toMap());
      _helper.notificar();
      return id;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw ReglaNegocioException(
          'Ya existe una clienta con el teléfono ${c.telefono}.',
        );
      }
      rethrow;
    }
  }

  /// UPDATE
  Future<void> actualizar(Clienta c) async {
    try {
      await (await _helper.database).update(
        'clientas',
        c.toMap(),
        where: 'id = ?',
        whereArgs: [c.id],
      );
      _helper.notificar();
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw ReglaNegocioException(
          'Ya existe otra clienta con el teléfono ${c.telefono}.',
        );
      }
      rethrow;
    }
  }

  /// DELETE: por ON DELETE CASCADE también se eliminan sus citas.
  Future<void> eliminar(int id) async {
    await (await _helper.database).delete(
      'clientas',
      where: 'id = ?',
      whereArgs: [id],
    );
    _helper.notificar();
  }

  Future<int> contarCitas(int id) async {
    final r = await (await _helper.database).rawQuery(
      'SELECT COUNT(*) AS n FROM citas WHERE clienta_id = ?',
      [id],
    );
    return r.first['n'] as int;
  }
}

// ═══════════════════════════ SERVICIOS ═══════════════════════════
class ServicioRepository {
  Future<List<Servicio>> listar({bool soloActivos = false}) async {
    final db = await _helper.database;
    final filas = await db.rawQuery('''
      SELECT s.*, COUNT(c.id) AS veces
      FROM servicios s LEFT JOIN citas c ON c.servicio_id = s.id AND c.estado != 'Cancelada'
      ${soloActivos ? 'WHERE s.activo = 1' : ''}
      GROUP BY s.id
      ORDER BY s.nombre COLLATE NOCASE''');
    return filas.map(Servicio.fromMap).toList();
  }

  Future<int> insertar(Servicio s) async {
    try {
      final id = await (await _helper.database).insert('servicios', s.toMap());
      _helper.notificar();
      return id;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw ReglaNegocioException(
          'Ya existe un servicio llamado "${s.nombre}".',
        );
      }
      rethrow;
    }
  }

  Future<void> actualizar(Servicio s) async {
    try {
      await (await _helper.database).update(
        'servicios',
        s.toMap(),
        where: 'id = ?',
        whereArgs: [s.id],
      );
      _helper.notificar();
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw ReglaNegocioException(
          'Ya existe un servicio llamado "${s.nombre}".',
        );
      }
      rethrow;
    }
  }

  /// DELETE protegido por ON DELETE RESTRICT: no se puede borrar un servicio con citas.
  Future<void> eliminar(int id) async {
    try {
      await (await _helper.database).delete(
        'servicios',
        where: 'id = ?',
        whereArgs: [id],
      );
      _helper.notificar();
    } on DatabaseException catch (e) {
      if (e.toString().contains('FOREIGN KEY')) {
        throw ReglaNegocioException(
          'No se puede eliminar: el servicio tiene citas registradas. Puedes desactivarlo.',
        );
      }
      rethrow;
    }
  }
}

// ═══════════════════════════ CITAS ═══════════════════════════
class CitaRepository {
  static const _select = '''
    SELECT ci.*,
           cl.nombre   AS clienta_nombre,
           cl.telefono AS clienta_telefono,
           s.nombre    AS servicio_nombre,
           s.color     AS servicio_color,
           s.icono     AS servicio_icono
    FROM citas ci
    INNER JOIN clientas  cl ON cl.id = ci.clienta_id
    INNER JOIN servicios s  ON s.id  = ci.servicio_id''';

  /// READ: citas de un día (con filtro opcional por estado).
  Future<List<Cita>> porDia(DateTime dia, {String? estado}) async {
    final db = await _helper.database;
    final args = <Object>[Formato.fechaBD(dia)];
    var where = 'WHERE ci.fecha = ?';
    if (estado != null) {
      where += ' AND ci.estado = ?';
      args.add(estado);
    }
    final filas = await db.rawQuery('$_select $where ORDER BY ci.hora', args);
    return filas.map(Cita.fromMap).toList();
  }

  Future<List<Cita>> porClienta(int clientaId) async {
    final filas = await (await _helper.database).rawQuery(
      '$_select WHERE ci.clienta_id = ? ORDER BY ci.fecha DESC, ci.hora DESC',
      [clientaId],
    );
    return filas.map(Cita.fromMap).toList();
  }

  /// Próximas citas pendientes a partir de este momento.
  Future<List<Cita>> proximas({int limite = 4}) async {
    final ahora = DateTime.now();
    final filas = await (await _helper.database).rawQuery(
      '''
      $_select
      WHERE ci.estado = 'Pendiente'
        AND (ci.fecha > ? OR (ci.fecha = ? AND ci.hora >= ?))
      ORDER BY ci.fecha, ci.hora LIMIT ?''',
      [
        Formato.fechaBD(ahora),
        Formato.fechaBD(ahora),
        Formato.hora(ahora.hour * 60 + ahora.minute),
        limite,
      ],
    );
    return filas.map(Cita.fromMap).toList();
  }

  /// Cantidad de citas (no canceladas) por día, para los puntos del calendario.
  Future<Map<String, int>> conteoPorDia(DateTime desde, DateTime hasta) async {
    final filas = await (await _helper.database).rawQuery(
      '''
      SELECT fecha, COUNT(*) AS n FROM citas
      WHERE fecha BETWEEN ? AND ? AND estado != 'Cancelada'
      GROUP BY fecha''',
      [Formato.fechaBD(desde), Formato.fechaBD(hasta)],
    );
    return {for (final f in filas) f['fecha'] as String: f['n'] as int};
  }

  /// Regla de negocio: no permitir dos citas que se crucen en el mismo horario.
  Future<Cita?> buscarCruce(Cita nueva) async {
    final citasDia = await porDia(Formato.desdeBD(nueva.fecha));
    final ini = Formato.aMinutos(nueva.hora), fin = ini + nueva.duracion;
    for (final c in citasDia) {
      if (c.id == nueva.id || c.estado == 'Cancelada') continue;
      final cIni = Formato.aMinutos(c.hora), cFin = cIni + c.duracion;
      if (ini < cFin && cIni < fin) return c;
    }
    return null;
  }

  Future<int> insertar(Cita c) async {
    final cruce = await buscarCruce(c);
    if (cruce != null) {
      throw ReglaNegocioException(
        'El horario se cruza con la cita de ${cruce.clientaNombre} (${cruce.hora}, ${Formato.duracion(cruce.duracion)}).',
      );
    }
    final id = await (await _helper.database).insert('citas', c.toMap());
    _helper.notificar();
    return id;
  }

  Future<void> actualizar(Cita c) async {
    if (c.estado != 'Cancelada') {
      final cruce = await buscarCruce(c);
      if (cruce != null) {
        throw ReglaNegocioException(
          'El horario se cruza con la cita de ${cruce.clientaNombre} (${cruce.hora}).',
        );
      }
    }
    await (await _helper.database).update(
      'citas',
      c.toMap(),
      where: 'id = ?',
      whereArgs: [c.id],
    );
    _helper.notificar();
  }

  Future<void> cambiarEstado(int id, String estado) async {
    await (await _helper.database).update(
      'citas',
      {'estado': estado},
      where: 'id = ?',
      whereArgs: [id],
    );
    _helper.notificar();
  }

  Future<void> eliminar(int id) async {
    await (await _helper.database).delete(
      'citas',
      where: 'id = ?',
      whereArgs: [id],
    );
    _helper.notificar();
  }
}

// ═══════════════════════════ REPORTES ═══════════════════════════
class ResumenDashboard {
  final int citasHoy;
  final int pendientesHoy;
  final int totalClientas;
  final double ingresosMes;
  final int atendidasMes;
  final List<double> ingresos7Dias; // de hace 6 días hasta hoy
  final List<MapEntry<String, int>> topServicios;

  const ResumenDashboard({
    required this.citasHoy,
    required this.pendientesHoy,
    required this.totalClientas,
    required this.ingresosMes,
    required this.atendidasMes,
    required this.ingresos7Dias,
    required this.topServicios,
  });
}

class ReporteRepository {
  Future<ResumenDashboard> resumen() async {
    final db = await _helper.database;
    final hoy = DateTime.now();
    final hoyStr = Formato.fechaBD(hoy);
    final inicioMes = Formato.fechaBD(DateTime(hoy.year, hoy.month, 1));
    final hace6 = DateTime(
      hoy.year,
      hoy.month,
      hoy.day,
    ).subtract(const Duration(days: 6));

    final r1 = (await db.rawQuery(
      '''
      SELECT IFNULL(SUM(CASE WHEN estado != 'Cancelada' THEN 1 ELSE 0 END), 0) AS citas,
             IFNULL(SUM(CASE WHEN estado = 'Pendiente' THEN 1 ELSE 0 END), 0)  AS pendientes
      FROM citas WHERE fecha = ?''',
      [hoyStr],
    )).first;

    final r2 = (await db.rawQuery(
      '''
      SELECT IFNULL(SUM(precio), 0) AS ingresos, COUNT(*) AS atendidas
      FROM citas WHERE estado = 'Atendida' AND fecha BETWEEN ? AND ?''',
      [inicioMes, hoyStr],
    )).first;

    final clientas =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM clientas'),
        ) ??
        0;

    final porDia = await db.rawQuery(
      '''
      SELECT fecha, SUM(precio) AS total FROM citas
      WHERE estado = 'Atendida' AND fecha BETWEEN ? AND ?
      GROUP BY fecha''',
      [Formato.fechaBD(hace6), hoyStr],
    );
    final mapa = {
      for (final f in porDia)
        f['fecha'] as String: (f['total'] as num).toDouble(),
    };
    final serie = List.generate(
      7,
      (i) => mapa[Formato.fechaBD(hace6.add(Duration(days: i)))] ?? 0.0,
    );

    final top = await db.rawQuery('''
      SELECT s.nombre, COUNT(c.id) AS n
      FROM citas c JOIN servicios s ON s.id = c.servicio_id
      WHERE c.estado != 'Cancelada'
      GROUP BY s.id ORDER BY n DESC LIMIT 4''');

    return ResumenDashboard(
      citasHoy: r1['citas'] as int,
      pendientesHoy: r1['pendientes'] as int,
      totalClientas: clientas,
      ingresosMes: (r2['ingresos'] as num).toDouble(),
      atendidasMes: r2['atendidas'] as int,
      ingresos7Dias: serie,
      topServicios: [
        for (final t in top) MapEntry(t['nombre'] as String, t['n'] as int),
      ],
    );
  }
}

// ═══════════════════════════ AJUSTES ═══════════════════════════
class AjustesRepository {
  Future<String?> leer(String clave) async {
    final r = await (await _helper.database).query(
      'ajustes',
      where: 'clave = ?',
      whereArgs: [clave],
      limit: 1,
    );
    return r.isEmpty ? null : r.first['valor'] as String;
  }

  /// INSERT OR REPLACE: crea o actualiza el valor.
  Future<void> guardar(String clave, String valor) async {
    await (await _helper.database).insert('ajustes', {
      'clave': clave,
      'valor': valor,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    _helper.notificar();
  }
}

final clientasRepo = ClientaRepository();
final serviciosRepo = ServicioRepository();
final citasRepo = CitaRepository();
final reportesRepo = ReporteRepository();
final ajustesRepo = AjustesRepository();
