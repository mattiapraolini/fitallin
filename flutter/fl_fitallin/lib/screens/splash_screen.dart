import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';
import 'package:google_fonts/google_fonts.dart';


class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  static const routeName = '/splash';

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    );
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) _goNext();
    });
  }

  Future<void> _goNext() async {
    final prefs = await SharedPreferences.getInstance();
    final bool hasCompletedOnboarding = prefs.getBool('hasCompletedOnboarding') ?? false;
    if (!mounted) return;

    Navigator.pushReplacementNamed(
      context,
      hasCompletedOnboarding ? HomeScreen.routeName : OnboardingScreen.routeName,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(seconds: 4),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2A2925), Color(0xFF3C3C5C)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            // Contenuto principale centrato
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: Tween<double>(begin: 0.8, end: 1.1).animate(
                        CurvedAnimation(parent: _controller, curve: Curves.elasticOut)),
                    child: FadeTransition(
                      opacity: _fadeIn,
                      child: Image.asset(
                        'assets/images/logos/splash_logo.png',
                        width: 260,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FadeTransition(
                    opacity: _fadeIn,
                    child: Text(
                      'Dati, Dedizione, Risultati.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: Colors.yellowAccent,
                        fontSize: 18, // leggermente più grande
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.yellowAccent),
                    ),
                  ),
                ],
              ),
            ),
            // Testo in basso a sinistra
            Positioned(
              bottom: 36 + MediaQuery.of(context).padding.bottom, // calcola distanza dal fondo in base allo schermo disponibile
              left: 16,   // distanza dal lato sinistro
              child: FadeTransition(
                opacity: _fadeIn,
                child: Text(
                  'Il tuo percorso completo per il benessere...',
                  style: GoogleFonts.greatVibes(
                    color: Colors.yellowAccent,
                    fontSize: 24,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//PROTOTIPO iniziale
/*class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static const routeName = '/splash';

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();

    _goNext();
  }

  Future<void> _goNext() async {
    await Future.delayed(const Duration(seconds: 3));

    final prefs = await SharedPreferences.getInstance();
    final bool hasCompletedOnboarding =
        prefs.getBool('hasCompletedOnboarding') ?? false;

    if (!mounted) return;

    Navigator.pushReplacementNamed(
      context,
      hasCompletedOnboarding
          ? HomeScreen.routeName
          : OnboardingScreen.routeName,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: FadeTransition(
        opacity: _fadeIn,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/logos/splash_logo.png',
                width: 260,
              ),
              const SizedBox(height: 16),
              const Text(
                'Dati, Dedizione, Risultati.\nIl tuo percorso completo per il benessere.',
                style: TextStyle(
                  color: Color(0xFFFFF313),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 30),
              const CircularProgressIndicator(color: Color(0xFFFFF313)),
            ],
          ),
        ),
      ),
    );
  }
}*/

