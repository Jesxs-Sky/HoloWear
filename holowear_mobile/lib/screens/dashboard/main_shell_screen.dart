import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../login_screen.dart';

class MainShellScreen extends StatelessWidget {
  final Map<String, dynamic> user;

  const MainShellScreen({super.key, required this.user});

  String _roleLabel(String? role) {
    switch (role) {
      case 'workshop':
        return 'Taller Textil';
      case 'client':
        return 'Cliente';
      default:
        return 'Creador AR';
    }
  }

  Future<void> _handleLogout(BuildContext context) async {
    await AuthService.logout();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullName = (user['fullName'] ?? 'Usuario').toString();
    final role = (user['role'] ?? 'creator').toString();
    final city = (user['city'] ?? '').toString();

    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFFFFF),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'HoloWear',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0A1628),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () => _handleLogout(context),
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF526077)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F9FC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFD6E4F5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Text(
                  _roleLabel(role),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Hola, $fullName',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0A1628),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Sesión activa en ${city.isNotEmpty ? city : 'HoloWear'} · Conectado a MongoDB.',
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF526077),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}