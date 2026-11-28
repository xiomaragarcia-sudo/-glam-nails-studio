import 'package:intl/intl.dart';

/// Funciones de formato reutilizables (moneda, fechas y horas en español).
abstract class Formato {
  static final _soles = NumberFormat(
    '#,##0.00',
    'en_US',
  ); // formato peruano: S/ 1,250.00
  static final _bd = DateFormat('yyyy-MM-dd');

  static String soles(num valor) => 'S/ ${_soles.format(valor)}';

  /// Fecha en formato de base de datos (yyyy-MM-dd).
  static String fechaBD(DateTime d) => _bd.format(d);
  static DateTime desdeBD(String s) => DateTime.parse(s);

  static String fechaCorta(DateTime d) =>
      DateFormat('dd/MM/yyyy', 'es').format(d);
  static String fechaLarga(DateTime d) =>
      _capitalizar(DateFormat("EEEE d 'de' MMMM", 'es').format(d));
  static String mesAnio(DateTime d) =>
      _capitalizar(DateFormat('MMMM yyyy', 'es').format(d));
  static String mes(DateTime d) => DateFormat('MMMM', 'es').format(d);
  static String diaSemanaCorto(DateTime d) =>
      _capitalizar(DateFormat('EEE', 'es').format(d).replaceAll('.', ''));

  static String hora(int minutosDelDia) {
    final h = minutosDelDia ~/ 60, m = minutosDelDia % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  static int aMinutos(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  static String duracion(int minutos) {
    if (minutos < 60) return '$minutos min';
    final h = minutos ~/ 60, m = minutos % 60;
    return m == 0 ? '$h h' : '$h h $m min';
  }

  static String iniciales(String nombre) {
    final partes = nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes[0][0] + partes[1][0]).toUpperCase();
  }

  static String saludo(DateTime ahora) {
    if (ahora.hour < 12) return 'Buenos días';
    if (ahora.hour < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  static String _capitalizar(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
