import 'package:flutter/material.dart';
import '../../services/workspace_service.dart';
import 'dashboard_widgets.dart';

class ClientHomeView extends StatelessWidget {
  final String firstName;
  final String city;
  final JsonList orders;
  final VoidCallback onOpenWorkshops;
  final VoidCallback onOpenGarments;

  const ClientHomeView({
    super.key,
    required this.firstName,
    required this.city,
    required this.orders,
    required this.onOpenWorkshops,
    required this.onOpenGarments,
  });

  @override
  Widget build(BuildContext context) {
    final activeOrder = orders.isNotEmpty ? orders.first : null;
    final stage = (activeOrder?['stage'] ?? 'En confección').toString();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
      children: [
        Text(
          'Hola, $firstName',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Dale una segunda vida a tus prendas en ${city.isNotEmpty ? city : 'tu ciudad'}.',
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
        ),
        const SizedBox(height: 16),
        if (activeOrder != null)
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pedido activo · ${activeOrder['folio']}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        stage,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  (activeOrder['garment'] ?? 'Prenda').toString(),
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A1628),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${activeOrder['workshop'] ?? 'Atelier local'} · \$${activeOrder['price'] ?? 520} MXN',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF526077),
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: stage == 'Lista para entrega'
                        ? 1.0
                        : (stage == 'Confeccionando' ? 0.65 : 0.35),
                    minHeight: 6,
                    backgroundColor: const Color(0xFFD6E4F5),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF1D4ED8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        LookbookShowcaseCard(
          onRequestSimilar: (_) => onOpenWorkshops(),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: onOpenGarments,
            child: const Text(
              'Ver mis prendas y Pasaportes QR',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1D4ED8),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class ClientWorkshopsView extends StatefulWidget {
  final String city;
  final String clientName;
  final Future<void> Function() onOrderCreated;

  const ClientWorkshopsView({
    super.key,
    required this.city,
    required this.clientName,
    required this.onOrderCreated,
  });

  @override
  State<ClientWorkshopsView> createState() => _ClientWorkshopsViewState();
}

class _ClientWorkshopsViewState extends State<ClientWorkshopsView> {
  String _selectedSpecialty = 'Todas';
  bool _isLoading = true;
  JsonList _workshops = [];

  final _specialties = const [
    'Todas',
    'Denim',
    'Patchwork',
    'Sastrería',
  ];

  @override
  void initState() {
    super.initState();
    _fetchWorkshops();
  }

  Future<void> _fetchWorkshops() async {
    setState(() => _isLoading = true);
    final remote = await WorkspaceService.loadWorkshops();
    if (!mounted) return;

    final mappedRemote = remote.map<JsonMap>((w) {
      final cityLabel = (w['city'] ?? widget.city).toString();
      final address = (w['address'] ?? cityLabel).toString();
      return {
        'id': w['id']?.toString(),
        'name': (w['name'] ?? 'Taller HoloWear').toString(),
        'specialty': (w['specialty'] ?? 'Confección y arreglos').toString(),
        'distance': cityLabel.isNotEmpty ? cityLabel : 'Local',
        'available': w['isAvailable'] != false,
        'desc': 'Ubicación: $address · Calificación ${w['rating'] ?? 5.0} ★',
      };
    }).toList();

    setState(() {
      _workshops = mappedRemote;
      _isLoading = false;
    });
  }

  void _openWorkshopSheet(JsonMap ws) {
    final name = (ws['name'] ?? 'Taller').toString();
    final workshopId = ws['id']?.toString();
    final available = ws['available'] == true;
    final garmentCtrl =
        TextEditingController(text: 'Chaqueta Denim Personalizada');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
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
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A1628),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${ws['specialty']} · ${ws['distance']}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  (ws['desc'] ?? '').toString(),
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF526077),
                  ),
                ),
                if (available) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: garmentCtrl,
                    decoration: InputDecoration(
                      labelText: 'Prenda que deseas transformar',
                      filled: true,
                      fillColor: const Color(0xFFF6F9FC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: available
                        ? () async {
                            await WorkspaceService.createOrderRequest(
                              garment: garmentCtrl.text.trim().isEmpty
                                  ? 'Prenda Suprarreciclada'
                                  : garmentCtrl.text.trim(),
                              clientName: widget.clientName,
                              workshopName: name,
                              workshopId: workshopId,
                            );
                            await widget.onOrderCreated();
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Solicitud guardada y enviada a $name.',
                                ),
                                backgroundColor: const Color(0xFF15803D),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      available
                          ? 'Enviar solicitud de confección'
                          : 'Agenda llena por ahora',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _selectedSpecialty == 'Todas'
        ? _workshops
        : _workshops
            .where((w) => (w['specialty'] ?? '')
                .toString()
                .toLowerCase()
                .contains(_selectedSpecialty.toLowerCase()))
            .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Talleres en ${widget.city.isNotEmpty ? widget.city : 'tu zona'}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: Color(0xFF0A1628),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Actualizar talleres',
              onPressed: _fetchWorkshops,
              icon: const Icon(Icons.refresh_rounded, color: Color(0xFF1D4ED8)),
            ),
          ],
        ),
        const SizedBox(height: 2),
        const Text(
          'Toca un atelier verificado para enviar tu prenda a transformación.',
          style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _specialties.map((spec) {
              final active = _selectedSpecialty == spec;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(spec),
                  selected: active,
                  onSelected: (_) => setState(() => _selectedSpecialty = spec),
                  selectedColor: const Color(0xFF1D4ED8),
                  backgroundColor: const Color(0xFFF6F9FC),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : const Color(0xFF526077),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (list.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F9FC),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFD6E4F5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sin talleres disponibles en esta categoría',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A1628),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Aún no hay talleres verificados con agenda abierta para este filtro.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF526077)),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _fetchWorkshops,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Actualizar directorio'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1D4ED8),
                    side: const BorderSide(color: Color(0xFF93C5FD)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ...list.map((ws) {
            final available = ws['available'] == true;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: const Color(0xFFF6F9FC),
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: () => _openWorkshopSheet(ws),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFD6E4F5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${ws['specialty']} · ${ws['distance']}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF526077),
                              ),
                            ),
                            Text(
                              available ? 'Disponible' : 'Agenda llena',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: available
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          (ws['name'] ?? '').toString(),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0A1628),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (ws['desc'] ?? '').toString(),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF526077),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class ClientGarmentsView extends StatelessWidget {
  final JsonList orders;

  const ClientGarmentsView({super.key, required this.orders});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
      children: [
        const Text(
          'Mis prendas y QR',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Toca una prenda para abrir su Pasaporte Digital escaneable.',
          style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
        ),
        const SizedBox(height: 16),
        if (orders.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Aún no tienes prendas enviadas a taller. Selecciona un taller para iniciar tu primera orden.',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
            ),
          )
        else
          ...orders.map((ord) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: const Color(0xFFF6F9FC),
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () => showDigitalPassportSheet(
                    context,
                    title: (ord['garment'] ?? 'Prenda').toString(),
                    material:
                        '${ord['workshop'] ?? 'Atelier'} · Estado: ${ord['stage']}',
                    rescuedPercent: 90,
                    waterSavedLiters: 2100,
                    folio: (ord['folio'] ?? 'HW-077').toString(),
                  ),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFD6E4F5)),
                    ),
                    child: Row(
                      children: [
                        const SustainabilityRing(percent: 90, size: 50),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (ord['garment'] ?? '').toString(),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0A1628),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${ord['folio']} · ${ord['stage']}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.qr_code_2_rounded,
                          color: Color(0xFF1D4ED8),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}