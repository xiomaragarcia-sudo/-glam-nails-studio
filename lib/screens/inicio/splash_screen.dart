import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/repositories.dart';
import '../shell.dart';
import 'onboarding_screen.dart';

/// Logo de la marca: monograma dentro de un anillo dorado.
class LogoGlam extends StatelessWidget {
  const LogoGlam({super.key, this.tamano = 112, this.claro = true});
  final double tamano;
  final bool claro;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: claro
            ? Colors.white.withValues(alpha: 0.08)
            : AppColors.primarySoft,
        border: Border.all(color: AppColors.gold, width: tamano * 0.025),
      ),
      alignment: Alignment.center,
      child: Text(
        'G',
        style: TextStyle(
          fontFamily: 'Playfair',
          fontVariations: const [FontVariation('wght', 600)],
          fontSize: tamano * 0.5,
          height: 1.1,
          color: claro ? Colors.white : AppColors.primary,
        ),
      ),
    );
  }
}

/// Pantalla de inicio: muestra la marca mientras se abre la base de datos.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();
  late final Animation<double> _escala = CurvedAnimation(
    parent: _anim,
    curve: const Interval(0, 0.6, curve: Curves.easeOutBack),
  );
  late final Animation<double> _texto = CurvedAnimation(
    parent: _anim,
    curve: const Interval(0.35, 1, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    // Abre (o crea) la base de datos y lee si ya se vio la bienvenida.
    final results = await Future.wait([
      ajustesRepo.leer('onboarding_visto'),
      Future.delayed(const Duration(milliseconds: 2600)),
    ]);
    if (!mounted) return;
    final visto = results[0] == '1';
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) =>
            visto ? const Shell() : const OnboardingScreen(),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          SystemUiOverlayStyle.light, // iconos de la barra de estado en blanco
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.gradiente),
          child: Stack(
            children: [
              // Círculos decorativos de fondo
              Positioned(top: -80, right: -60, child: _circulo(240, 0.06)),
              Positioned(bottom: -120, left: -80, child: _circulo(320, 0.05)),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScaleTransition(scale: _escala, child: const LogoGlam()),
                    const SizedBox(height: 28),
                    FadeTransition(
                      opacity: _texto,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 0.3),
                          end: Offset.zero,
                        ).animate(_texto),
                        child: const Column(
                          children: [
                            Text(
                              'Glam Nails',
                              style: TextStyle(
                                fontFamily: 'Playfair',
                                fontVariations: [FontVariation('wght', 600)],
                                fontSize: 40,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'S T U D I O',
                              style: TextStyle(
                                fontSize: 13,
                                letterSpacing: 3,
                                color: AppColors.gold,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 56,
                child: FadeTransition(
                  opacity: _texto,
                  child: Column(
                    children: [
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.gold,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Gestión de citas para tu salón',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'v2.0 · Datos guardados en tu dispositivo',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circulo(double t, double alfa) => Container(
    width: t,
    height: t,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alfa),
    ),
  );
}
