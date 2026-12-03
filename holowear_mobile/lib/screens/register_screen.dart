import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'verification_code_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _step = 0;
  String _selectedRole = 'creator'; // 'creator' | 'workshop' | 'client'
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _cityController = TextEditingController();
  final _phoneController = TextEditingController();

  // Campos exclusivos para Taller Textil
  final _workshopNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();
  final Set<String> _selectedSpecialties = {'Upcycling / Parches'};

  final List<String> _availableSpecialties = const [
    'Upcycling / Parches',
    'Confección a medida',
    'Sastrería',
    'Denim pesado',
    'Bordado',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _workshopNameController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String get _roleTitle {
    switch (_selectedRole) {
      case 'workshop':
        return 'Taller Textil';
      case 'client':
        return 'Cliente';
      default:
        return 'Creador';
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF0A1628),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _goToStep2() {
    FocusScope.of(context).unfocus();
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final pwd = _passwordController.text;

    if (name.length < 3) {
      _showSnack('Ingresa tu nombre completo.');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _showSnack('Ingresa un correo electrónico válido.');
      return;
    }
    if (pwd.length < 8 ||
        !RegExp(r'[A-Za-z]').hasMatch(pwd) ||
        !RegExp(r'[0-9]').hasMatch(pwd)) {
      _showSnack('La contraseña debe tener mín. 8 caracteres, letras y números.');
      return;
    }

    setState(() => _step = 1);
  }

  Future<void> _submitRegistration() async {
    FocusScope.of(context).unfocus();
    final city = _cityController.text.trim();
    final phone = _phoneController.text.trim();

    if (city.isEmpty) {
      _showSnack('Ingresa tu ciudad.');
      return;
    }

    Map<String, dynamic>? workshopProfile;
    if (_selectedRole == 'workshop') {
      final wName = _workshopNameController.text.trim();
      final address = _addressController.text.trim();
      if (wName.isEmpty || address.isEmpty) {
        _showSnack('Completa el nombre comercial y la dirección del taller.');
        return;
      }
      workshopProfile = {
        'workshopName': wName,
        'address': address,
        'description': _descriptionController.text.trim(),
        'specialties': _selectedSpecialties.toList(),
        'isAvailable': true,
      };
    }

    setState(() => _isSubmitting = true);
    final res = await AuthService.register(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      role: _selectedRole,
      city: city,
      phone: phone,
      workshopProfile: workshopProfile,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res['success'] == true) {
      _showSnack(res['message'] as String);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => VerificationCodeScreen(
            email: res['email'] as String,
            roleTitle: _roleTitle,
            isPasswordReset: false,
          ),
        ),
      );
    } else {
      _showSnack(res['message'] as String);
    }
  }

  InputDecoration _inputStyle(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
      prefixIcon: Icon(icon, size: 20, color: const Color(0xFF7C8BA1)),
      filled: true,
      fillColor: const Color(0xFFF6F9FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD6E4F5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF1D4ED8), width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 16, 26, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () {
                          if (_step == 1) {
                            setState(() => _step = 0);
                          } else {
                            Navigator.of(context).pop();
                          }
                        },
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFFF6F9FC),
                          side: const BorderSide(color: Color(0xFFD6E4F5)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          size: 20,
                          color: Color(0xFF0A1628),
                        ),
                      ),
                      Text(
                        'Paso ${_step + 1} de 2',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _step == 0 ? 'Crea tu cuenta' : 'Perfil de $_roleTitle',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: Color(0xFF0A1628),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _step == 0
                        ? 'Selecciona cómo participarás en el ecosistema HoloWear.'
                        : 'Completa tu ubicación para conectarte con la red local.',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF526077),
                    ),
                  ),
                  const SizedBox(height: 22),

                  if (_step == 0) ...[
                    Row(
                      children: [
                        Expanded(
                          child: _RoleCard(
                            title: 'Creador',
                            subtitle: 'Escaneo AR y diseño 3D',
                            icon: Icons.view_in_ar_rounded,
                            selected: _selectedRole == 'creator',
                            onTap: () =>
                                setState(() => _selectedRole = 'creator'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _RoleCard(
                            title: 'Taller',
                            subtitle: 'Corte y confección local',
                            icon: Icons.content_cut_rounded,
                            selected: _selectedRole == 'workshop',
                            onTap: () =>
                                setState(() => _selectedRole = 'workshop'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _RoleCard(
                      title: 'Cliente',
                      subtitle: 'Transforma tus prendas con talleres locales',
                      icon: Icons.checkroom_rounded,
                      selected: _selectedRole == 'client',
                      horizontal: true,
                      onTap: () => setState(() => _selectedRole = 'client'),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Nombre completo',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: _inputStyle(
                        'Ej. Sofía Ramírez',
                        Icons.person_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Correo electrónico',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _inputStyle(
                        'correo@ejemplo.com',
                        Icons.mail_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Contraseña',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: _inputStyle(
                        'Mín. 8 caracteres, letras y números',
                        Icons.lock_outline_rounded,
                      ).copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                            color: const Color(0xFF7C8BA1),
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    _PrimaryGradientButton(
                      label: 'Continuar',
                      onPressed: _goToStep2,
                    ),
                  ] else ...[
                    const Text(
                      'Ciudad',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _cityController,
                      textCapitalization: TextCapitalization.words,
                      decoration: _inputStyle(
                        'Ej. León, Guanajuato',
                        Icons.location_on_outlined,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _selectedRole == 'workshop'
                          ? 'Teléfono / WhatsApp del taller'
                          : 'Teléfono (opcional)',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: _inputStyle(
                        '462 000 0000',
                        Icons.phone_outlined,
                      ),
                    ),
                    if (_selectedRole == 'workshop') ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Nombre comercial del taller',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _workshopNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: _inputStyle(
                          'Ej. Taller Textil El Telar',
                          Icons.storefront_outlined,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Dirección del taller',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _addressController,
                        decoration: _inputStyle(
                          'Calle, número y colonia',
                          Icons.map_outlined,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Especialidades',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _availableSpecialties.map((spec) {
                          final active = _selectedSpecialties.contains(spec);
                          return FilterChip(
                            label: Text(spec),
                            selected: active,
                            selectedColor: const Color(0xFFEFF6FF),
                            checkmarkColor: const Color(0xFF1D4ED8),
                            labelStyle: TextStyle(
                              fontSize: 12.5,
                              fontWeight:
                                  active ? FontWeight.w600 : FontWeight.w500,
                              color: active
                                  ? const Color(0xFF1D4ED8)
                                  : const Color(0xFF526077),
                            ),
                            side: BorderSide(
                              color: active
                                  ? const Color(0xFF1D4ED8)
                                  : const Color(0xFFD6E4F5),
                            ),
                            onSelected: (val) {
                              setState(() {
                                if (val) {
                                  _selectedSpecialties.add(spec);
                                } else if (_selectedSpecialties.length > 1) {
                                  _selectedSpecialties.remove(spec);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Descripción breve (opcional)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _descriptionController,
                        maxLines: 2,
                        decoration: _inputStyle(
                          'Maquinaria, experiencia o tiempos de entrega...',
                          Icons.notes_rounded,
                        ),
                      ),
                    ],
                    const SizedBox(height: 26),
                    _PrimaryGradientButton(
                      label: 'Crear cuenta y verificar correo',
                      isLoading: _isSubmitting,
                      onPressed: _submitRegistration,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final bool horizontal;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.horizontal = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEFF6FF) : const Color(0xFFF6F9FC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF1D4ED8) : const Color(0xFFD6E4F5),
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: horizontal
            ? Row(
                children: [
                  Icon(
                    icon,
                    size: 24,
                    color: selected
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFF526077),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 14.5,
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
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    icon,
                    size: 24,
                    color: selected
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFF526077),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0A1628),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      color: Color(0xFF526077),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _PrimaryGradientButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isLoading;

  const _PrimaryGradientButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF1D4ED8), Color(0xFF0284C7)],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E1D4ED8),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}