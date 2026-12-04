import 'package:flutter/material.dart';
import '../../services/workspace_service.dart';
import 'dashboard_widgets.dart';

class CreatorHomeView extends StatelessWidget {
  final String firstName;
  final JsonList projects;
  final VoidCallback onOpenProjects;
  final VoidCallback onStartScan;

  const CreatorHomeView({
    super.key,
    required this.firstName,
    required this.projects,
    required this.onOpenProjects,
    required this.onStartScan,
  });

  @override
  Widget build(BuildContext context) {
    final totalWater = projects.fold<int>(
      0,
      (sum, item) => sum + ((item['water'] as num?)?.toInt() ?? 0),
    );
    final avgRescued = projects.isEmpty
        ? 86
        : (projects.fold<int>(
                  0,
                  (sum, item) =>
                      sum + ((item['rescued'] as num?)?.toInt() ?? 85),
                ) /
                projects.length)
            .round();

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
        const Text(
          'Tu estudio de patronaje AR y suprarreciclaje textil.',
          style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Tela rescatada',
                numericValue: avgRescued.toDouble(),
                suffix: '%',
                accent: const Color(0xFF16A34A),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                label: 'Agua ahorrada',
                numericValue: totalWater.toDouble(),
                suffix: ' L',
                accent: const Color(0xFF0EA5E9),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.view_in_ar_rounded,
                      color: Color(0xFF1D4ED8),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Escáner AR de prendas',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0A1628),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Detecta área útil y simula cortes en 3D antes de usar tijeras.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF526077),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: onStartScan,
                  icon: const Icon(Icons.camera_alt_outlined, size: 19),
                  label: const Text(
                    'Iniciar escaneo AR',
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
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Proyectos recientes',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0A1628),
              ),
            ),
            TextButton(
              onPressed: onOpenProjects,
              child: const Text(
                'Ver todos',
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
        ...projects.take(2).map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ProjectVisualTile(
                  item: item,
                  onTap: () => showDigitalPassportSheet(
                    context,
                    title: (item['title'] ?? 'Prenda AR').toString(),
                    material:
                        (item['material'] ?? 'Textil reciclado').toString(),
                    rescuedPercent: (item['rescued'] as num?)?.toInt() ?? 88,
                    waterSavedLiters: (item['water'] as num?)?.toInt() ?? 2100,
                    folio: (item['id'] ?? 'HW-090').toString(),
                  ),
                ),
              ),
            ),
        const SizedBox(height: 10),
        const LookbookShowcaseCard(),
      ],
    );
  }
}

class CreatorProjectsView extends StatefulWidget {
  final JsonList projects;
  final VoidCallback onStartScan;

  const CreatorProjectsView({
    super.key,
    required this.projects,
    required this.onStartScan,
  });

  @override
  State<CreatorProjectsView> createState() => _CreatorProjectsViewState();
}

class _CreatorProjectsViewState extends State<CreatorProjectsView> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final visible = widget.projects.where((item) {
      if (_filter == 'completed') return item['completed'] == true;
      if (_filter == 'draft') return item['completed'] == false;
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Mis proyectos',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: Color(0xFF0A1628),
              ),
            ),
            TextButton.icon(
              onPressed: widget.onStartScan,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text(
                'Nuevo',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF1D4ED8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        const Text(
          'Toca una pieza para abrir su Pasaporte Digital QR.',
          style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _FilterPill(
              label: 'Todos',
              selected: _filter == 'all',
              onTap: () => setState(() => _filter = 'all'),
            ),
            const SizedBox(width: 8),
            _FilterPill(
              label: 'Borrador',
              selected: _filter == 'draft',
              onTap: () => setState(() => _filter = 'draft'),
            ),
            const SizedBox(width: 8),
            _FilterPill(
              label: 'Terminado',
              selected: _filter == 'completed',
              onTap: () => setState(() => _filter = 'completed'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...visible.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ProjectVisualTile(
              item: item,
              onTap: () => showDigitalPassportSheet(
                context,
                title: (item['title'] ?? 'Prenda AR').toString(),
                material: (item['material'] ?? 'Textil reciclado').toString(),
                rescuedPercent: (item['rescued'] as num?)?.toInt() ?? 88,
                waterSavedLiters: (item['water'] as num?)?.toInt() ?? 2100,
                folio: (item['id'] ?? 'HW-090').toString(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final double numericValue;
  final String suffix;
  final Color accent;

  const _MetricCard({
    required this.label,
    required this.numericValue,
    required this.suffix,
    required this.accent,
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
            label,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF526077)),
          ),
          const SizedBox(height: 6),
          AnimatedMetricValue(
            value: numericValue,
            suffix: suffix,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectVisualTile extends StatelessWidget {
  final JsonMap item;
  final VoidCallback onTap;

  const _ProjectVisualTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final title = (item['title'] ?? '').toString();
    final material = (item['material'] ?? '').toString();
    final thread = (item['threadColor'] ?? 'Índigo').toString();
    final isCompleted = item['completed'] == true;
    final rescued = (item['rescued'] as num?)?.toInt() ?? 85;
    final scrapHint = (item['scrapHint'] ?? '').toString();

    return Material(
      color: const Color(0xFFF6F9FC),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFD6E4F5)),
          ),
          child: Row(
            children: [
              SustainabilityRing(percent: rescued),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0A1628),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isCompleted
                                ? const Color(0xFF16A34A).withAlpha(24)
                                : const Color(0xFFD97706).withAlpha(24),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isCompleted ? 'Terminado' : 'Borrador',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isCompleted
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFB45309),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          material,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF526077),
                          ),
                        ),
                        ThreadSwatchPill(threadName: thread),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      scrapHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1D4ED8) : const Color(0xFFF6F9FC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFF1D4ED8) : const Color(0xFFD6E4F5),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : const Color(0xFF526077),
          ),
        ),
      ),
    );
  }
}