import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../login_screen.dart';
import '../splash_screen.dart';

class MainShellScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const MainShellScreen({super.key, required this.user});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentIndex = 0;
  String _projectFilter = 'Todos';

  // Controladores del Cotizador Interactivo
  final _hoursController = TextEditingController(text: '4.5');
  final _rateController = TextEditingController(text: '120');
  final _suppliesController = TextEditingController(text: '85');
  double _marginPct = 30;

  // Datos iniciales de demostración alineados al esquema Project.js
  final List<_SampleProject> _sampleProjects = const [
    _SampleProject(
      name: 'Chaqueta Denim Patchwork',
      garmentType: 'Chaqueta',
      material: 'Mezclilla 12 oz',
      threadColor: 'Índigo AR',
      threadHex: Color(0xFF1D4ED8),
      status: 'Terminado',
      recycledPct: 85,
      waterSavedL: 2100,
      icon: Icons.checkroom_rounded,
    ),
    _SampleProject(
      name: 'Camisa Lino Oversize',
      garmentType: 'Camisa',
      material: 'Lino / Algodón',
      threadColor: 'Verde Eco',
      threadHex: Color(0xFF16A34A),
      status: 'Borrador',
      recycledPct: 72,
      waterSavedL: 1450,
      icon: Icons.dry_cleaning_rounded,
    ),
    _SampleProject(
      name: 'Pantalón Cargo Re-Cut',
      garmentType: 'Pantalón',
      material: 'Gabardina',
      threadColor: 'Hilo Ocre',
      threadHex: Color(0xFFD97706),
      status: 'Borrador',
      recycledPct: 68,
      waterSavedL: 1800,
      icon: Icons.straighten_rounded,
    ),
    _SampleProject(
      name: 'Bolso Tote Cero Residuos',
      garmentType: 'Accesorio',
      material: 'Retazos Denim',
      threadColor: 'Pespunte Rojo',
      threadHex: Color(0xFFDC2626),
      status: 'Terminado',
      recycledPct: 96,
      waterSavedL: 920,
      icon: Icons.shopping_bag_outlined,
    ),
  ];

  @override
  void dispose() {
    _hoursController.dispose();
    _rateController.dispose();
    _suppliesController.dispose();
    super.dispose();
  }

  String get _fullName => (widget.user['fullName'] ?? 'Usuario').toString();

  String get _firstName {
    final parts = _fullName.trim().split(' ');
    return parts.isNotEmpty && parts.first.isNotEmpty ? parts.first : 'Usuario';
  }

  String get _email => (widget.user['email'] ?? '').toString();
  String get _role => (widget.user['role'] ?? 'creator').toString();
  String get _city => (widget.user['city'] ?? 'Valle de Santiago').toString();
  String get _phone => (widget.user['phone'] ?? '').toString();

  String get _initials {
    final parts = _fullName.trim().split(' ');
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return _firstName.isNotEmpty ? _firstName[0].toUpperCase() : 'H';
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'workshop':
        return 'Taller Textil';
      case 'client':
        return 'Cliente';
      default:
        return 'Creador AR';
    }
  }

  double get _calculatedSuggestedPrice {
    final hours = double.tryParse(_hoursController.text.trim()) ?? 0;
    final rate = double.tryParse(_rateController.text.trim()) ?? 0;
    final supplies = double.tryParse(_suppliesController.text.trim()) ?? 0;
    final baseCost = (hours * rate) + supplies;
    return baseCost * (1 + (_marginPct / 100));
  }

  Future<void> _handleLogout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _openArScannerPreview() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6E4F5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: const Icon(
                      Icons.view_in_ar_rounded,
                      color: Color(0xFF1D4ED8),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Escáner AR y Visión Artificial',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0A1628),
                          ),
                        ),
                        Text(
                          'Motor Python OpenCV · Puerto 5001',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF526077),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F9FC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFD6E4F5)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Flujo de captura listo para conectar:',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0A1628),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      '1. Captura la prenda extendida sobre superficie plana.\n'
                      '2. Detección automática de área útil y desgaste.\n'
                      '3. Proyección de patrones 3D y cálculo de mermas.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: Color(0xFF526077),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text(
                          'Siguiente paso: conectar endpoint POST /api/projects y cámara AR.',
                        ),
                        backgroundColor: const Color(0xFF0A1628),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.camera_alt_outlined, size: 19),
                  label: const Text(
                    'Preparar captura de prenda',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showNotificationsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD6E4F5),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Notificaciones del Taller',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0A1628),
              ),
            ),
            const SizedBox(height: 14),
            _NotificationTile(
              icon: Icons.verified_outlined,
              iconColor: const Color(0xFF16A34A),
              title: 'Cuenta verificada correctamente',
              subtitle: 'Tu correo $_email está activo en MongoDB.',
            ),
            const SizedBox(height: 10),
            const _NotificationTile(
              icon: Icons.auto_awesome_outlined,
              iconColor: Color(0xFF1D4ED8),
              title: 'Módulo Cero Residuos disponible',
              subtitle:
                  'Aprovecha retazos mayores a 10×10 cm en moldes secundarios.',
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeTab(),
      _buildProjectsTab(),
      _buildQuoteTab(),
      _buildProfileTab(),
    ];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFFFFFFF),
      appBar: _buildTopAppBar(),
      drawer: _buildNavigationDrawer(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: IndexedStack(
              index: _currentIndex,
              children: pages,
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  PreferredSizeWidget _buildTopAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFFFFFFFF),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: const Color(0xFFE8F0FA)),
      ),
      leading: IconButton(
        tooltip: 'Menú principal',
        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        icon: const Icon(Icons.menu_rounded, color: Color(0xFF0A1628)),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BrandEmblem(size: 24),
          const SizedBox(width: 10),
          const Text(
            'HoloWear',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Text(
              _roleLabel(_role),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1D4ED8),
              ),
            ),
          ),
        ],
      ),
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              tooltip: 'Notificaciones',
              onPressed: _showNotificationsSheet,
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: Color(0xFF0A1628),
              ),
            ),
            Positioned(
              top: 13,
              right: 13,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: const Color(0xFF0EA5E9),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(right: 14, left: 2),
          child: GestureDetector(
            onTap: () => setState(() => _currentIndex = 3),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF0A1628),
              child: Text(
                _initials,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavigationDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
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
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: const Color(0xFF1D4ED8),
                        child: Text(
                          _initials,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0A1628),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF526077),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: Color(0xFF526077),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _city,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF526077),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Verificado',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF15803D),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _DrawerItem(
                    icon: Icons.grid_view_rounded,
                    label: 'Panel Principal',
                    selected: _currentIndex == 0,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 0);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.checkroom_rounded,
                    label: 'Mis Proyectos Textiles',
                    selected: _currentIndex == 1,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 1);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.view_in_ar_rounded,
                    label: 'Escáner AR y Corte 3D',
                    selected: false,
                    onTap: () {
                      Navigator.pop(context);
                      _openArScannerPreview();
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.calculate_outlined,
                    label: 'Cotizador B2B / B2C',
                    selected: _currentIndex == 2,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 2);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.recycling_rounded,
                    label: 'Inventario de Retazos',
                    selected: false,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 0);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.qr_code_2_rounded,
                    label: 'Pasaportes Digitales QR',
                    selected: false,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 1);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.person_outline_rounded,
                    label: 'Perfil y Configuración',
                    selected: _currentIndex == 3,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _currentIndex = 3);
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE8F0FA)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: _handleLogout,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text(
                    'Cerrar sesión',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFFECACA)),
                    backgroundColor: const Color(0xFFFEF2F2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFFFFFF),
        border: Border(top: BorderSide(color: Color(0xFFE8F0FA))),
      ),
      child: NavigationBar(
        height: 68,
        backgroundColor: const Color(0xFFFFFFFF),
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFFDBEAFE),
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined, color: Color(0xFF526077)),
            selectedIcon:
                Icon(Icons.grid_view_rounded, color: Color(0xFF1D4ED8)),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.checkroom_outlined, color: Color(0xFF526077)),
            selectedIcon:
                Icon(Icons.checkroom_rounded, color: Color(0xFF1D4ED8)),
            label: 'Proyectos',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined, color: Color(0xFF526077)),
            selectedIcon:
                Icon(Icons.calculate_rounded, color: Color(0xFF1D4ED8)),
            label: 'Cotizador',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded, color: Color(0xFF526077)),
            selectedIcon: Icon(Icons.person_rounded, color: Color(0xFF1D4ED8)),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // PESTAÑA 0: DASHBOARD PRINCIPAL (INICIO)
  // ===========================================================================
  Widget _buildHomeTab() {
    final isWorkshop = _role == 'workshop';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hola, $_firstName',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        color: Color(0xFF0A1628),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isWorkshop
                          ? 'Gestiona fichas técnicas y órdenes en $_city'
                          : 'Mesa de suprarreciclaje textil · $_city',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF526077),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0A1628), Color(0xFF1D4ED8)],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x241D4ED8),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(24),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white.withAlpha(45)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.view_in_ar_rounded,
                            size: 14,
                            color: Color(0xFF7DD3FC),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'VISIÓN ARTIFICIAL + AR',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: Color(0xFFE0F2FE),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  isWorkshop
                      ? 'Revisa patrones listos para corte'
                      : 'Escanea una prenda y traza tu patrón sin riesgo',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isWorkshop
                      ? 'Consulta medidas exactas, color de hilo y entregas locales.'
                      : 'Detecta el área útil de la tela, simula cortes 3D y aprovecha retazos.',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Color(0xFFCBD5E1),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: _openArScannerPreview,
                    icon: Icon(
                      isWorkshop
                          ? Icons.content_cut_rounded
                          : Icons.camera_alt_rounded,
                      size: 19,
                    ),
                    label: Text(
                      isWorkshop
                          ? 'Ver cola de confección'
                          : 'Escanear Nueva Prenda',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF0A1628),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: _MetricCard(
                  label: 'Tela rescatada',
                  value: '85%',
                  accentColor: Color(0xFF16A34A),
                  bgTint: Color(0xFFF0FDF4),
                  borderTint: Color(0xFFBBF7D0),
                  icon: Icons.eco_outlined,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: _MetricCard(
                  label: 'Agua ahorrada',
                  value: '2,100 L',
                  accentColor: Color(0xFF0284C7),
                  bgTint: Color(0xFFF0F9FF),
                  borderTint: Color(0xFFBAE6FD),
                  icon: Icons.water_drop_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  label: 'Proyectos',
                  value: '${_sampleProjects.length}',
                  accentColor: const Color(0xFF1D4ED8),
                  bgTint: const Color(0xFFEFF6FF),
                  borderTint: const Color(0xFFBFDBFE),
                  icon: Icons.layers_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.auto_fix_high_rounded,
                    size: 20,
                    color: Color(0xFFB45309),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Algoritmo Cero Residuos',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF78350F),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '3 retazos > 10×10 cm detectados (Parches, Bolsillo y Estuche).',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Proyectos Activos',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0A1628),
                    ),
                  ),
                  Text(
                    'Vista previa · Listo para enlazar con MongoDB',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF526077),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => setState(() => _currentIndex = 1),
                child: const Text(
                  'Ver todos',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _sampleProjects.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.84,
            ),
            itemBuilder: (context, index) {
              final project = _sampleProjects[index];
              return _ProjectGridCard(
                project: project,
                onTap: () => setState(() => _currentIndex = 1),
              );
            },
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // PESTAÑA 1: PROYECTOS TEXTILES
  // ===========================================================================
  Widget _buildProjectsTab() {
    final filters = ['Todos', 'Borrador', 'Terminado'];
    final filtered = _projectFilter == 'Todos'
        ? _sampleProjects
        : _sampleProjects
            .where((p) => p.status == _projectFilter)
            .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mis Proyectos',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Fichas técnicas, trazos 3D y pasaportes QR de tus prendas.',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
          ),
          const SizedBox(height: 16),
          Row(
            children: filters.map((filter) {
              final selected = _projectFilter == filter;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(filter),
                  selected: selected,
                  onSelected: (_) => setState(() => _projectFilter = filter),
                  selectedColor: const Color(0xFF1D4ED8),
                  backgroundColor: const Color(0xFFF6F9FC),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : const Color(0xFF526077),
                  ),
                  side: BorderSide(
                    color: selected
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFFD6E4F5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          ...filtered.map((project) {
            final isDone = project.status == 'Terminado';
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F9FC),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFD6E4F5)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFD6E4F5)),
                    ),
                    child: Icon(
                      project.icon,
                      color: project.threadHex,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          project.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0A1628),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${project.material} · Puntada ${project.threadColor}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF526077),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${project.recycledPct}% tela rescatada · ${project.waterSavedL} L agua',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF16A34A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDone
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      project.status,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isDone
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ===========================================================================
  // PESTAÑA 2: COTIZADOR B2B / B2C
  // ===========================================================================
  Widget _buildQuoteTab() {
    final suggestedPrice = _calculatedSuggestedPrice;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cotizador Textil',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Calcula el precio sugerido de confección y suprarreciclaje en MXN.',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F9FC),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFD6E4F5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _QuoteField(
                  label: 'Horas invertidas de confección',
                  controller: _hoursController,
                  suffix: 'hrs',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                _QuoteField(
                  label: 'Tarifa por hora de taller',
                  controller: _rateController,
                  suffix: 'MXN/h',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                _QuoteField(
                  label: 'Costo extra de insumos (hilos, cierres, botones)',
                  controller: _suppliesController,
                  suffix: 'MXN',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Margen de ganancia',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0A1628),
                      ),
                    ),
                    Text(
                      '${_marginPct.round()}%',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _marginPct,
                  min: 10,
                  max: 80,
                  divisions: 14,
                  activeColor: const Color(0xFF1D4ED8),
                  inactiveColor: const Color(0xFFD6E4F5),
                  onChanged: (v) => setState(() => _marginPct = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Precio Sugerido de Venta',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E40AF),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Incluye mano de obra, insumos y margen',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF526077),
                      ),
                    ),
                  ],
                ),
                Text(
                  '\$${suggestedPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // PESTAÑA 3: PERFIL DE USUARIO / TALLER
  // ===========================================================================
  Widget _buildProfileTab() {
    final workshopProfile = widget.user['workshopProfile'] is Map
        ? Map<String, dynamic>.from(widget.user['workshopProfile'] as Map)
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F9FC),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFD6E4F5)),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: const Color(0xFF1D4ED8),
                  child: Text(
                    _initials,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _fullName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A1628),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _email,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF526077),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(
                      label: Text(_roleLabel(_role)),
                      backgroundColor: const Color(0xFFEFF6FF),
                      labelStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D4ED8),
                      ),
                      side: const BorderSide(color: Color(0xFFBFDBFE)),
                    ),
                    Chip(
                      label: Text(_city),
                      backgroundColor: Colors.white,
                      labelStyle: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF0A1628),
                      ),
                      side: const BorderSide(color: Color(0xFFD6E4F5)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_phone.isNotEmpty) ...[
            const SizedBox(height: 14),
            _ProfileInfoRow(
              icon: Icons.phone_outlined,
              label: 'Teléfono de contacto',
              value: _phone,
            ),
          ],
          if (workshopProfile != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F9FC),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFD6E4F5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ficha del Taller Textil',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0A1628),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Nombre: ${workshopProfile['workshopName'] ?? 'Sin definir'}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF526077),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Dirección: ${workshopProfile['address'] ?? 'Sin definir'}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF526077),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _handleLogout,
              icon: const Icon(Icons.logout_rounded, size: 19),
              label: const Text(
                'Cerrar sesión en este dispositivo',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                side: const BorderSide(color: Color(0xFFFECACA)),
                backgroundColor: const Color(0xFFFEF2F2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// MODELO Y COMPONENTES AUXILIARES LIMPIOS
// =============================================================================

class _SampleProject {
  final String name;
  final String garmentType;
  final String material;
  final String threadColor;
  final Color threadHex;
  final String status;
  final int recycledPct;
  final int waterSavedL;
  final IconData icon;

  const _SampleProject({
    required this.name,
    required this.garmentType,
    required this.material,
    required this.threadColor,
    required this.threadHex,
    required this.status,
    required this.recycledPct,
    required this.waterSavedL,
    required this.icon,
  });
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Color accentColor;
  final Color bgTint;
  final Color borderTint;
  final IconData icon;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.accentColor,
    required this.bgTint,
    required this.borderTint,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderTint),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accentColor),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Color(0xFF526077),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectGridCard extends StatelessWidget {
  final _SampleProject project;
  final VoidCallback onTap;

  const _ProjectGridCard({
    required this.project,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = project.status == 'Terminado';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F9FC),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFD6E4F5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        project.icon,
                        size: 40,
                        color: project.threadHex,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isDone
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          project.status,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isDone
                                ? const Color(0xFF15803D)
                                : const Color(0xFFB45309),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              project.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0A1628),
              ),
            ),
            const SizedBox(height: 3),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: project.threadHex,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    project.material,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF526077),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFEFF6FF) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        dense: true,
        leading: Icon(
          icon,
          size: 20,
          color: selected ? const Color(0xFF1D4ED8) : const Color(0xFF526077),
        ),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? const Color(0xFF1D4ED8) : const Color(0xFF0A1628),
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

class _QuoteField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String suffix;
  final ValueChanged<String> onChanged;

  const _QuoteField({
    required this.label,
    required this.controller,
    required this.suffix,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF526077),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: onChanged,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0A1628),
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            suffixText: suffix,
            suffixStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF526077),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFD6E4F5)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF1D4ED8),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F9FC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6E4F5)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF1D4ED8)),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF526077)),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0A1628),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _NotificationTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F9FC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD6E4F5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A1628),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF526077),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}