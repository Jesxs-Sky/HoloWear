import 'package:flutter/material.dart';
import '../../services/workspace_service.dart';
import 'dashboard_widgets.dart';

class WorkshopHomeView extends StatefulWidget {
  final String workshopName;
  final JsonList? orders;
  final VoidCallback onOpenOrders;

  const WorkshopHomeView({
    super.key,
    required this.workshopName,
    this.orders,
    required this.onOpenOrders,
  });

  @override
  State<WorkshopHomeView> createState() => _WorkshopHomeViewState();
}

class _WorkshopHomeViewState extends State<WorkshopHomeView> {
  bool _isAvailable = true;
  bool _isUpdatingStatus = false;
  JsonList _localOrders = [];

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    final available = await WorkspaceService.getWorkshopAvailability();
    JsonList loaded = widget.orders ?? [];
    if (widget.orders == null) {
      loaded = await WorkspaceService.loadOrders();
    }
    if (!mounted) return;
    setState(() {
      _isAvailable = available;
      _localOrders = loaded;
    });
  }

  Future<void> _toggleAvailability(bool value) async {
    setState(() {
      _isAvailable = value;
      _isUpdatingStatus = true;
    });

    final synced = await WorkspaceService.updateWorkshopAvailability(value);
    if (!mounted) return;

    setState(() => _isUpdatingStatus = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          synced
              ? (value
                  ? 'Visible en el directorio: recibiendo pedidos.'
                  : 'Agenda llena: oculto para nuevos clientes.')
              : 'Estado guardado localmente (sin conexión al servidor).',
        ),
        backgroundColor:
            value ? const Color(0xFF15803D) : const Color(0xFF334155),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = widget.orders ?? _localOrders;
    final activeCount =
        orders.where((o) => o['stage'] != 'Lista para entrega').length;
    final firstOrder = orders.isNotEmpty ? orders.first : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
      children: [
        Text(
          widget.workshopName,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Gestiona tu capacidad de recepción y fichas técnicas.',
          style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
        ),
        const SizedBox(height: 16),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          borderColor: _isAvailable
              ? const Color(0xFF86EFAC)
              : const Color(0xFFD6E4F5),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isAvailable ? 'Recibiendo pedidos' : 'Agenda llena',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _isAvailable
                            ? const Color(0xFF15803D)
                            : const Color(0xFF526077),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isAvailable
                          ? 'Visible en el directorio local de HoloWear.'
                          : 'Oculto temporalmente para nuevas solicitudes.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF526077),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _isAvailable,
                activeThumbColor: const Color(0xFF16A34A),
                onChanged: _isUpdatingStatus ? null : _toggleAvailability,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _WorkshopStat(
                title: 'Órdenes totales',
                numericValue: orders.length.toDouble(),
                color: const Color(0xFF1D4ED8),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _WorkshopStat(
                title: 'En mesa activa',
                numericValue: activeCount.toDouble(),
                color: const Color(0xFF0EA5E9),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Siguiente ficha en cola',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0A1628),
              ),
            ),
            TextButton(
              onPressed: widget.onOpenOrders,
              child: const Text(
                'Ver todas',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1D4ED8),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (firstOrder != null)
          _OrderRequestCard(
            folio: (firstOrder['folio'] ?? 'ORD-101').toString(),
            garment: (firstOrder['garment'] ?? 'Prenda AR').toString(),
            clientName: (firstOrder['client'] ?? 'Cliente').toString(),
            specs:
                'Etapa: ${firstOrder['stage']} · \$${firstOrder['price'] ?? 520} MXN',
            onAccept: widget.onOpenOrders,
          )
        else
          _OrderRequestCard(
            folio: 'SIN ÓRDENES',
            garment: 'Sin solicitudes pendientes',
            clientName: 'Directorio activo',
            specs:
                'Cuando un cliente solicite confección a tu taller aparecerá aquí.',
            onAccept: widget.onOpenOrders,
          ),
      ],
    );
  }
}

class WorkshopOrdersView extends StatefulWidget {
  final JsonList? orders;
  final Future<void> Function(JsonList updated)? onOrdersChanged;

  const WorkshopOrdersView({
    super.key,
    this.orders,
    this.onOrdersChanged,
  });

