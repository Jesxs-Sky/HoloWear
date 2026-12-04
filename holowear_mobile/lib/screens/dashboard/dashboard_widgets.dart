import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final Color tintColor;
  final double borderRadius;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.borderColor = const Color(0xFFBFDBFE),
    this.tintColor = const Color(0xFFFFFFFF),
    this.borderRadius = 22,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: tintColor.withAlpha(214),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: borderColor.withAlpha(195)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x101D4ED8),
                blurRadius: 22,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class AnimatedMetricValue extends StatelessWidget {
  final double value;
  final String prefix;
  final String suffix;
  final int decimals;
  final TextStyle style;

  const AnimatedMetricValue({
    super.key,
    required this.value,
    this.prefix = '',
    this.suffix = '',
    this.decimals = 0,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        final formatted = decimals == 0
            ? animatedValue.round().toString()
            : animatedValue.toStringAsFixed(decimals);
        return Text('$prefix$formatted$suffix', style: style);
      },
    );
  }
}

class SustainabilityRing extends StatelessWidget {
  final int percent;
  final double size;

  const SustainabilityRing({
    super.key,
    required this.percent,
    this.size = 54,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: percent / 100),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(progress: progress),
            child: Center(
              child: Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF15803D),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;

  _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 5.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFDCFCE7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = const Color(0xFF16A34A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

Color threadColorFromName(String name) {
  switch (name.toLowerCase()) {
    case 'oliva':
      return const Color(0xFF4D7C0F);
    case 'ocre':
      return const Color(0xFFD97706);
    case 'rojo':
      return const Color(0xFFDC2626);
    default:
      return const Color(0xFF1D4ED8);
  }
}

class ThreadSwatchPill extends StatelessWidget {
  final String threadName;

  const ThreadSwatchPill({super.key, required this.threadName});

  @override
  Widget build(BuildContext context) {
    final swatch = threadColorFromName(threadName);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: swatch.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: swatch.withAlpha(70)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: swatch, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            'Hilo $threadName',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: swatch,
            ),
          ),
        ],
      ),
    );
  }
}

class LookbookShowcaseCard extends StatefulWidget {
  final ValueChanged<String>? onRequestSimilar;

  const LookbookShowcaseCard({super.key, this.onRequestSimilar});

  @override
  State<LookbookShowcaseCard> createState() => _LookbookShowcaseCardState();
}

