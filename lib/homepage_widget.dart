import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hgr_consult/login.dart';
import 'package:hgr_consult/register.dart';
import 'package:page_transition/page_transition.dart';
import 'dart:math' as math;

class HomepageWidget extends StatefulWidget {
  const HomepageWidget({super.key});

  @override
  State<HomepageWidget> createState() => _HomepageWidgetState();
}

class _HomepageWidgetState extends State<HomepageWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _masterController;

  // Animations principales
  late Animation<double> _logoScale;
  late Animation<double> _logoRotation;
  late Animation<Color?> _bgGradientColor;
  late Animation<double> _contentOpacity;
  late Animation<double> _buttonSlideY;
  late Animation<double> _buttonOpacity;
  late Animation<double> _particleOpacity;

  // États
  double _interactionProgress = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _masterController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _setupAnimations();
    _masterController.forward();
  }

  void _setupAnimations() {
    // Logo scale avec effet élastique
    _logoScale = TweenSequence<double>(
      <TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 0.7, end: 1.1)
              .chain(CurveTween(curve: Curves.elasticOut)),
          weight: 60.0,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 1.1, end: 1.0),
          weight: 40.0,
        ),
      ],
    ).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutQuad),
      ),
    );

    // Rotation subtile du logo
    _logoRotation = TweenSequence<double>(
      <TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: -0.15, end: 0.15),
          weight: 50.0,
        ),
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: 0.15, end: -0.15),
          weight: 50.0,
        ),
      ],
    ).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.0, 1.0, curve: Curves.easeInOutSine),
      ),
    );

    // Transition de couleur de fond
    _bgGradientColor = ColorTween(
      begin: const Color(0xFF002D72),
      end: const Color(0xFF0055A4),
    ).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.0, 0.8, curve: Curves.easeInOutCubic),
      ),
    );

    // Opacité du contenu
    _contentOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.2, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    // Animation des boutons (entrée par le bas)
    _buttonSlideY = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.5, 0.9, curve: Curves.easeOutBack),
      ),
    );

    // Opacité des boutons
    _buttonOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.6, 1.0, curve: Curves.easeIn),
      ),
    );

    // Particules décoratives
    _particleOpacity = Tween<double>(begin: 0.0, end: 0.15).animate(
      CurvedAnimation(
        parent: _masterController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeIn),
      ),
    );
  }

  void _onButtonInteraction(bool isHovering) {
    setState(() {
      _interactionProgress = isHovering ? 1.0 : 0.0;
    });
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
          body: Stack(
            children: [
              // Arrière-plan animé
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.topRight,
                      radius: 1.8,
                      colors: [
                        _bgGradientColor.value!,
                        _bgGradientColor.value!.withOpacity(0.9),
                      ],
                      stops: const [0.1, 1.0],
                    ),
                  ),
                  child: CustomPaint(
                    painter: _ParticlePainter(
                      progress: _masterController.value,
                      opacity: _particleOpacity.value,
                    ),
                  ),
                ),
              ),

              // Contenu principal
              SafeArea(
                child: Opacity(
                  opacity: _contentOpacity.value,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo avec animations
                      Hero(
                        tag: 'main_logo',
                        child: AnimatedBuilder(
                          animation: _masterController,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _logoScale.value,
                              child: Transform.rotate(
                                angle: _logoRotation.value,
                                child: Container(
                                  width: 200,
                                  height: 200,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.8),
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.25),
                                        blurRadius: 30,
                                        spreadRadius: 5,
                                      ),
                                    ],
                                    gradient: RadialGradient(
                                      colors: [
                                        Colors.white.withOpacity(0.15),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                  // Remplacez la barre de progression dans le logo par un indicateur circulaire avec pourcentage
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      ClipOval(
                                        child: Image.asset(
                                          'images/hgrlogos.jpg',
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      if (_interactionProgress > 0)
                                        Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            CircularProgressIndicator(
                                              value: _interactionProgress,
                                              strokeWidth: 4,
                                              color:
                                                  Colors.white.withOpacity(0.8),
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              '${(_interactionProgress * 100).toInt()}%', // Affiche le pourcentage
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withOpacity(0.8),
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 50),

                      // Boutons animés
                      Transform.translate(
                        offset: Offset(0, _buttonSlideY.value),
                        child: Opacity(
                          opacity: _buttonOpacity.value,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40),
                            child: Column(
                              children: [
                                // Bouton Se Connecter
                                _AnimatedButton(
                                  label: "Se connecter",
                                  backgroundColor: Colors.white,
                                  textColor: const Color(0xFF0066CC),
                                  icon: Icons.login_rounded,
                                  onPressed: () =>
                                      _navigateTo(const LoginPage()),
                                  onHover: (hovering) =>
                                      _onButtonInteraction(hovering),
                                ),

                                const SizedBox(height: 20),

                                // Bouton Créer un compte
                                _AnimatedButton(
                                  label: "Créer un compte",
                                  backgroundColor: Colors.transparent,
                                  textColor: Colors.white,
                                  borderColor: Colors.white,
                                  icon: Icons.person_add_alt_1_rounded,
                                  onPressed: () =>
                                      _navigateTo(const Register()),
                                  onHover: (hovering) =>
                                      _onButtonInteraction(hovering),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Footer
              Positioned(
                bottom: 30,
                left: 0,
                right: 0,
                child: Opacity(
                  opacity: _contentOpacity.value,
                  child: Column(
                    children: [
                      Text(
                        "HGR Consult - Excellence Médicale Digitale",
                        style: GoogleFonts.montserrat(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.7),
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "© ${DateTime.now().year} Tous droits réservés",
                        style: GoogleFonts.montserrat(
                          fontSize: 10,
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _navigateTo(Widget page) {
    Navigator.push(
      context,
      PageTransition(
        type: PageTransitionType.fade,
        duration: const Duration(milliseconds: 800),
        child: page,
      ),
    );
  }
}

class _AnimatedButton extends StatefulWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final IconData icon;
  final VoidCallback onPressed;
  final Function(bool) onHover;

  const _AnimatedButton({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
    required this.icon,
    required this.onPressed,
    required this.onHover,
  });

  @override
  State<_AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<_AnimatedButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scale = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) {
        widget.onHover(true);
        _controller.forward();
      },
      onExit: (_) {
        widget.onHover(false);
        _controller.reverse();
      },
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scale.value,
            child: ElevatedButton(
              onPressed: widget.onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.backgroundColor,
                minimumSize: const Size(double.infinity, 60),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                  side: BorderSide(
                    color: widget.borderColor ?? Colors.transparent,
                    width: 1.5,
                  ),
                ),
                elevation: 6,
                shadowColor: Colors.black.withOpacity(0.2),
                padding: const EdgeInsets.symmetric(horizontal: 30),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    widget.icon,
                    color: widget.textColor,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    widget.label,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: widget.textColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final double progress;
  final double opacity;

  const _ParticlePainter({required this.progress, required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(opacity)
      ..style = PaintingStyle.fill;

    final random = math.Random(progress * 1000 ~/ 1);
    const particleCount = 40;

    for (var i = 0; i < particleCount; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = random.nextDouble() * 3 + 1;
      final particleOpacity = random.nextDouble() * opacity;

      canvas.drawCircle(
        Offset(x, y),
        radius,
        paint..color = Colors.white.withOpacity(particleOpacity),
      );
    }

    // Effet de vague subtile
    final wavePaint = Paint()
      ..color = Colors.white.withOpacity(opacity * 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final wavePath = Path();
    const waveHeight = 15.0;
    final waveLength = size.width / 1.5;

    wavePath.moveTo(0, size.height * 0.8);

    for (double i = 0; i <= size.width; i += 5) {
      final y = waveHeight *
              math.sin(
                  (i / waveLength * 2 * math.pi + progress * 2 * math.pi)) +
          size.height * 0.8;
      wavePath.lineTo(i, y);
    }

    canvas.drawPath(wavePath, wavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
