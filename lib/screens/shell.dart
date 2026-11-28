import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'agenda/agenda_screen.dart';
import 'clientas/clientas_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'servicios/servicios_screen.dart';

/// Pestaña seleccionada (permite cambiar de pestaña desde otras pantallas).
final tabActual = ValueNotifier<int>(0);

/// Estructura principal con barra de navegación inferior.
class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: tabActual,
      builder: (context, tab, _) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark, // iconos oscuros sobre fondo claro
        child: Scaffold(
          body: IndexedStack(
            index: tab,
            children: const [
              DashboardScreen(),
              AgendaScreen(),
              ClientasScreen(),
              ServiciosScreen(),
            ],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFEDE4E7))),
            ),
            child: NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (i) {
                FocusManager.instance.primaryFocus?.unfocus();
                tabActual.value = i;
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.space_dashboard_outlined),
                  selectedIcon: Icon(Icons.space_dashboard_rounded),
                  label: 'Inicio',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month_rounded),
                  label: 'Agenda',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_alt_outlined),
                  selectedIcon: Icon(Icons.people_alt_rounded),
                  label: 'Clientas',
                ),
                NavigationDestination(
                  icon: Icon(Icons.spa_outlined),
                  selectedIcon: Icon(Icons.spa_rounded),
                  label: 'Servicios',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
