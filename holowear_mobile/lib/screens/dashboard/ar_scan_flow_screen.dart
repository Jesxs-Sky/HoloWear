import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../services/workspace_service.dart';
import 'dashboard_widgets.dart';

class ArScanFlowScreen extends StatefulWidget {
  const ArScanFlowScreen({super.key});

  @override
  State<ArScanFlowScreen> createState() => _ArScanFlowScreenState();
}

class _ArScanFlowScreenState extends State<ArScanFlowScreen> {
  int _step = 0;
  String _garmentType = 'Chaqueta';
  String _material = 'Mezclilla';
  String _selectedPattern = 'Chaleco Corto AR';
  String _threadColor = 'Índigo';
  double _rotationAngle = 0.25;
  bool _isSaving = false;

  final _garments = const ['Chaqueta', 'Pantalón', 'Camisa', 'Sudadera'];
  final _materials = const ['Mezclilla', 'Gabardina', 'Lino', 'Algodón'];
  final _patterns = const [
    'Chaleco Corto AR',
    'Bolso Tote Estructurado',
    'Sobrecamisa Patchwork',
  ];
  final _threads = const ['Índigo', 'Oliva', 'Ocre', 'Rojo'];

  Future<void> _finishAndSaveProject() async {
    setState(() => _isSaving = true);
    final folio = 'HW-${100 + DateTime.now().second}';
    await WorkspaceService.addProject({
      'id': folio,
      'title': '$_selectedPattern ($_garmentType)',
      'material': '$_material reciclado',
      'threadColor': _threadColor,
      'completed': true,
      'rescued': 89,
      'water': 2340,
      'scrapHint': 'Corte AR verificado · Retazos > 10x10 cm aprovechados',
    });

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Proyecto $folio guardado con Pasaporte QR.'),
        backgroundColor: const Color(0xFF15803D),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final stepTitles = [
      'Paso 1 de 3 · Escaneo AR',
      'Paso 2 de 3 · Simulación 3D Pre-Corte',
      'Paso 3 de 3 · Guía de Corte Seguro',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFFFFF),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
            color: Color(0xFF0A1628),
          ),
          onPressed: () {
            if (_step > 0) {
              setState(() => _step--);
            } else {
              Navigator.of(context).pop(false);
            }
          },
        ),
        title: Text(
          stepTitles[_step],
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0A1628),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: _step == 0
                ? _buildScanStep()
                : (_step == 1 ? _buildSimulationStep() : _buildCutStep()),
          ),
        ),
      ),
    );
  }

  Widget _buildScanStep() {
    return ListView(
      key: const ValueKey('step-0'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: const Color(0xFF0A1628),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF38BDF8), width: 1.5),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _ArGridPainter()),
              ),
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withAlpha(210),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF38BDF8)),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.wb_sunny_outlined,
                        size: 16,
                        color: Color(0xFF38BDF8),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Área útil plana detectada: 89% aprovechable',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 140,
                  height: 110,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF22C55E),
                      width: 2,
                    ),
                    color: const Color(0xFF22C55E).withAlpha(24),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.view_in_ar_rounded,
                        color: Color(0xFF4ADE80),
                        size: 32,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Malla textil lista',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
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
        const SizedBox(height: 18),
        const Text(
          'Prenda detectada',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: _garments.map((g) {
            final selected = _garmentType == g;
            return ChoiceChip(
              label: Text(g),
              selected: selected,
              onSelected: (_) => setState(() => _garmentType = g),
              selectedColor: const Color(0xFF1D4ED8),
              backgroundColor: const Color(0xFFF6F9FC),
              labelStyle: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : const Color(0xFF526077),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        const Text(
          'Material principal',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: _materials.map((m) {
            final selected = _material == m;
            return ChoiceChip(
              label: Text(m),
              selected: selected,
              onSelected: (_) => setState(() => _material = m),
              selectedColor: const Color(0xFF1D4ED8),
              backgroundColor: const Color(0xFFF6F9FC),
              labelStyle: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : const Color(0xFF526077),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: () => setState(() => _step = 1),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text(
              'Capturar y pasar a Simulación 3D',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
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
    );
  }

  Widget _buildSimulationStep() {
    final stitch = threadColorFromName(_threadColor);
    return ListView(
      key: const ValueKey('step-1'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        GestureDetector(
          onHorizontalDragUpdate: (d) {
            setState(() => _rotationAngle += d.delta.dx * 0.02);
          },
          child: Container(
            height: 210,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF0F7FF), Color(0xFFE0F2FE)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(math.sin(_rotationAngle) * 0.65),
                  child: Container(
                    width: 112,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: stitch, width: 2.5),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x181D4ED8),
                          blurRadius: 18,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.checkroom_rounded,
                      size: 56,
                      color: stitch,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Desliza horizontalmente para rotar el patrón 3D',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Patrón sugerido por IA',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 8),
        ..._patterns.map((p) {
          final active = _selectedPattern == p;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => setState(() => _selectedPattern = p),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFFEFF6FF)
                      : const Color(0xFFF6F9FC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: active
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFFD6E4F5),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      active
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 19,
                      color: active
                          ? const Color(0xFF1D4ED8)
                          : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      p,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: const Color(0xFF0A1628),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 10),
        const Text(
          'Color de puntada',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: _threads.map((t) {
            final selected = _threadColor == t;
            final color = threadColorFromName(t);
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _threadColor = t),
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected
                        ? color.withAlpha(24)
                        : const Color(0xFFF6F9FC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? color : const Color(0xFFD6E4F5),
                      width: selected ? 1.6 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(radius: 7, backgroundColor: color),
                      const SizedBox(height: 4),
                      Text(
                        t,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: const Color(0xFF0A1628),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: () => setState(() => _step = 2),
            icon: const Icon(Icons.content_cut_rounded),
            label: const Text(
              'Trazar corte en Realidad Aumentada',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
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
    );
  }

  Widget _buildCutStep() {
    return ListView(
      key: const ValueKey('step-2'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF93C5FD)),
          ),
          child: const Row(
            children: [
              Icon(Icons.support_agent_rounded, color: Color(0xFF1D4ED8)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Usa un soporte o tripié para trabajar con ambas manos libres sobre la mesa.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$_selectedPattern · $_garmentType',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0A1628),
                ),
              ),
              const SizedBox(height: 6),
              ThreadSwatchPill(threadName: _threadColor),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: const Text(
                  'Algoritmo Cero Residuos: Se detectaron 2 retazos > 10x10 cm ideales para bolsillos o parches.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 54,
          child: ElevatedButton.icon(
            onPressed: _isSaving ? null : _finishAndSaveProject,
            icon: const Icon(Icons.check_circle_outline_rounded, size: 22),
            label: Text(
              _isSaving
                  ? 'Guardando proyecto...'
                  : 'Corte exitoso · Emitir Pasaporte QR',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ArGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF38BDF8).withAlpha(28)
      ..strokeWidth = 1;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}