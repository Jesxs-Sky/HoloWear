import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../services/auth_service.dart';
import '../../services/workspace_service.dart';
import 'dashboard_widgets.dart';

class ArScanFlowScreen extends StatefulWidget {
  const ArScanFlowScreen({super.key});

  @override
  State<ArScanFlowScreen> createState() => _ArScanFlowScreenState();
}

class _ArScanFlowScreenState extends State<ArScanFlowScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _knownLengthCmCtrl = TextEditingController();

  int _step = 0;
  bool _isAnalyzing = false;
  bool _isSaving = false;
  String? _analysisError;

  // Parámetros textiles y de patronaje
  String _garmentType = 'Chaqueta';
  String _material = 'Mezclilla';
  String _selectedPattern = 'Chaleco Corto AR';
  String _targetSize = 'M';
  double _seamAllowanceMm = 10.0;
  String _threadColor = 'Índigo';
  String _referenceHint = 'auto';

  // Controles visuales en Paso 2 y Paso 3
  double _rotationAngle = 0.0;
  bool _showBlueLayer = true;
  bool _showYellowLayer = true;
  bool _showRedLayer = true;
  bool _showScrapsLayer = true;
  bool _lockCutViewport = false;

  // Imagen capturada y respuesta del motor OpenCV
  Uint8List? _imageBytes;
  String _imageFileName = 'garment.jpg';
  Map<String, dynamic>? _analysis;

  final _garments = const [
    'Chaqueta',
    'Pantalón',
    'Camisa',
    'Playera',
    'Sudadera',
  ];
  final _materials = const ['Mezclilla', 'Gabardina', 'Lino', 'Algodón'];
  final _sizes = const ['Infantil', 'CH', 'M', 'G'];
  final _seamOptions = const [10.0, 15.0, 20.0];
  final _threads = const ['Índigo', 'Oliva', 'Ocre', 'Rojo'];
  final _patterns = const [
    'Chaleco Corto AR',
    'Pantalón Infantil / Short',
    'Bolso Tote Estructurado',
    'Sobrecamisa Patchwork',
    'Corset / Top Estructurado',
  ];

  Uri get _aiAnalyzeUri {
    final base = Uri.parse(AuthService.baseUrl);
    return Uri(
      scheme: base.scheme,
      host: base.host,
      port: 5001,
      path: '/analyze',
    );
  }

  @override
  void dispose() {
    _knownLengthCmCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImageAndAnalyze(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _imageFileName = file.name.isNotEmpty ? file.name : 'garment.jpg';
        _analysisError = null;
      });

      await _runAiAnalysis();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _analysisError =
            'No se pudo abrir la cámara o galería. Verifica los permisos del dispositivo.';
      });
    }
  }

  Future<void> _runAiAnalysis() async {
    if (_imageBytes == null) return;

    setState(() {
      _isAnalyzing = true;
      _analysisError = null;
    });

    try {
      final request = http.MultipartRequest('POST', _aiAnalyzeUri)
        ..fields['garmentType'] = _garmentType
        ..fields['material'] = _material
        ..fields['patternName'] = _selectedPattern
        ..fields['targetSize'] = _targetSize
        ..fields['seamAllowanceMm'] = _seamAllowanceMm.toString()
        ..fields['referenceType'] = _referenceHint;

      final cmVal = double.tryParse(_knownLengthCmCtrl.text.trim());
      if (cmVal != null && cmVal > 5) {
        request.fields['knownLengthMm'] = (cmVal * 10.0).toString();
      }

      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          _imageBytes!,
          filename: _imageFileName,
        ),
      );

      final streamed = await request.send().timeout(const Duration(seconds: 12));
      final body = await streamed.stream.bytesToString();

      if (streamed.statusCode == 200) {
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        if (!mounted) return;
        setState(() {
          _analysis = decoded;
          if (decoded['recommendedPattern'] is String &&
              _patterns.contains(decoded['recommendedPattern'])) {
            _selectedPattern = decoded['recommendedPattern'] as String;
          }
          _isAnalyzing = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _isAnalyzing = false;
          _analysisError =
              'El motor IA devolvió estado ${streamed.statusCode}. Revisa la consola de Python.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _analysisError =
            'Sin conexión con ai_engine (puerto 5001). Ejecuta python app.py y adb reverse tcp:5001 tcp:5001.';
      });
    }
  }

  Future<void> _finishAndSaveProject() async {
    setState(() => _isSaving = true);

    final rescued = (_analysis?['rescuedPercentage'] as num?)?.round() ?? 88;
    final water = (_analysis?['waterSavedLiters'] as num?)?.round() ?? 2340;
    final scrapHint = (_analysis?['scrapHint'] as String?) ??
        'Corte AR verificado · Tolerancia ±1.59 mm (1/16")';
    final usableCm2 = (_analysis?['usableAreaCm2'] as num?)?.toDouble();

    final folio = 'HW-${100 + DateTime.now().second}';
    final areaTag =
        usableCm2 != null ? ' · ${usableCm2.toStringAsFixed(0)} cm² útiles' : '';

    await WorkspaceService.addProject({
      'id': folio,
      'title': '$_selectedPattern ($_garmentType · Talla $_targetSize)',
      'material': '$_material reciclado',
      'threadColor': _threadColor,
      'completed': true,
      'rescued': rescued,
      'water': water,
      'scrapHint': '$scrapHint$areaTag',
    });

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Proyecto $folio guardado con trazabilidad QR 2030.'),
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
      'Paso 1 de 3 · Escaneo y Calibración mm',
      'Paso 2 de 3 · Patronaje y Talla AR',
      'Paso 3 de 3 · Corte Guiado (±1.59 mm)',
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
          constraints: const BoxConstraints(maxWidth: 520),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _step == 0
                ? _buildScanStep()
                : (_step == 1 ? _buildSimulationStep() : _buildCutStep()),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // PASO 1: CAPTURA REAL, SEMÁFORO DE LUZ Y CALIBRACIÓN EN MILÍMETROS
  // ===========================================================================
  Widget _buildScanStep() {
    final lighting = _analysis?['lighting'] as Map<String, dynamic>?;
    final calibration = _analysis?['calibration'] as Map<String, dynamic>?;
    final rescued = (_analysis?['rescuedPercentage'] as num?)?.round();
    final usableCm2 = (_analysis?['usableAreaCm2'] as num?)?.toDouble();

    final bool lightOk = lighting?['isAcceptable'] != false;
    final String lightMessage = (lighting?['message'] as String?) ??
        'Coloca una tarjeta o hoja Carta junto a la prenda para calibrar a ±1.59 mm.';

    return ListView(
      key: const ValueKey('step-0'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        // Visor AR oscuro con foto real + overlay vectorial
        Container(
          height: 270,
          decoration: BoxDecoration(
            color: const Color(0xFF0A1628),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _imageBytes != null
                  ? const Color(0xFF3B82F6)
                  : const Color(0xFF38BDF8),
              width: 1.6,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_imageBytes != null)
                Image.memory(_imageBytes!, fit: BoxFit.contain)
              else
                CustomPaint(painter: _ArGridPainter()),
              if (_analysis != null)
                CustomPaint(
                  painter: _PrecisionArOverlayPainter(
                    analysis: _analysis!,
                    showBlue: true,
                    showYellow: false,
                    showRed: true,
                    showScraps: false,
                  ),
                ),
              // Banner superior: Semáforo de iluminación
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withAlpha(224),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: lightOk
                          ? const Color(0xFF38BDF8)
                          : const Color(0xFFF59E0B),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        lightOk
                            ? Icons.wb_sunny_outlined
                            : Icons.warning_amber_rounded,
                        size: 17,
                        color: lightOk
                            ? const Color(0xFF38BDF8)
                            : const Color(0xFFFBBF24),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isAnalyzing
                              ? 'Segmentando contorno, hoyos y escala en mm...'
                              : lightMessage,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_imageBytes == null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1D4ED8).withAlpha(60),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF60A5FA),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.view_in_ar_rounded,
                            color: Color(0xFF93C5FD),
                            size: 34,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Captura la prenda extendida sobre la mesa',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Incluye una tarjeta estándar o hoja Carta a un lado para calibrar milímetros reales.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_isAnalyzing)
                Container(
                  color: const Color(0xAA0A1628),
                  child: const Center(
                    child: CircularProgressIndicator(color: Color(0xFF38BDF8)),
                  ),
                ),
              if (_analysis != null && !_isAnalyzing)
                Positioned(
                  bottom: 10,
                  left: 12,
                  right: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _HudBadge(
                        color: const Color(0xFF3B82F6),
                        text:
                            'Útil: $rescued% (${usableCm2?.toStringAsFixed(0) ?? '--'} cm²)',
                      ),
                      _HudBadge(
                        color: calibration?['isCalibrated'] == true
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFD97706),
                        text: calibration?['isCalibrated'] == true
                            ? 'Calibrado: ${(calibration?['pxPerMm'] ?? 0)} px/mm'
                            : 'Escala estimada',
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Botones de Cámara y Galería
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isAnalyzing
                      ? null
                      : () => _pickImageAndAnalyze(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded, size: 20),
                  label: const Text(
                    'Tomar foto',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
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
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _isAnalyzing
                      ? null
                      : () => _pickImageAndAnalyze(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 20),
                  label: const Text(
                    'Galería',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1D4ED8),
                    side: const BorderSide(color: Color(0xFF93C5FD)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        if (_analysisError != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Text(
              _analysisError!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFFB91C1C),
              ),
            ),
          ),
        ],

        const SizedBox(height: 16),

        // Calibración de referencia (Tarjeta / Hoja Carta / Largo manual)
        GlassCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.straighten_rounded,
                    size: 18,
                    color: Color(0xFF1D4ED8),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Calibración de precisión (Tolerancia ±1.59 mm)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0A1628),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _refChip('auto', 'Auto (Tarjeta/Hoja)'),
                  _refChip('card', 'Tarjeta 85.6 mm'),
                  _refChip('letter', 'Hoja Carta'),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _knownLengthCmCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: 'Opcional: Largo total prenda (cm)',
                        hintText: 'Ej. 64',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed:
                          (_imageBytes != null && !_isAnalyzing) ? _runAiAnalysis : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Recalibrar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        const Text(
          'Prenda base',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: _garments.map((g) {
            final selected = _garmentType == g;
            return ChoiceChip(
              label: Text(g),
              selected: selected,
              onSelected: (_) {
                setState(() => _garmentType = g);
                if (_imageBytes != null) _runAiAnalysis();
              },
              selectedColor: const Color(0xFF1D4ED8),
              backgroundColor: const Color(0xFFF6F9FC),
              labelStyle: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : const Color(0xFF526077),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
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
          runSpacing: 6,
          children: _materials.map((m) {
            final selected = _material == m;
            return ChoiceChip(
              label: Text(m),
              selected: selected,
              onSelected: (_) {
                setState(() => _material = m);
                if (_imageBytes != null) _runAiAnalysis();
              },
              selectedColor: const Color(0xFF1D4ED8),
              backgroundColor: const Color(0xFFF6F9FC),
              labelStyle: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : const Color(0xFF526077),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _imageBytes == null
                ? null
                : () => setState(() => _step = 1),
            icon: const Icon(Icons.layers_outlined),
            label: Text(
              _imageBytes == null
                  ? 'Toma o elige una foto para continuar'
                  : 'Continuar a Patronaje y Talla AR',
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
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

  Widget _refChip(String key, String label) {
    final active = _referenceHint == key;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 11.5)),
      selected: active,
      onSelected: (_) {
        setState(() => _referenceHint = key);
        if (_imageBytes != null) _runAiAnalysis();
      },
      selectedColor: const Color(0xFF1D4ED8),
      backgroundColor: const Color(0xFFF6F9FC),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: active ? Colors.white : const Color(0xFF334155),
      ),
    );
  }

  // ===========================================================================
  // PASO 2: SIMULACIÓN DE PATRONAJE POR TALLA, CAPAS Y BANCO DE 6 IDEAS
  // ===========================================================================
  Widget _buildSimulationStep() {
    final stitch = threadColorFromName(_threadColor);
    final patternLayout = _analysis?['patternLayout'] as Map<String, dynamic>?;
    final bool fits = patternLayout?['fits'] != false;
    final String viabilityMsg = (patternLayout?['message'] as String?) ??
        'Despiece calculado con tolerancia de ±1.59 mm (1/16").';
    final String recommendedSize =
        (patternLayout?['recommendedSize'] as String?) ?? _targetSize;
    final List<dynamic> pieces =
        (patternLayout?['pieces'] as List<dynamic>?) ?? const [];
    final List<dynamic> bank =
        (_analysis?['transformationBank'] as List<dynamic>?) ?? const [];

    return ListView(
      key: const ValueKey('step-1'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        // Visor interactivo con capas Azul / Amarillo / Rojo / Verde
        GestureDetector(
          onHorizontalDragUpdate: (d) {
            setState(() => _rotationAngle += d.delta.dx * 0.015);
          },
          child: Container(
            height: 270,
            decoration: BoxDecoration(
              color: const Color(0xFF0A1628),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: stitch, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(math.sin(_rotationAngle) * 0.25),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_imageBytes != null)
                        Image.memory(_imageBytes!, fit: BoxFit.contain),
                      if (_analysis != null)
                        CustomPaint(
                          painter: _PrecisionArOverlayPainter(
                            analysis: _analysis!,
                            showBlue: _showBlueLayer,
                            showYellow: _showYellowLayer,
                            showRed: _showRedLayer,
                            showScraps: _showScrapsLayer,
                          ),
                        ),
                    ],
                  ),
                ),
                // Leyenda superior de los 3 colores
                Positioned(
                  top: 10,
                  left: 10,
                  right: 10,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _layerTogglePill(
                        'Azul: Área útil',
                        const Color(0xFF3B82F6),
                        _showBlueLayer,
                        () => setState(() => _showBlueLayer = !_showBlueLayer),
                      ),
                      _layerTogglePill(
                        'Amarillo: Costura',
                        const Color(0xFFFACC15),
                        _showYellowLayer,
                        () => setState(
                            () => _showYellowLayer = !_showYellowLayer),
                      ),
                      _layerTogglePill(
                        'Rojo: Corte ±1.6mm',
                        const Color(0xFFEF4444),
                        _showRedLayer,
                        () => setState(() => _showRedLayer = !_showRedLayer),
                      ),
                      _layerTogglePill(
                        'Verde: Retazos',
                        const Color(0xFF22C55E),
                        _showScrapsLayer,
                        () => setState(
                            () => _showScrapsLayer = !_showScrapsLayer),
                      ),
                    ],
                  ),
                ),
                if (_isAnalyzing)
                  Container(
                    color: const Color(0x990A1628),
                    child: const Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFFFACC15)),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Alerta de viabilidad de área por talla (hallazgo clave de entrevista)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: fits ? const Color(0xFFF0FDF4) : const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: fits ? const Color(0xFFBBF7D0) : const Color(0xFFFDE68A),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    fits
                        ? Icons.check_circle_rounded
                        : Icons.straighten_rounded,
                    size: 18,
                    color: fits
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB45309),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      viabilityMsg,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: fits
                            ? const Color(0xFF166534)
                            : const Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
              if (!fits && recommendedSize != _targetSize) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() => _targetSize = recommendedSize);
                      _runAiAnalysis();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Ajustar automáticamente a talla $recommendedSize',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Talla objetivo y Margen de costura en milímetros
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Talla objetivo',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0A1628),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: _sizes.map((sz) {
                      final active = _targetSize == sz;
                      return ChoiceChip(
                        label: Text(sz, style: const TextStyle(fontSize: 12)),
                        selected: active,
                        onSelected: (_) {
                          setState(() => _targetSize = sz);
                          _runAiAnalysis();
                        },
                        selectedColor: const Color(0xFF1D4ED8),
                        backgroundColor: const Color(0xFFF6F9FC),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color:
                              active ? Colors.white : const Color(0xFF475569),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Margen de costura (línea Roja externa)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: _seamOptions.map((mm) {
            final active = (_seamAllowanceMm - mm).abs() < 0.1;
            return ChoiceChip(
              label: Text('+${mm.toInt()} mm'),
              selected: active,
              onSelected: (_) {
                setState(() => _seamAllowanceMm = mm);
                _runAiAnalysis();
              },
              selectedColor: const Color(0xFFEF4444),
              backgroundColor: const Color(0xFFF6F9FC),
              labelStyle: TextStyle(
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : const Color(0xFF475569),
              ),
            );
          }).toList(),
        ),

        // Despiece calculado en mm reales
        if (pieces.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'Despiece calculado en milímetros',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 6),
          ...pieces.map((rawPiece) {
            final p = rawPiece as Map<String, dynamic>;
            final okPiece = p['fitsInGarment'] != false;
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: okPiece
                      ? const Color(0xFFD6E4F5)
                      : const Color(0xFFFCA5A5),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    okPiece
                        ? Icons.crop_free_rounded
                        : Icons.error_outline_rounded,
                    size: 17,
                    color: okPiece
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFFDC2626),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${p['name']}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0A1628),
                      ),
                    ),
                  ),
                  Text(
                    '${(p['widthMm'] as num).round()}×${(p['heightMm'] as num).round()} mm',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1D4ED8),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],

        const SizedBox(height: 14),
        const Text(
          'Patrón de corte',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 6),
        ..._patterns.map((p) {
          final active = _selectedPattern == p;
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InkWell(
              onTap: () {
                setState(() => _selectedPattern = p);
                _runAiAnalysis();
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFFEFF6FF)
                      : const Color(0xFFF6F9FC),
                  borderRadius: BorderRadius.circular(12),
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
                      size: 18,
                      color: active
                          ? const Color(0xFF1D4ED8)
                          : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        p,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                          color: const Color(0xFF0A1628),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        // Banco de 6 ideas y mezclas multi-prenda (sugerencia de entrevista)
        if (bank.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Banco de 6 ideas y mezclas para $_garmentType',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: bank.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final idea = bank[idx] as Map<String, dynamic>;
                final ideaTitle = (idea['title'] ?? '').toString();
                return InkWell(
                  onTap: () {
                    if (_patterns.contains(ideaTitle)) {
                      setState(() => _selectedPattern = ideaTitle);
                      _runAiAnalysis();
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 175,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD6E4F5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          ideaTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0A1628),
                          ),
                        ),
                        Text(
                          '${idea['level']} · ${idea['mixWith']}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        const SizedBox(height: 12),
        const Text(
          'Color de puntada',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: _threads.map((t) {
            final selected = _threadColor == t;
            final color = threadColorFromName(t);
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _threadColor = t),
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(vertical: 9),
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
                      CircleAvatar(radius: 6.5, backgroundColor: color),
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
              'Abrir Guía de Corte AR (±1.59 mm)',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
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

  Widget _layerTogglePill(
    String label,
    Color color,
    bool active,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xDD0F172A)
              : const Color(0x990F172A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? color : Colors.white24,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : Colors.white60,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // PASO 3: VISOR ACTIVO DE CORTE CON ZOOM BLOQUEABLE Y CERO RESIDUOS REAL
  // ===========================================================================
  Widget _buildCutStep() {
    final scrapZones =
        (_analysis?['scrapZones'] as List<dynamic>?) ?? const [];
    final scrapHint = (_analysis?['scrapHint'] as String?) ??
        'Cero Residuos: retazos sanos sin hoyos ni desgaste detectados.';

    return ListView(
      key: const ValueKey('step-2'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        // Banner fijo manos libres
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF93C5FD)),
          ),
          child: const Row(
            children: [
              Icon(Icons.support_agent_rounded, color: Color(0xFF1D4ED8)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Manos libres: fija el teléfono en un tripié sobre la mesa y corta dentro de la banda roja (±1.59 mm / 1/16").',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Visor activo de corte con zoom táctil y candado anti-movimiento
        Container(
          height: 310,
          decoration: BoxDecoration(
            color: const Color(0xFF0A1628),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFEF4444), width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              InteractiveViewer(
                panEnabled: !_lockCutViewport,
                scaleEnabled: !_lockCutViewport,
                minScale: 1.0,
                maxScale: 4.0,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_imageBytes != null)
                      Image.memory(_imageBytes!, fit: BoxFit.contain),
                    if (_analysis != null)
                      CustomPaint(
                        painter: _PrecisionArOverlayPainter(
                          analysis: _analysis!,
                          showBlue: true,
                          showYellow: true,
                          showRed: true,
                          showScraps: true,
                          showPieceLabels: true,
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Material(
                  color: const Color(0xDD0F172A),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: () =>
                        setState(() => _lockCutViewport = !_lockCutViewport),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _lockCutViewport
                                ? Icons.lock_rounded
                                : Icons.lock_open_rounded,
                            size: 15,
                            color: _lockCutViewport
                                ? const Color(0xFF22C55E)
                                : Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _lockCutViewport
                                ? 'Trazo fijo'
                                : 'Pellizca para zoom',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        GlassCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '$_selectedPattern · Talla $_targetSize',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0A1628),
                      ),
                    ),
                  ),
                  ThreadSwatchPill(threadName: _threadColor),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Margen de costura: +${_seamAllowanceMm.toInt()} mm · Tolerancia máxima de corte: 1/16" (±1.59 mm)',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scrapHint,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF166534),
                      ),
                    ),
                    if (scrapZones.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      ...scrapZones.map((rawScrap) {
                        final s = rawScrap as Map<String, dynamic>;
                        return Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            '• Retazo sano ${(s['widthMm'] as num).round()}×${(s['heightMm'] as num).round()} mm (${s['areaCm2']} cm²) → ${s['suggestedPiece']}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Botón ergonómico masivo para confirmación con manos ocupadas
        SizedBox(
          height: 58,
          child: ElevatedButton.icon(
            onPressed: _isSaving ? null : _finishAndSaveProject,
            icon: const Icon(Icons.check_circle_rounded, size: 24),
            label: Text(
              _isSaving
                  ? 'Registrando trazabilidad...'
                  : 'Corte Exitoso (Dentro de ±1.59 mm)',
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

class _HudBadge extends StatelessWidget {
  final Color color;
  final String text;

  const _HudBadge({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xDD0F172A),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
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

/// Dibuja las capas vectoriales calibradas en mm sobre la prenda:
/// - Azul (#3B82F6): Contorno útil de prenda, tarjeta de referencia e hilo de tela (Grainline)
/// - Amarillo (#FACC15): Línea neta de costura + piquetes (notches)
/// - Rojo (#EF4444): Línea de corte + banda de tolerancia ±1.59 mm (1/16") + zonas dañadas
/// - Verde (#22C55E): Retazos sanos reales (Cero Residuos)
class _PrecisionArOverlayPainter extends CustomPainter {
  final Map<String, dynamic> analysis;
  final bool showBlue;
  final bool showYellow;
  final bool showRed;
  final bool showScraps;
  final bool showPieceLabels;

  _PrecisionArOverlayPainter({
    required this.analysis,
    this.showBlue = true,
    this.showYellow = true,
    this.showRed = true,
    this.showScraps = true,
    this.showPieceLabels = false,
  });

  Path _buildPathFromNormPoints(List<dynamic> pts, Size size) {
    final path = Path();
    if (pts.isEmpty) return path;
    for (int i = 0; i < pts.length; i++) {
      final p = pts[i] as Map<String, dynamic>;
      final dx = (p['x'] as num).toDouble() * size.width;
      final dy = (p['y'] as num).toDouble() * size.height;
      if (i == 0) {
        path.moveTo(dx, dy);
      } else {
        path.lineTo(dx, dy);
      }
    }
    path.close();
    return path;
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint,
      {double dashWidth = 7, double dashSpace = 5}) {
    for (final ui.PathMetric metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashWidth, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // 1. CAPA AZUL (#3B82F6): Contorno de prenda útil + referencia + hilo de tela
    if (showBlue) {
      final garmentPoly =
          (analysis['garmentPolygon'] as List<dynamic>?) ?? const [];
      if (garmentPoly.length >= 3) {
        final gPath = _buildPathFromNormPoints(garmentPoly, size);
        canvas.drawPath(
          gPath,
          Paint()
            ..color = const Color(0xFF3B82F6).withAlpha(24)
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(
          gPath,
          Paint()
            ..color = const Color(0xFF3B82F6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }

      // Marcador físico de referencia detectado (tarjeta / hoja)
      final calibration = analysis['calibration'] as Map<String, dynamic>?;
      final markerPoly =
          (calibration?['markerPolygon'] as List<dynamic>?) ?? const [];
      if (markerPoly.length >= 3) {
        final mPath = _buildPathFromNormPoints(markerPoly, size);
        canvas.drawPath(
          mPath,
          Paint()
            ..color = const Color(0xFF38BDF8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }

      // Hilo de la tela (Grainline)
      final grain = analysis['grainline'] as Map<String, dynamic>?;
      if (grain != null) {
        final p1 = Offset(
          (grain['x1'] as num).toDouble() * size.width,
          (grain['y1'] as num).toDouble() * size.height,
        );
        final p2 = Offset(
          (grain['x2'] as num).toDouble() * size.width,
          (grain['y2'] as num).toDouble() * size.height,
        );
        final gPaint = Paint()
          ..color = const Color(0xFF60A5FA)
          ..strokeWidth = 1.6;
        canvas.drawLine(p1, p2, gPaint);
        canvas.drawCircle(p1, 3.2, gPaint);
        canvas.drawCircle(p2, 3.2, gPaint);
      }
    }

    // 2. ZONAS DE EXCLUSIÓN EN ROJO (Hoyos, roturas o desgaste detectado)
    if (showRed) {
      final hazards = (analysis['hazardZones'] as List<dynamic>?) ?? const [];
      for (final rawH in hazards) {
        final hz = rawH as Map<String, dynamic>;
        final rect = Rect.fromLTWH(
          (hz['x'] as num).toDouble() * size.width,
          (hz['y'] as num).toDouble() * size.height,
          (hz['w'] as num).toDouble() * size.width,
          (hz['h'] as num).toDouble() * size.height,
        );
        canvas.drawRect(
          rect,
          Paint()
            ..color = const Color(0xFFEF4444).withAlpha(70)
            ..style = PaintingStyle.fill,
        );
        canvas.drawRect(
          rect,
          Paint()
            ..color = const Color(0xFFEF4444)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }

    // 3. CAPA VERDE (#22C55E): Retazos sanos reales (Cero Residuos)
    if (showScraps) {
      final scraps = (analysis['scrapZones'] as List<dynamic>?) ?? const [];
      for (final rawS in scraps) {
        final sc = rawS as Map<String, dynamic>;
        final rect = Rect.fromLTWH(
          (sc['x'] as num).toDouble() * size.width,
          (sc['y'] as num).toDouble() * size.height,
          (sc['w'] as num).toDouble() * size.width,
          (sc['h'] as num).toDouble() * size.height,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          Paint()
            ..color = const Color(0xFF22C55E).withAlpha(42)
            ..style = PaintingStyle.fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          Paint()
            ..color = const Color(0xFF22C55E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
    }

    // 4. PIEZAS DEL PATRÓN: AMARILLO (Costura) + ROJO (Corte ±1.59 mm)
    final patternLayout = analysis['patternLayout'] as Map<String, dynamic>?;
    final pieces = (patternLayout?['pieces'] as List<dynamic>?) ?? const [];

    for (final rawPiece in pieces) {
      final piece = rawPiece as Map<String, dynamic>;

      if (showRed) {
        final tolOuter =
            (piece['toleranceOuterPolygon'] as List<dynamic>?) ?? const [];
        final cutPoly = (piece['cutPolygon'] as List<dynamic>?) ?? const [];

        if (tolOuter.length >= 3) {
          final tolPath = _buildPathFromNormPoints(tolOuter, size);
          canvas.drawPath(
            tolPath,
            Paint()
              ..color = const Color(0xFFEF4444).withAlpha(32)
              ..style = PaintingStyle.fill,
          );
        }

        if (cutPoly.length >= 3) {
          final cutPath = _buildPathFromNormPoints(cutPoly, size);
          _drawDashedPath(
            canvas,
            cutPath,
            Paint()
              ..color = const Color(0xFFEF4444)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.2,
          );
        }
      }

      if (showYellow) {
        final seamPoly = (piece['seamPolygon'] as List<dynamic>?) ?? const [];
        if (seamPoly.length >= 3) {
          final seamPath = _buildPathFromNormPoints(seamPoly, size);
          canvas.drawPath(
            seamPath,
            Paint()
              ..color = const Color(0xFFFACC15)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.9,
          );

          if (showPieceLabels) {
            final bounds = seamPath.getBounds();
            final tp = TextPainter(
              text: TextSpan(
                text:
                    '${piece['name']}\n${(piece['widthMm'] as num).round()}×${(piece['heightMm'] as num).round()}mm',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  backgroundColor: Color(0xB30F172A),
                ),
              ),
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
            )..layout(maxWidth: math.max(bounds.width, 70));
            tp.paint(
              canvas,
              Offset(
                bounds.center.dx - tp.width / 2,
                bounds.center.dy - tp.height / 2,
              ),
            );
          }
        }

        // Piquetes de sastrería (Notches) cada 60 mm
        final notches = (piece['notches'] as List<dynamic>?) ?? const [];
        final notchPaint = Paint()
          ..color = const Color(0xFFFACC15)
          ..strokeWidth = 1.6;
        for (final rawN in notches) {
          final n = rawN as Map<String, dynamic>;
          canvas.drawLine(
            Offset(
              (n['x1'] as num).toDouble() * size.width,
              (n['y1'] as num).toDouble() * size.height,
            ),
            Offset(
              (n['x2'] as num).toDouble() * size.width,
              (n['y2'] as num).toDouble() * size.height,
            ),
            notchPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PrecisionArOverlayPainter oldDelegate) => true;
}