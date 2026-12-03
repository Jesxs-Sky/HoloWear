import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'dashboard/main_shell_screen.dart';
import 'login_screen.dart';

const String kBrandSymbolPath = 'assets/images/holowear-symbol-color-512px.png';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _emblemFade;
  late final Animation<double> _emblemScale;
  late final Animation<double> _scanLineProgress;
  late final Animation<double> _wordmarkFade;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    );

    _emblemFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );

    _emblemScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
      ),
    );

    _scanLineProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.25, 0.80, curve: Curves.easeInOut),
    );

    _wordmarkFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.45, 0.90, curve: Curves.easeOut),
    );

    _controller.forward();

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Future.delayed(const Duration(milliseconds: 220), () async {
          if (!mounted) return;
          final session = await AuthService.getSavedSession();
          if (!mounted) return;

          final Widget nextScreen = session != null
              ? MainShellScreen(user: session['user'] as Map<String, dynamic>)
              : const LoginScreen();

          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              transitionDuration: const Duration(milliseconds: 600),
              pageBuilder: (_, _, _) => nextScreen,
              transitionsBuilder: (_, animation, _, child) {
                return FadeTransition(
                  opacity: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  ),
                  child: child,
                );
              },
            ),
          );
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeTransition(
              opacity: _emblemFade,
              child: ScaleTransition(
                scale: _emblemScale,
                child: Hero(
                  tag: 'holowear-brand-emblem',
                  child: BrandEmblem(
                    scanAnimation: _scanLineProgress,
                    size: 88,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FadeTransition(
              opacity: _wordmarkFade,
              child: const Text(
                'HoloWear',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: Color(0xFF0A1628),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BrandEmblem extends StatelessWidget {
  final Animation<double>? scanAnimation;
  final double size;

  const BrandEmblem({
    super.key,
    this.scanAnimation,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 14,
      height: size + 14,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size + 14, size + 14),
            painter: _ViewfinderCornersPainter(
              color: const Color(0xFF1D4ED8).withAlpha(115),
            ),
          ),
          Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(size * 0.20),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFD6E4F5)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x120EA5E9),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    kBrandSymbolPath,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Center(
                      child: Icon(
                        Icons.view_in_ar_rounded,
                        color: Color(0xFF1D4ED8),
                        size: 28,
                      ),
                    ),
                  ),
                  if (scanAnimation != null)
                    AnimatedBuilder(
                      animation: scanAnimation!,
                      builder: (context, _) {
                        final v = scanAnimation!.value;
                        if (v <= 0.0 || v >= 1.0) {
                          return const SizedBox.shrink();
                        }
                        return Align(
                          alignment: Alignment(0, (v * 2) - 1),
                          child: Container(
                            height: 2,
                            decoration: BoxDecoration(
                              color: const Color(0xFF0EA5E9).withAlpha(190),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0EA5E9).withAlpha(90),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewfinderCornersPainter extends CustomPainter {
  final Color color;

  _ViewfinderCornersPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    const len = 8.0;
    const r = 5.0;
    final w = size.width;
    final h = size.height;

    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(len, 0),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - len, 0)
        ..lineTo(w - r, 0)
        ..quadraticBezierTo(w, 0, w, r)
        ..lineTo(w, len),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, h - len)
        ..lineTo(0, h - r)
        ..quadraticBezierTo(0, h, r, h)
        ..lineTo(len, h),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - len, h)
        ..lineTo(w - r, h)
        ..quadraticBezierTo(w, h, w, h - r)
        ..lineTo(w, h - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}