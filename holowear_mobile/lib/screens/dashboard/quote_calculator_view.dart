import 'package:flutter/material.dart';
import 'dashboard_widgets.dart';

class QuoteCalculatorView extends StatefulWidget {
  final bool isWorkshop;

  const QuoteCalculatorView({super.key, this.isWorkshop = false});

  @override
  State<QuoteCalculatorView> createState() => _QuoteCalculatorViewState();
}

class _QuoteCalculatorViewState extends State<QuoteCalculatorView> {
  double _hours = 3.5;
  double _hourlyRate = 120.0;
  double _suppliesCost = 85.0;
  double _marginPct = 25.0;

  double get _baseCost => (_hours * _hourlyRate) + _suppliesCost;
  double get _suggestedPrice => _baseCost * (1 + (_marginPct / 100));

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text(
          widget.isWorkshop ? 'Cotizador de confección' : 'Cotizador de diseño',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.isWorkshop
              ? 'Calcula mano de obra e insumos antes de aceptar una orden.'
              : 'Estima el precio sugerido de venta para tu prenda transformada.',
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
        ),
        const SizedBox(height: 18),
        GlassCard(
          tintColor: const Color(0xFFEFF6FF),
          borderColor: const Color(0xFF93C5FD),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Precio sugerido',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1D4ED8),
                    ),
                  ),
                  const SizedBox(height: 4),
                  AnimatedMetricValue(
                    value: _suggestedPrice,
                    prefix: '\$',
                    suffix: ' MXN',
                    decimals: 2,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                      color: Color(0xFF0A1628),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFD6E4F5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Costo base',
                      style: TextStyle(fontSize: 11, color: Color(0xFF526077)),
                    ),
                    Text(
                      '\$${_baseCost.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0A1628),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F9FC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFD6E4F5)),
          ),
          child: Column(
            children: [
              _buildSliderRow(
                label: 'Horas invertidas',
                valueText: '${_hours.toStringAsFixed(1)} hrs',
                value: _hours,
                min: 0.5,
                max: 20.0,
                divisions: 39,
                onChanged: (v) => setState(() => _hours = v),
              ),
              const Divider(height: 22, color: Color(0xFFD6E4F5)),
              _buildSliderRow(
                label: 'Tarifa por hora',
                valueText: '\$${_hourlyRate.toStringAsFixed(0)} / hr',
                value: _hourlyRate,
                min: 50.0,
                max: 400.0,
                divisions: 35,
                onChanged: (v) => setState(() => _hourlyRate = v),
              ),
              const Divider(height: 22, color: Color(0xFFD6E4F5)),
              _buildSliderRow(
                label: 'Insumos extra (hilos, cierres)',
                valueText: '\$${_suppliesCost.toStringAsFixed(0)}',
                value: _suppliesCost,
                min: 0.0,
                max: 500.0,
                divisions: 50,
                onChanged: (v) => setState(() => _suppliesCost = v),
              ),
              const Divider(height: 22, color: Color(0xFFD6E4F5)),
              _buildSliderRow(
                label: 'Margen de ganancia',
                valueText: '${_marginPct.toStringAsFixed(0)}%',
                value: _marginPct,
                min: 0.0,
                max: 80.0,
                divisions: 16,
                onChanged: (v) => setState(() => _marginPct = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 48,
          child: ElevatedButton.icon(
            onPressed: () => showDigitalPassportSheet(
              context,
              title: 'Pieza Suprarreciclada Certificada',
              material:
                  'Cotización: \$${_suggestedPrice.toStringAsFixed(2)} MXN · ${_hours.toStringAsFixed(1)} hrs',
              rescuedPercent: 88,
              waterSavedLiters: 2450,
              folio: 'QR-2026',
            ),
            icon: const Icon(Icons.qr_code_2_rounded, size: 20),
            label: const Text(
              'Generar Pasaporte Digital QR',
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

  Widget _buildSliderRow({
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0A1628),
              ),
            ),
            Text(
              valueText,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1D4ED8),
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          activeColor: const Color(0xFF1D4ED8),
          inactiveColor: const Color(0xFFD6E4F5),
          onChanged: onChanged,
        ),
      ],
    );
  }
}