class _LookbookShowcaseCardState extends State<LookbookShowcaseCard> {
  double _split = 0.52;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'LOOKBOOK · ANTES / DESPUÉS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
              const Text(
                '85% rescatado',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF16A34A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Chaqueta Denim & Lino Patchwork',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Desliza el control para comparar la prenda original con el rediseño AR.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF526077)),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 132,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final dividerX = constraints.maxWidth * _split;
                  return Stack(
                    children: [
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF1E3A8A), Color(0xFF0284C7)],
                          ),
                        ),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 18),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'DESPUÉS',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),
                            Text(
                              'Paneles Lino + AR',
                              style: TextStyle(
                                color: Color(0xFFE0F2FE),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ClipRect(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: _split,
                          child: Container(
                            width: constraints.maxWidth,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFCBD5E1), Color(0xFF94A3B8)],
                              ),
                            ),
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 18),
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.checkroom_rounded,
                                  color: Color(0xFF0A1628),
                                  size: 26,
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'ANTES',
                                  style: TextStyle(
                                    color: Color(0xFF0A1628),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1,
                                  ),
                                ),
                                Text(
                                  'Mezclilla desgastada',
                                  style: TextStyle(
                                    color: Color(0xFF1E293B),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: dividerX - 1,
                        top: 0,
                        bottom: 0,
                        child: Container(width: 2, color: Colors.white),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          Slider(
            value: _split,
            min: 0.15,
            max: 0.85,
            activeColor: const Color(0xFF1D4ED8),
            inactiveColor: const Color(0xFFD6E4F5),
            onChanged: (v) => setState(() => _split = v),
          ),
          if (widget.onRequestSimilar != null)
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton(
                onPressed: () =>
                    widget.onRequestSimilar!('Chaqueta Denim & Lino Patchwork'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1D4ED8),
                  side: const BorderSide(color: Color(0xFF93C5FD)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Pedir transformación similar en taller',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

void showDigitalPassportSheet(
  BuildContext context, {
  required String title,
  required String material,
  required int rescuedPercent,
  required int waterSavedLiters,
  required String folio,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0xFFD6E4F5)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x220A1628),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'PASAPORTE DIGITAL QR',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                    Text(
                      folio,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF526077),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A1628),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  material,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF526077),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F9FC),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFD6E4F5)),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 132,
                        height: 132,
                        child: CustomPaint(
                          painter: _QrMatrixPainter(seed: title.hashCode),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Escanea para verificar trazabilidad circular',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF526077),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFBBF7D0)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '$rescuedPercent%',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF15803D),
                              ),
                            ),
                            const Text(
                              'Tela rescatada',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF166534),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '$waterSavedLiters L',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                            const Text(
                              'Agua ahorrada',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF1E40AF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Enlace de Pasaporte $folio copiado.'),
                          backgroundColor: const Color(0xFF1D4ED8),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.share_outlined, size: 19),
                    label: const Text(
                      'Compartir Pasaporte QR',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

void showZeroWasteSheet(BuildContext context) {
  double widthCm = 18;
  double heightCm = 14;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final area = (widthCm * heightCm).round();
          final usable = widthCm >= 10 && heightCm >= 10;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: const Color(0xFFD6E4F5)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Calculadora Cero Residuos',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0A1628),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Ingresa las medidas del retazo sobrante (> 10x10 cm).',
                      style: TextStyle(fontSize: 13, color: Color(0xFF526077)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Ancho del retazo',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0A1628),
                          ),
                        ),
                        Text(
                          '${widthCm.round()} cm',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: widthCm,
                      min: 5,
                      max: 50,
                      divisions: 45,
                      activeColor: const Color(0xFF1D4ED8),
                      onChanged: (v) => setSheetState(() => widthCm = v),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Alto del retazo',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0A1628),
                          ),
                        ),
                        Text(
                          '${heightCm.round()} cm',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: heightCm,
                      min: 5,
                      max: 50,
                      divisions: 45,
                      activeColor: const Color(0xFF1D4ED8),
                      onChanged: (v) => setSheetState(() => heightCm = v),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: usable
                            ? const Color(0xFFF0FDF4)
                            : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: usable
                              ? const Color(0xFFBBF7D0)
                              : const Color(0xFFFDE68A),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            usable
                                ? 'Área aprovechable: $area cm²'
                                : 'Retazo pequeño: $area cm² (ideal para relleno)',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: usable
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFB45309),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            usable
                                ? 'Moldes sugeridos: Bolsillo cargo, Parches geométricos o Estuche.'
                                : 'Úsalo como entretela o refuerzo interno de costuras.',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF526077),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1D4ED8),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Listo',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

void showHandsFreeGuideSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0xFFD6E4F5)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Guía de corte seguro con AR',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A1628),
                  ),
                ),
                const SizedBox(height: 12),
                const _GuideStepRow(
                  number: '1',
                  text: 'Coloca el teléfono en un soporte o tripié sobre la mesa para liberar ambas manos.',
                ),
                const SizedBox(height: 10),
                const _GuideStepRow(
                  number: '2',
                  text: 'Extiende la prenda sobre superficie plana con buena iluminación.',
                ),
                const SizedBox(height: 10),
                const _GuideStepRow(
                  number: '3',
                  text: 'Sigue las líneas punteadas de corte antes de utilizar tijeras.',
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Entendido',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _GuideStepRow extends StatelessWidget {
  final String number;
  final String text;

  const _GuideStepRow({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1D4ED8),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
          ),
        ),
      ],
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  final int seed;

  _QrMatrixPainter({required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF0A1628);
    const grid = 11;
    final cell = size.width / grid;

    void drawFinder(int gx, int gy) {
      canvas.drawRect(
        Rect.fromLTWH(gx * cell, gy * cell, cell * 3, cell * 3),
        paint,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          (gx + 0.5) * cell,
          (gy + 0.5) * cell,
          cell * 2,
          cell * 2,
        ),
        Paint()..color = const Color(0xFFF6F9FC),
      );
      canvas.drawRect(
        Rect.fromLTWH((gx + 1) * cell, (gy + 1) * cell, cell, cell),
        paint,
      );
    }

    drawFinder(0, 0);
    drawFinder(grid - 3, 0);
    drawFinder(0, grid - 3);

    for (int y = 0; y < grid; y++) {
      for (int x = 0; x < grid; x++) {
        final inTopLeft = x < 4 && y < 4;
        final inTopRight = x > grid - 5 && y < 4;
        final inBottomLeft = x < 4 && y > grid - 5;
        if (inTopLeft || inTopRight || inBottomLeft) continue;

        final hash = ((x * 31 + y * 17 + seed) % 7).abs();
        if (hash < 3) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                x * cell + 1,
                y * cell + 1,
                cell - 2,
                cell - 2,
              ),
              const Radius.circular(2),
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}