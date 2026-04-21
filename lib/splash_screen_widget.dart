import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'dart:math';

class SplashScreenWidget extends StatefulWidget {
  const SplashScreenWidget({super.key});

  @override
  State<SplashScreenWidget> createState() => _SplashScreenWidgetState();
}

class _SplashScreenWidgetState extends State<SplashScreenWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _masterController;

  // Animations principales
  late Animation<double> _logoScale;
  late Animation<double> _logoRotation;
  late Animation<Color?> _bgColor;
  late Animation<double> _contentOpacity;
  late Animation<double> _titleScale;
  late Animation<double> _subtitleDelay;

  // État de l'app
  double _loadingProgress = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Duration matches simulated loading: 25 steps * 800ms + 5000ms = 25000ms
    _masterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 25000),
    );

    _setupAnimations();
    _simulateAssetLoading();
    _masterController.forward();
  }

  void _setupAnimations() {
    // Animation du logo (élastic + rebond)
    _logoScale = TweenSequence<double>(
      <TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 0.6, end: 1.2)
              .chain(CurveTween(curve: Curves.elasticOut)),
          weight: 60.0,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 1.2, end: 1.0)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 40.0,
        ),
      ],
    ).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOutQuad),
      ),
    );

    // Rotation subtile du logo
    _logoRotation = TweenSequence<double>(
      <TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 0.0, end: 0.1)
              .chain(CurveTween(curve: Curves.easeInOut)),
          weight: 50.0,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 0.1, end: 0.0)
              .chain(CurveTween(curve: Curves.easeInOut)),
          weight: 50.0,
        ),
      ],
    ).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.0, 0.8, curve: Curves.easeInOutSine),
      ),
    );

    // Transition de couleur de fond
    _bgColor = ColorTween(
      begin: const Color(0xFF0A0E3F),
      end: const Color(0xFF020617),
    ).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.0, 0.8, curve: Curves.easeInOutCubic),
      ),
    );

    // Opacité du contenu principal
    _contentOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.2, 0.6, curve: Curves.easeInOut),
      ),
    );

    // Animation du titre (effet "pop")
    _titleScale = TweenSequence<double>(
      <TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 0.8, end: 1.05)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 50.0,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 1.05, end: 1.0)
              .chain(CurveTween(curve: Curves.easeIn)),
          weight: 50.0,
        ),
      ],
    ).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.3, 0.7, curve: Curves.easeOut),
      ),
    );

    // Délai pour le sous-titre
    _subtitleDelay = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.5, 0.9, curve: Curves.easeIn),
      ),
    );
  }

  void _simulateAssetLoading() async {
    const totalSteps = 25;
    for (var i = 0; i <= totalSteps; i++) {
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      setState(() {
        _loadingProgress = i / totalSteps;
      });

      if (i == totalSteps) {
        await Future.delayed(const Duration(milliseconds: 5000));
        if (!mounted) return;
        _navigateToHome();
      }
    }
  }

  void _navigateToHome() {
    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  void dispose() {
    _masterController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return AnimatedBuilder(
      animation: _masterController,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: _bgColor.value,
          body: Stack(
            children: [
              // Arrière-plan dynamique
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.topRight,
                      radius: 1.5,
                      colors: [
                        _bgColor.value!.withOpacity(0.9),
                        _bgColor.value!,
                      ],
                      stops: const [0.1, 1.0],
                    ),
                  ),
                  child: CustomPaint(
                    painter: _ParticlePainter(
                      progress: _masterController.value,
                    ),
                  ),
                ),
              ),

              // Contenu principal
              Center(
                child: Opacity(
                  opacity: _contentOpacity.value,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo avec animations
                      Transform.scale(
                        scale: _logoScale.value,
                        child: Transform.rotate(
                          angle: _logoRotation.value,
                          child: Container(
                            width: size.width * 0.35,
                            height: size.width * 0.35,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.blueAccent
                                      .withOpacity(0.3 * _contentOpacity.value),
                                  blurRadius: 30,
                                  spreadRadius: 5,
                                ),
                              ],
                              gradient: RadialGradient(
                                colors: [
                                  Colors.white.withOpacity(
                                      0.15 * _contentOpacity.value),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                'images/hgrlogos.jpg',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),

                      // Titre avec animation
                      Transform.scale(
                        scale: _titleScale.value,
                        child: Text(
                          "HGR CONSULT",
                          style: GoogleFonts.montserrat(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 2.5,
                            height: 1.4,
                            shadows: [
                              Shadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Sous-titre avec délai
                      Opacity(
                        opacity: _subtitleDelay.value,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            "Solutions Digitales pour l'Excellence Médicale",
                            style: GoogleFonts.montserrat(
                              fontSize: 14,
                              fontWeight: FontWeight.w300,
                              color: Colors.white.withOpacity(0.8),
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Barre de progression et footer
              Positioned(
                bottom: 60,
                left: 0,
                right: 0,
                child: Column(
                  children: [
                    // Barre de progression
                    Container(
                      width: size.width * 0.6,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: Colors.white.withOpacity(0.1),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: size.width * 0.6 * _loadingProgress,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF00E0FF),
                                Color(0xFF0075FF),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),
                    Text(
                      "Chargement ${(_loadingProgress * 100).toStringAsFixed(0)}%",
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.6),
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 40),
                    Opacity(
                      opacity: _subtitleDelay.value,
                      child: Text(
                        "© ${DateTime.now().year} HGR Consult | Version ${_getAppVersion()}",
                        style: GoogleFonts.montserrat(
                          fontSize: 10,
                          color: Colors.white.withOpacity(0.4),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _getAppVersion() {
    return "1.0.0"; // Remplacer par la logique de version réelle
  }
}

class _ParticlePainter extends CustomPainter {
  final double progress;

  const _ParticlePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.03)
      ..style = PaintingStyle.fill;

    final random = Random(progress * 1000 ~/ 1);
    const particleCount = 30;

    for (var i = 0; i < particleCount; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = random.nextDouble() * 2 + 1;
      final opacity = random.nextDouble() * 0.1;

      canvas.drawCircle(
        Offset(x, y),
        radius,
        paint..color = Colors.white.withOpacity(opacity),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
