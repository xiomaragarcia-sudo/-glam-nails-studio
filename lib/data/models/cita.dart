/// Tabla "citas": relaciona una clienta con un servicio en una fecha y hora.
class Cita {
  final int? id;
  final int clientaId;
  final int servicioId;
  final String fecha; // yyyy-MM-dd
  final String hora; // HH:mm
  final int duracion; // minutos (copiado del servicio al momento de agendar)
  final double precio; // precio cobrado (puede diferir del precio del catálogo)
  final String estado; // Pendiente | Atendida | Cancelada
  final String notas;

  // Datos obtenidos con JOIN (solo lectura)
  final String clientaNombre;
  final String clientaTelefono;
  final String servicioNombre;
  final int servicioColor;
  final int servicioIcono;

  const Cita({
    this.id,
    required this.clientaId,
    required this.servicioId,
    required this.fecha,
    required this.hora,
    required this.duracion,
    required this.precio,
    this.estado = 'Pendiente',
    this.notas = '',
    this.clientaNombre = '',
    this.clientaTelefono = '',
    this.servicioNombre = '',
    this.servicioColor = 0xFFE07A9B,
    this.servicioIcono = 0,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'clienta_id': clientaId,
    'servicio_id': servicioId,
    'fecha': fecha,
    'hora': hora,
    'duracion': duracion,
    'precio': precio,
    'estado': estado,
    'notas': notas,
  };

  factory Cita.fromMap(Map<String, dynamic> m) => Cita(
    id: m['id'] as int?,
    clientaId: m['clienta_id'] as int,
    servicioId: m['servicio_id'] as int,
    fecha: m['fecha'] as String,
    hora: m['hora'] as String,
    duracion: m['duracion'] as int,
    precio: (m['precio'] as num).toDouble(),
    estado: m['estado'] as String,
    notas: (m['notas'] as String?) ?? '',
    clientaNombre: (m['clienta_nombre'] as String?) ?? '',
    clientaTelefono: (m['clienta_telefono'] as String?) ?? '',
    servicioNombre: (m['servicio_nombre'] as String?) ?? '',
    servicioColor: (m['servicio_color'] as int?) ?? 0xFFE07A9B,
    servicioIcono: (m['servicio_icono'] as int?) ?? 0,
  );

  Cita copyWith({String? estado}) => Cita(
    id: id,
    clientaId: clientaId,
    servicioId: servicioId,
    fecha: fecha,
    hora: hora,
    duracion: duracion,
    precio: precio,
    estado: estado ?? this.estado,
    notas: notas,
    clientaNombre: clientaNombre,
    clientaTelefono: clientaTelefono,
    servicioNombre: servicioNombre,
    servicioColor: servicioColor,
    servicioIcono: servicioIcono,
  );
}

const kEstados = ['Pendiente', 'Atendida', 'Cancelada'];
