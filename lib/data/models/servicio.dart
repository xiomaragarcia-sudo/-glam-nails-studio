/// Tabla "servicios": catálogo de servicios que ofrece el salón.
class Servicio {
  final int? id;
  final String nombre;
  final String descripcion;
  final double precio;
  final int duracion; // en minutos
  final int color; // valor ARGB
  final int icono; // índice de kIconosServicio
  final bool activo;

  final int vecesSolicitado; // calculado con COUNT

  const Servicio({
    this.id,
    required this.nombre,
    this.descripcion = '',
    required this.precio,
    required this.duracion,
    required this.color,
    this.icono = 0,
    this.activo = true,
    this.vecesSolicitado = 0,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'nombre': nombre,
    'descripcion': descripcion,
    'precio': precio,
    'duracion': duracion,
    'color': color,
    'icono': icono,
    'activo': activo ? 1 : 0,
  };

  factory Servicio.fromMap(Map<String, dynamic> m) => Servicio(
    id: m['id'] as int?,
    nombre: m['nombre'] as String,
    descripcion: (m['descripcion'] as String?) ?? '',
    precio: (m['precio'] as num).toDouble(),
    duracion: m['duracion'] as int,
    color: m['color'] as int,
    icono: (m['icono'] as int?) ?? 0,
    activo: (m['activo'] as int? ?? 1) == 1,
    vecesSolicitado: (m['veces'] as int?) ?? 0,
  );
}
