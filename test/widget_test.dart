import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:agenda_unas/core/formato.dart';
import 'package:agenda_unas/data/models/cita.dart';
import 'package:agenda_unas/data/models/clienta.dart';
import 'package:agenda_unas/data/models/servicio.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  group('Modelos (toMap / fromMap)', () {
    test('Cita conserva sus datos al ir y volver de SQLite', () {
      const cita = Cita(
        id: 7, clientaId: 1, servicioId: 2, fecha: '2026-11-28', hora: '15:30',
        duracion: 90, precio: 65, estado: 'Atendida', notas: 'Nude',
      );
      final copia = Cita.fromMap(cita.toMap());
      expect(copia.id, 7);
      expect(copia.clientaId, 1);
      expect(copia.duracion, 90);
      expect(copia.precio, 65.0);
      expect(copia.estado, 'Atendida');
    });

    test('toMap no incluye id cuando es un registro nuevo', () {
      const c = Clienta(nombre: 'Ana Torres', telefono: '987654321', creadoEn: '2026-11-28');
      expect(c.toMap().containsKey('id'), isFalse);
    });

    test('Servicio guarda "activo" como entero (SQLite no tiene booleanos)', () {
      const s = Servicio(nombre: 'Gel', precio: 60, duracion: 90, color: 0xFFE07A9B, activo: false);
      expect(s.toMap()['activo'], 0);
      expect(Servicio.fromMap({...s.toMap(), 'id': 1}).activo, isFalse);
    });
  });

  group('Formato', () {
    test('Horas y minutos', () {
      expect(Formato.aMinutos('09:30'), 570);
      expect(Formato.hora(570 + 90), '11:00');
    });

    test('Duraciones legibles', () {
      expect(Formato.duracion(45), '45 min');
      expect(Formato.duracion(60), '1 h');
      expect(Formato.duracion(90), '1 h 30 min');
    });

    test('Iniciales del nombre', () {
      expect(Formato.iniciales('Valeria Quispe'), 'VQ');
      expect(Formato.iniciales('ana'), 'A');
    });

    test('Fecha de base de datos', () {
      expect(Formato.fechaBD(DateTime(2026, 3, 5)), '2026-03-05');
    });
  });
}
