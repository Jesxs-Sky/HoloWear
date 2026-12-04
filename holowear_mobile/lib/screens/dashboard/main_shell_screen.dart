import 'dart:ui';
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../services/workspace_service.dart' hide JsonMap;
import '../forgot_password_screen.dart';
import '../login_screen.dart';
import '../splash_screen.dart';
import 'ar_scan_flow_screen.dart';
import 'client_home_view.dart';
import 'creator_home_view.dart';
import 'dashboard_widgets.dart';
import 'quote_calculator_view.dart';
import 'workshop_home_view.dart';

class MainShellScreen extends StatefulWidget {
  final JsonMap user;

  const MainShellScreen({super.key, required this.user});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
  bool _hasUnreadNotifications = true;

  JsonList _projects = [];
  JsonList _orders = [];

  late String _city;
  late String _phone;
  late String _workshopName;
  late String _workshopAddress;

  String get _role => (widget.user['role'] ?? 'creator').toString();
  String get _fullName => (widget.user['fullName'] ?? 'Usuario').toString();
  String get _firstName => _fullName.trim().split(' ').first;
  String get _email => (widget.user['email'] ?? '').toString();

  String get _initials {
    final parts = _fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'HW';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  JsonMap get _workshopProfile {
    final raw = widget.user['workshopProfile'];
    if (raw is JsonMap) return raw;
    if (raw is Map) return JsonMap.from(raw);
    return {};
  }

  @override
  void initState() {
    super.initState();
    _city = (widget.user['city'] ?? 'Valle de Santiago').toString();
    _phone = (widget.user['phone'] ?? '').toString();
    _workshopName =
        (_workshopProfile['workshopName'] ?? _fullName).toString();
    _workshopAddress = (_workshopProfile['address'] ?? '').toString();
    _refreshWorkspaceData();
  }

  Future<void> _refreshWorkspaceData() async {
    final loadedProjects = await WorkspaceService.loadProjects();
    final loadedOrders = await WorkspaceService.loadOrders();
    if (!mounted) return;
    setState(() {
      _projects = loadedProjects;
      _orders = loadedOrders;
    });
  }

  Future<void> _openArScanner() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ArScanFlowScreen()),
    );
    if (created == true) {
      await _refreshWorkspaceData();
      setState(() => _selectedIndex = 1);
    }
  }

  String get _roleBadge {
    switch (_role) {
      case 'workshop':
        return 'Taller Textil';
      case 'client':
        return 'Cliente';
      default:
        return 'Creador AR';
    }
  }

  Future<void> _confirmAndLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFFFFF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          '¿Cerrar sesión?',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0A1628),
          ),
        ),
        content: const Text(
          'Tendrás que ingresar de nuevo tu correo y contraseña para entrar a HoloWear.',
          style: TextStyle(fontSize: 14, color: Color(0xFF526077)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancelar',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF526077),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Sí, cerrar sesión',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _showNotificationsSheet() {
    setState(() => _hasUnreadNotifications = false);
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
                    'Notificaciones',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0A1628),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _NotificationRow(
                    icon: Icons.verified_rounded,
                    color: const Color(0xFF16A34A),
                    title: 'Cuenta verificada activa',
                    subtitle: 'Tu perfil $_roleBadge está listo en HoloWear.',
                  ),
                  const SizedBox(height: 10),
                  const _NotificationRow(
                    icon: Icons.view_in_ar_rounded,
                    color: Color(0xFF1D4ED8),
                    title: 'Escáner AR y Simulación 3D listos',
                    subtitle:
                        'Usa el botón central de la barra inferior para iniciar.',
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1D4ED8),
                        side: const BorderSide(color: Color(0xFFBFDBFE)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cerrar'),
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

  void _showEditProfileSheet() {
    final cityCtrl = TextEditingController(text: _city);
    final phoneCtrl = TextEditingController(text: _phone);
    final wsNameCtrl = TextEditingController(text: _workshopName);
    final wsAddrCtrl = TextEditingController(text: _workshopAddress);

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
                const Text(
                  'Editar información',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A1628),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: cityCtrl,
                  decoration: InputDecoration(
                    labelText: 'Ciudad',
                    filled: true,
                    fillColor: const Color(0xFFF6F9FC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Teléfono / WhatsApp',
                    filled: true,
                    fillColor: const Color(0xFFF6F9FC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                if (_role == 'workshop') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: wsNameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Nombre del taller',
                      filled: true,
                      fillColor: const Color(0xFFF6F9FC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: wsAddrCtrl,
                    decoration: InputDecoration(
                      labelText: 'Dirección o zona',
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
                    onPressed: () {
                      setState(() {
                        _city = cityCtrl.text.trim();
                        _phone = phoneCtrl.text.trim();
                        if (_role == 'workshop') {
                          _workshopName = wsNameCtrl.text.trim();
                          _workshopAddress = wsAddrCtrl.text.trim();
                        }
                      });
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Datos actualizados.'),
                          backgroundColor: const Color(0xFF15803D),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Guardar cambios',
                      style: TextStyle(fontWeight: FontWeight.w600),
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

  List<_NavTabSpec> _navTabsForRole() {
    if (_role == 'workshop') {
      return const [
        _NavTabSpec(
            Icons.storefront_outlined, Icons.storefront_rounded, 'Taller'),
        _NavTabSpec(
            Icons.content_cut_outlined, Icons.content_cut_rounded, 'Órdenes'),
        _NavTabSpec(
            Icons.calculate_outlined, Icons.calculate_rounded, 'Cotizador'),
        _NavTabSpec(
            Icons.person_outline_rounded, Icons.person_rounded, 'Atelier'),
      ];
    }
    if (_role == 'client') {
      return const [
        _NavTabSpec(Icons.home_outlined, Icons.home_rounded, 'Inicio'),
        _NavTabSpec(
            Icons.storefront_outlined, Icons.storefront_rounded, 'Talleres'),
        _NavTabSpec(
            Icons.qr_code_2_outlined, Icons.qr_code_2_rounded, 'Prendas'),
        _NavTabSpec(
            Icons.person_outline_rounded, Icons.person_rounded, 'Perfil'),
      ];
    }
    return const [
      _NavTabSpec(Icons.home_outlined, Icons.home_rounded, 'Inicio'),
      _NavTabSpec(Icons.layers_outlined, Icons.layers_rounded, 'Proyectos'),
      _NavTabSpec(
          Icons.calculate_outlined, Icons.calculate_rounded, 'Cotizador'),
      _NavTabSpec(Icons.person_outline_rounded, Icons.person_rounded, 'Perfil'),
    ];
  }

  List<Widget> _pagesForRole() {
    final profilePage = _buildProfilePage();

    if (_role == 'workshop') {
      return [
        WorkshopHomeView(
          workshopName: _workshopName,
          orders: _orders,
          onOpenOrders: () => setState(() => _selectedIndex = 1),
        ),
        WorkshopOrdersView(
          orders: _orders,
          onOrdersChanged: (updated) async {
            setState(() => _orders = updated);
          },
        ),
        const QuoteCalculatorView(isWorkshop: true),
        profilePage,
      ];
    }

    if (_role == 'client') {
      return [
        ClientHomeView(
          firstName: _firstName,
          city: _city,
          orders: _orders,
          onOpenWorkshops: () => setState(() => _selectedIndex = 1),
          onOpenGarments: () => setState(() => _selectedIndex = 2),
        ),
        ClientWorkshopsView(
          city: _city,
          clientName: _fullName,
          onOrderCreated: _refreshWorkspaceData,
        ),
        ClientGarmentsView(orders: _orders),
        profilePage,
      ];
    }

    return [
      CreatorHomeView(
        firstName: _firstName,
        projects: _projects,
        onOpenProjects: () => setState(() => _selectedIndex = 1),
        onStartScan: _openArScanner,
      ),
      CreatorProjectsView(
        projects: _projects,
        onStartScan: _openArScanner,
      ),
      const QuoteCalculatorView(isWorkshop: false),
      profilePage,
    ];
  }

  Widget _buildFloatingNavBar(List<_NavTabSpec> tabs) {
    final centerIcon = _role == 'workshop'
        ? Icons.content_cut_rounded
        : (_role == 'client'
            ? Icons.add_business_rounded
            : Icons.view_in_ar_rounded);
    final centerTooltip = _role == 'workshop'
        ? 'Órdenes activas'
        : (_role == 'client' ? 'Buscar taller' : 'Escanear prenda AR');

    void onCenterTap() {
      if (_role == 'workshop') {
        setState(() => _selectedIndex = 1);
      } else if (_role == 'client') {
        setState(() => _selectedIndex = 1);
      } else {
        _openArScanner();
      }
    }

    Widget buildTabItem(int index) {
      final tab = tabs[index];
      final selected = _selectedIndex == index;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _selectedIndex = index),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? tab.activeIcon : tab.icon,
                  size: 22,
                  color: selected
                      ? const Color(0xFF1D4ED8)
                      : const Color(0xFF64748B),
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  height: 68,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF).withAlpha(232),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1C1D4ED8),
                        blurRadius: 24,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      buildTabItem(0),
                      buildTabItem(1),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Tooltip(
                          message: centerTooltip,
                          child: GestureDetector(
                            onTap: onCenterTap,
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF1D4ED8),
                                    Color(0xFF0EA5E9),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x401D4ED8),
                                    blurRadius: 12,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Icon(
                                centerIcon,
                                color: Colors.white,
                                size: 23,
                              ),
                            ),
                          ),
                        ),
                      ),
                      buildTabItem(2),
                      buildTabItem(3),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(List<_NavTabSpec> tabs) {
    return Drawer(
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(26)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F9FC),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFD6E4F5)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFF1D4ED8),
                    child: Text(
                      _initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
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
                          '$_roleBadge · $_city',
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
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 6),
              child: Text(
                'NAVEGACIÓN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
            ...List.generate(tabs.length, (i) {
              final item = tabs[i];
              final selected = _selectedIndex == i;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                child: ListTile(
                  selected: selected,
                  selectedTileColor: const Color(0xFFEFF6FF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: Icon(
                    selected ? item.activeIcon : item.icon,
                    size: 21,
                    color: selected
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFF526077),
                  ),
                  title: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? const Color(0xFF1D4ED8)
                          : const Color(0xFF0A1628),
                    ),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    setState(() => _selectedIndex = i);
                  },
                ),
              );
            }),
            const Divider(height: 24, indent: 20, endIndent: 20),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text(
                'HERRAMIENTAS CIRCULARES',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const Icon(
                Icons.view_in_ar_rounded,
                size: 21,
                color: Color(0xFF1D4ED8),
              ),
              title: const Text(
                'Escáner AR y Simulación 3D',
                style: TextStyle(fontSize: 14, color: Color(0xFF0A1628)),
              ),
              onTap: () {
                Navigator.of(context).pop();
                _openArScanner();
              },
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const Icon(
                Icons.eco_outlined,
                size: 21,
                color: Color(0xFF16A34A),
              ),
              title: const Text(
                'Mermas Cero Residuos',
                style: TextStyle(fontSize: 14, color: Color(0xFF0A1628)),
              ),
              onTap: () {
                Navigator.of(context).pop();
                showZeroWasteSheet(context);
              },
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const Icon(
                Icons.qr_code_2_rounded,
                size: 21,
                color: Color(0xFF0EA5E9),
              ),
              title: const Text(
                'Pasaportes Digitales QR',
                style: TextStyle(fontSize: 14, color: Color(0xFF0A1628)),
              ),
              onTap: () {
                Navigator.of(context).pop();
                showDigitalPassportSheet(
                  context,
                  title: 'Chaqueta Denim Patchwork',
                  material: 'Mezclilla reciclada · Trazabilidad activa',
                  rescuedPercent: 88,
                  waterSavedLiters: 2150,
                  folio: 'HW-088',
                );
              },
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  _confirmAndLogout();
                },
                icon: const Icon(Icons.logout_rounded, size: 19),
                label: const Text(
                  'Cerrar sesión',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB91C1C),
                  side: const BorderSide(color: Color(0xFFFECACA)),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfilePage() {
    final isWorkshop = _role == 'workshop';
    final specialties = (_workshopProfile['specialties'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
      children: [
        GlassCard(
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1D4ED8), Color(0xFF0EA5E9)],
                      ),
                    ),
                    child: Text(
                      _initials,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _fullName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0A1628),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _email,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF526077),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _roleBadge,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1D4ED8),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.verified_rounded,
                              size: 15,
                              color: Color(0xFF16A34A),
                            ),
                            const SizedBox(width: 3),
                            const Text(
                              'Verificada',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF15803D),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 26, color: Color(0xFFD6E4F5)),
              Row(
                children: [
                  Expanded(
                    child: _ProfileMiniStat(
                      value: isWorkshop
                          ? '${_orders.length}'
                          : (_role == 'client'
                              ? '${_orders.length}'
                              : '${_projects.length}'),
                      label: isWorkshop ? 'Órdenes' : 'Prendas',
                    ),
                  ),
                  Expanded(
                    child: _ProfileMiniStat(
                      value: isWorkshop ? '4.9 ★' : '88%',
                      label: isWorkshop ? 'Calificación' : 'Rescate',
                    ),
                  ),
                  Expanded(
                    child: _ProfileMiniStat(
                      value: _city.isNotEmpty ? _city : 'México',
                      label: 'Ubicación',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF6F9FC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFD6E4F5)),
          ),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.edit_location_alt_outlined,
                  color: Color(0xFF1D4ED8),
                ),
                title: const Text(
                  'Ubicación y contacto',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0A1628),
                  ),
                ),
                subtitle: Text(
                  _phone.isNotEmpty ? '$_city · $_phone' : _city,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF526077),
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF526077),
                ),
                onTap: _showEditProfileSheet,
              ),
              if (isWorkshop) ...[
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(
                    Icons.storefront_outlined,
                    color: Color(0xFF1D4ED8),
                  ),
                  title: Text(
                    _workshopName,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0A1628),
                    ),
                  ),
                  subtitle: Text(
                    _workshopAddress.isNotEmpty
                        ? _workshopAddress
                        : 'Configura la dirección de entrega',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF526077),
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF526077),
                  ),
                  onTap: _showEditProfileSheet,
                ),
                if (specialties.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: specialties
                            .map(
                              (s) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFFFF),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFFD6E4F5),
                                  ),
                                ),
                                child: Text(
                                  s,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1D4ED8),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
              ],
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(
                  Icons.lock_reset_rounded,
                  color: Color(0xFF1D4ED8),
                ),
                title: const Text(
                  'Cambiar contraseña',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0A1628),
                  ),
                ),
                subtitle: const Text(
                  'Solicitar código de verificación por correo',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF526077)),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF526077),
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ForgotPasswordScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            onPressed: _confirmAndLogout,
            icon: const Icon(Icons.logout_rounded, size: 19),
            label: const Text(
              'Cerrar sesión',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB91C1C),
              backgroundColor: const Color(0xFFFEF2F2),
              side: const BorderSide(color: Color(0xFFFECACA)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _navTabsForRole();
    final pages = _pagesForRole();
    final safeIndex = _selectedIndex.clamp(0, pages.length - 1);

    return Scaffold(
      key: _scaffoldKey,
      extendBody: true,
      backgroundColor: const Color(0xFFFFFFFF),
      drawer: _buildDrawer(tabs),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFFFFF),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Menú',
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          icon: const Icon(
            Icons.menu_rounded,
            color: Color(0xFF0A1628),
            size: 24,
          ),
        ),
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandEmblem(size: 22),
            SizedBox(width: 8),
            Text(
              'HoloWear',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: Color(0xFF0A1628),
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
                  size: 23,
                ),
              ),
              if (_hasUnreadNotifications)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF1D4ED8),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: GestureDetector(
              onTap: () => setState(() => _selectedIndex = pages.length - 1),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: const Color(0xFFEFF6FF),
                child: Text(
                  _initials,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned(
            top: -80,
            left: -60,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF1D4ED8).withAlpha(28),
                      const Color(0xFF1D4ED8).withAlpha(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -90,
            right: -60,
            child: IgnorePointer(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF0EA5E9).withAlpha(30),
                      const Color(0xFF0EA5E9).withAlpha(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.02),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey('$_role-$safeIndex'),
                  child: pages[safeIndex],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildFloatingNavBar(tabs),
    );
  }
}

class _NavTabSpec {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavTabSpec(this.icon, this.activeIcon, this.label);
}

class _ProfileMiniStat extends StatelessWidget {
  final String value;
  final String label;

  const _ProfileMiniStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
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
          label,
          style: const TextStyle(fontSize: 11.5, color: Color(0xFF526077)),
        ),
      ],
    );
  }
}

class _NotificationRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _NotificationRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F9FC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6E4F5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A1628),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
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