  @override
  State<WorkshopOrdersView> createState() => _WorkshopOrdersViewState();
}

class _WorkshopOrdersViewState extends State<WorkshopOrdersView> {
  JsonList _localOrders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initOrders();
  }

  Future<void> _initOrders() async {
    if (widget.orders != null) {
      _localOrders = widget.orders!.map((e) => JsonMap.from(e)).toList();
      _isLoading = false;
      return;
    }
    final loaded = await WorkspaceService.loadOrders();
    if (!mounted) return;
    setState(() {
      _localOrders = loaded;
      _isLoading = false;
    });
  }

  Future<void> _advanceStage(int index) async {
    final source = widget.orders ?? _localOrders;
    final copy = source.map((e) => JsonMap.from(e)).toList();
    final current = (copy[index]['stage'] ?? 'En corte').toString();

    String next = 'Lista para entrega';
    if (current == 'En corte') {
      next = 'Confeccionando';
    } else if (current == 'Confeccionando') {
      next = 'Lista para entrega';
    }
    copy[index]['stage'] = next;

    setState(() => _localOrders = copy);
    await WorkspaceService.saveOrders(copy);
    if (widget.onOrdersChanged != null) {
      await widget.onOrdersChanged!(copy);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${copy[index]['folio']} actualizada a: $next'),
        backgroundColor: const Color(0xFF1D4ED8),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = widget.orders ?? _localOrders;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
      children: [
        const Text(
          'Órdenes de taller',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: Color(0xFF0A1628),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Actualiza el avance físico de cada prenda para notificar al cliente.',
          style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
        ),
        const SizedBox(height: 16),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (orders.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'No hay órdenes asignadas todavía.',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
            ),
          )
        else
          ...List.generate(orders.length, (i) {
            final order = orders[i];
            final stage = (order['stage'] ?? 'En corte').toString();
            final isReady = stage == 'Lista para entrega';
            final progress = stage == 'En corte'
                ? 0.35
                : (stage == 'Confeccionando' ? 0.70 : 1.0);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F9FC),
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
                        '${order['folio']} · \$${order['price'] ?? 520} MXN',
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
                          color: isReady
                              ? const Color(0xFF16A34A).withAlpha(24)
                              : const Color(0xFF1D4ED8).withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          stage,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isReady
                                ? const Color(0xFF15803D)
                                : const Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (order['garment'] ?? '').toString(),
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0A1628),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Cliente: ${order['client']}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF526077),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: const Color(0xFFD6E4F5),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isReady
                            ? const Color(0xFF16A34A)
                            : const Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: OutlinedButton(
                      onPressed: isReady
                          ? () => showDigitalPassportSheet(
                                context,
                                title: (order['garment'] ?? '').toString(),
                                material:
                                    'Confeccionado para ${order['client']}',
                                rescuedPercent: 89,
                                waterSavedLiters: 2300,
                                folio: (order['folio'] ?? 'ORD').toString(),
                              )
                          : () => _advanceStage(i),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isReady
                            ? const Color(0xFF15803D)
                            : const Color(0xFF1D4ED8),
                        side: BorderSide(
                          color: isReady
                              ? const Color(0xFF86EFAC)
                              : const Color(0xFF93C5FD),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        isReady
                            ? 'Ver Pasaporte QR de entrega'
                            : 'Avanzar siguiente etapa',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _WorkshopStat extends StatelessWidget {
  final String title;
  final double numericValue;
  final Color color;

  const _WorkshopStat({
    required this.title,
    required this.numericValue,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F9FC),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD6E4F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF526077)),
          ),
          const SizedBox(height: 6),
          AnimatedMetricValue(
            value: numericValue,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderRequestCard extends StatelessWidget {
  final String folio;
  final String garment;
  final String clientName;
  final String specs;
  final VoidCallback onAccept;

  const _OrderRequestCard({
    required this.folio,
    required this.garment,
    required this.clientName,
    required this.specs,
    required this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$folio · $clientName',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1D4ED8),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            garment,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            specs,
            style: const TextStyle(fontSize: 13, color: Color(0xFF526077)),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: onAccept,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Gestionar órdenes',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}