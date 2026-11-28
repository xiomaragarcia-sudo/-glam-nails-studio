/// Tabla "clientas": datos de contacto de cada clienta del salón.
class Clienta {
  final int? id;
  final String nombre;
  final String telefono;
  final String notas; // preferencias, alergias, etc.
  final String creadoEn;

  // Campos calculados con JOIN / agregados (no se guardan en la tabla)
  final int visitas;
  final double totalGastado;
  final String? ultimaVisita;

  const Clienta({
    this.id,
    required this.nombre,
    required this.telefono,
    this.notas = '',
    required this.creadoEn,
    this.visitas = 0,
    this.totalGastado = 0,
    this.ultimaVisita,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'nombre': nombre,
    'telefono': telefono,
    'notas': notas,
    'creado_en': creadoEn,
  };

  factory Clienta.fromMap(Map<String, dynamic> m) => Clienta(
    id: m['id'] as int?,
    nombre: m['nombre'] as String,
    telefono: m['telefono'] as String,
    notas: (m['notas'] as String?) ?? '',
    creadoEn: m['creado_en'] as String,
    visitas: (m['visitas'] as int?) ?? 0,
    totalGastado: ((m['total_gastado'] as num?) ?? 0).toDouble(),
    ultimaVisita: m['ultima_visita'] as String?,
  );
}
