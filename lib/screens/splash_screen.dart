import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/theme.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import 'terminos_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToHome();
  }

  Future<void> _navigateToHome() async {
    // Permite que la animación se aprecie adecuadamente (4.5 segundos)
    await Future.delayed(const Duration(milliseconds: 4500));
    if (!mounted) return;

    bool onboardingCompletado = false;
    bool terminosAceptados = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      onboardingCompletado = prefs.getBool('onboarding_completado') ?? false;
      terminosAceptados = prefs.getBool('terminos_aceptados') ?? false;
    } catch (e) {
      debugPrint('Error leyendo flags de inicio: $e');
    }

    if (!mounted) return;

    final Widget targetScreen;
    if (!onboardingCompletado) {
      targetScreen = const OnboardingScreen();
    } else if (!terminosAceptados) {
      targetScreen = const TerminosScreen(soloLectura: false);
    } else {
      targetScreen = const DashboardScreen();
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => targetScreen,
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              // Animación Lottie de splash
              SizedBox(
                width: 220,
                height: 220,
                child: Lottie.asset(
                  'lib/screens/assets/animations/splash.json',
                  fit: BoxFit.contain,
                  repeat: true,
                ),
              ),
              const SizedBox(height: 24),
              // Título y branding visible
              const Text(
                'Gluco Control',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tu compañero diario de salud y bienestar',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              const Padding(
                padding: EdgeInsets.only(bottom: 24.0),
                child: Text(
                  'por Base Digital',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
