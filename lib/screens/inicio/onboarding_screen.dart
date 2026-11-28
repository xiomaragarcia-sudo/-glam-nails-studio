import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/repositories.dart';
import '../shell.dart';

/// Bienvenida de 3 pasos que solo se muestra la primera vez.
/// En el último paso se guarda el nombre de la usuaria en la tabla "ajustes".
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Paso {
  final IconData icono;
  final IconData icono2;
  final String titulo;
  final String texto;
  const _Paso(this.icono, this.icono2, this.titulo, this.texto);
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pager = PageController();
  final _nombreCtrl = TextEditingController();
  int _pagina = 0;

  static const _pasos = [
    _Paso(
      Icons.calendar_month_rounded,
      Icons.schedule_rounded,
      'Organiza tu agenda',
      'Registra cada cita con su servicio, horario y precio. La app evita que dos citas se crucen.',
    ),
    _Paso(
      Icons.people_alt_rounded,
      Icons.favorite_rounded,
      'Conoce a tus clientas',
      'Guarda sus datos y preferencias, y revisa su historial de visitas y cuánto han invertido.',
    ),
    _Paso(
      Icons.insights_rounded,
      Icons.payments_rounded,
      'Controla tus ingresos',
      'Visualiza tus ingresos de la semana y los servicios más solicitados. Todo sin internet.',
    ),
  ];

  bool get _ultima => _pagina == _pasos.length;

  Future<void> _terminar() async {
    final nombre = _nombreCtrl.text.trim();
    if (nombre.isNotEmpty) await ajustesRepo.guardar('nombre_usuaria', nombre);
    await ajustesRepo.guardar('onboarding_visto', '1');
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const Shell()));
  }

  void _siguiente() {
    if (_ultima) {
      _terminar();
    } else {
      _pager.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _pager.dispose();
    _nombreCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: AnimatedOpacity(
                  opacity: _ultima ? 0 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: TextButton(
                    onPressed: _ultima
                        ? null
                        : () => _pager.animateToPage(
                            _pasos.length,
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOut,
                          ),
                    child: const Text(
                      'Omitir',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pager,
                  onPageChanged: (p) => setState(() => _pagina = p),
                  children: [
                    for (final p in _pasos) _PaginaPaso(paso: p),
                    _PaginaNombre(controller: _nombreCtrl, onListo: _terminar),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 8, 28, 28),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_pasos.length + 1, (i) {
                        final activo = i == _pagina;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: activo ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: activo
                                ? AppColors.primary
                                : AppColors.border,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 28),
                    FilledButton(
                      onPressed: _siguiente,
                      child: Text(_ultima ? 'Comenzar' : 'Siguiente'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaginaPaso extends StatelessWidget {
  const _PaginaPaso({required this.paso});
  final _Paso paso;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 260,
            height: 260,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 240,
                  height: 240,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    gradient: AppColors.gradiente,
                    borderRadius: BorderRadius.circular(44),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 30,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Icon(paso.icono, color: Colors.white, size: 68),
                ),
                Positioned(
                  right: 18,
                  top: 36,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Icon(paso.icono2, color: AppColors.gold, size: 26),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          Text(
            paso.titulo,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 14),
          Text(
            paso.texto,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 14.5,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaginaNombre extends StatelessWidget {
  const _PaginaNombre({required this.controller, required this.onListo});
  final TextEditingController controller;
  final VoidCallback onListo;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          const SizedBox(height: 40),
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: AppColors.gradiente,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.gold, width: 3),
            ),
            child: const Icon(
              Icons.waving_hand_rounded,
              color: Colors.white,
              size: 52,
            ),
          ),
          const SizedBox(height: 36),
          Text('¡Empecemos!', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          const Text(
            '¿Cómo te llamas? Lo usaremos para saludarte en tu panel.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 14.5,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 28),
          TextField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onListo(),
            decoration: const InputDecoration(
              labelText: 'Tu nombre',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
