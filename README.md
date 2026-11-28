# 💅 Glam Nails Studio

Aplicación móvil en **Flutter** para gestionar las **citas, clientas y servicios** de un salón de uñas.
Todos los datos se guardan en una **base de datos local SQLite** (sin APIs ni internet).

> Laboratorio 13–14 · Aplicaciones Móviles Multiplataforma · TECSUP
> Autora: **Xiomara García Silva** · Docente: Hugo Felipe Torrico

<p align="center">
  <img src="docs/capturas/01_splash.png" width="200">
  <img src="docs/capturas/15_dashboard.png" width="200">
  <img src="docs/capturas/17_agenda_hoy.png" width="200">
</p>
<p align="center">
  <img src="docs/capturas/22_cita_formulario_lleno.png" width="200">
  <img src="docs/capturas/33_clienta_perfil.png" width="200">
  <img src="docs/capturas/07_servicios.png" width="200">
</p>

## Funcionalidades

| Módulo | Create | Read | Update | Delete |
|---|---|---|---|---|
| **Servicios** | Nuevo servicio (precio, duración, color, icono) | Catálogo con número de citas | Editar, activar/desactivar | Bloqueado si tiene citas (`RESTRICT`) |
| **Clientas** | Registro con validaciones y celular único | Lista con búsqueda, perfil e historial | Editar datos y preferencias | Elimina también sus citas (`CASCADE`) |
| **Citas** | Agendar validando cruce de horarios | Agenda semanal, línea de tiempo, filtros | Editar cita o cambiar estado | Con confirmación |
| **Ajustes** | Nombre de la usuaria | Estado de la bienvenida | `INSERT OR REPLACE` | Restablecer datos (transacción) |

Además: pantalla de inicio animada, bienvenida (onboarding), panel con ingresos del mes, gráfico de los últimos 7 días y ranking de servicios.

## Base de datos (SQLite)

```
clientas (1) ──< citas >── (1) servicios          ajustes (clave, valor)
            ON DELETE CASCADE   ON DELETE RESTRICT
```

- Llaves foráneas activadas con `PRAGMA foreign_keys = ON`
- Restricciones `UNIQUE` y `CHECK`, índice por fecha y hora
- Migración de la versión 1 a la 2 (`onUpgrade`) y datos iniciales con `batch`
- Consultas con `JOIN`, `GROUP BY` y funciones de agregación

## Tecnologías

Flutter 3.50 · Dart 3.14 · sqflite · path · intl · fl_chart · Material 3 · fuentes Poppins y Playfair Display (incluidas en la app)

## Estructura

```
lib/
├── core/        tema visual y formatos (soles, fechas, horas)
├── data/        DatabaseHelper, repositorios CRUD y modelos
├── screens/     inicio, dashboard, agenda, clientas, servicios
└── widgets/     componentes reutilizables
```

## Cómo ejecutar

Requiere Flutter y un emulador Android o un celular con depuración USB (no funciona en navegador web).

```bash
flutter pub get
flutter run
flutter test   # 7 pruebas unitarias
```
