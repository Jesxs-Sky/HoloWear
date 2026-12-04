import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'splash_screen.dart';
import 'verification_code_screen.dart';

class _RoleOption {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  const _RoleOption({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _cityController = TextEditingController(text: 'Valle de Santiago');
  final _phoneController = TextEditingController();
  final _workshopNameController = TextEditingController();
  final _workshopAddressController = TextEditingController();

  int _step = 0;
  String _selectedRole = 'creator';
  bool _obscurePassword = true;
  bool _acceptedTerms = false;
  bool _isSubmitting = false;

  final List<String> _availableSpecialties = const [
    'Denim',
    'Patchwork',
    'Bordado',
    'Sastrería',
    'Zurcido',
  ];
  final Set<String> _selectedSpecialties = {'Denim', 'Patchwork'};

  final List<_RoleOption> _roles = const [
    _RoleOption(
      id: 'creator',
      title: 'Creador',
      subtitle: 'Diseña patrones 3D y escanea prendas',
      icon: Icons.view_in_ar_rounded,
    ),
    _RoleOption(
      id: 'workshop',
      title: 'Taller Textil',
      subtitle: 'Confecciona órdenes locales',
      icon: Icons.content_cut_rounded,
    ),
    _RoleOption(
      id: 'client',
      title: 'Cliente',
      subtitle: 'Transforma tus prendas en desuso',
      icon: Icons.eco_outlined,
    ),
  ];

  static final RegExp _emailRegex =
      RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,4}$');
  static final RegExp _strongPasswordRegex =
      RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{8,}$');

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _workshopNameController.dispose();
    _workshopAddressController.dispose();
    super.dispose();
  }

  double get _passwordStrength {
    final p = _passwordController.text;
    if (p.isEmpty) return 0;
    double score = 0;
    if (p.length >= 8) score += 0.4;
    if (RegExp(r'[A-Za-z]').hasMatch(p)) score += 0.3;
    if (RegExp(r'\d').hasMatch(p)) score += 0.3;
    return score.clamp(0.0, 1.0);
  }

  Color get _passwordStrengthColor {
    final s = _passwordStrength;
    if (s < 0.4) return const Color(0xFFDC2626);
    if (s < 1.0) return const Color(0xFFD97706);
    return const Color(0xFF16A34A);
  }

  String get _passwordStrengthLabel {
    final s = _passwordStrength;
    if (s == 0) return 'Mínimo 8 caracteres, letras y números';
    if (s < 0.4) return 'Contraseña débil';
    if (s < 1.0) return 'Seguridad media';
    return 'Contraseña segura';
  }

  String get _selectedRoleTitle {
    return _roles.firstWhere((r) => r.id == _selectedRole).title;
  }

  void _goNextStep() {
    FocusScope.of(context).unfocus();
    if (!_step1Key.currentState!.validate()) return;
    setState(() => _step = 1);
  }

  Future<void> _submitRegistration() async {
    FocusScope.of(context).unfocus();
    if (_isSubmitting || !_step2Key.currentState!.validate()) return;

    if (_selectedRole == 'workshop' && _selectedSpecialties.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Selecciona al menos una especialidad textil.'),
          backgroundColor: const Color(0xFFB91C1C),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Debes aceptar los términos y aviso de privacidad.'),
          backgroundColor: const Color(0xFFB91C1C),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final email = _emailController.text.trim();
    final result = await AuthService.register(
      fullName: _nameController.text.trim(),
      email: email,
      password: _passwordController.text,
      role: _selectedRole,
      city: _cityController.text.trim(),
      phone: _phoneController.text.trim(),
      workshopProfile: _selectedRole == 'workshop'
          ? {
              'workshopName': _workshopNameController.text.trim(),
              'address': _workshopAddressController.text.trim(),
              'specialties': _selectedSpecialties.toList(),
            }
          : null,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['ok'] == true) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => VerificationCodeScreen(
            email: email,
            roleLabel: _selectedRoleTitle,
          ),
        ),
      );
      return;
    }

    final message =
        (result['message'] ?? 'No se pudo completar el registro').toString();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFB91C1C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
      prefixIcon: Icon(icon, size: 19, color: const Color(0xFF7C8BA1)),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF6F9FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD6E4F5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF1D4ED8), width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFDC2626)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWorkshop = _selectedRole == 'workshop';

    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: Stack(
        children: [
          Positioned(
            top: -80,
            left: -60,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF1D4ED8).withAlpha(36),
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
                width: 270,
                height: 270,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF0EA5E9).withAlpha(38),
                      const Color(0xFF0EA5E9).withAlpha(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 20, 4),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          if (_step == 1) {
                            setState(() => _step = 0);
                          } else {
                            Navigator.of(context).pop();
                          }
                        },
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 19,
                          color: Color(0xFF0A1628),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Paso ${_step + 1} de 2 · ${_step == 0 ? 'Cuenta y perfil' : 'Ubicación y detalles'}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF526077),
                          ),
                        ),
                      ),
                      const BrandEmblem(size: 32),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _step == 0 ? 0.5 : 1.0,
                      minHeight: 4,
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFFFF).withAlpha(208),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: const Color(0xFFBFDBFE).withAlpha(190),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x121D4ED8),
                                    blurRadius: 24,
                                    offset: Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: _step == 0
                                  ? _buildStepOne()
                                  : _buildStepTwo(isWorkshop),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepOne() {
    return Form(
      key: _step1Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Crea tu cuenta HoloWear',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Elige cómo participarás en la red de suprarreciclaje textil.',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
          ),
          const SizedBox(height: 18),
          const Text(
            '¿Cómo vas a usar HoloWear?',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 8),
          ..._roles.map((role) {
            final selected = _selectedRole == role.id;
            return GestureDetector(
              onTap: () => setState(() => _selectedRole = role.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFFEFF6FF)
                      : const Color(0xFFF6F9FC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFFD6E4F5),
                    width: selected ? 1.6 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      role.icon,
                      size: 21,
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
                            role.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? const Color(0xFF1D4ED8)
                                  : const Color(0xFF0A1628),
                            ),
                          ),
                          Text(
                            role.subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF526077),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 19,
                      color: selected
                          ? const Color(0xFF1D4ED8)
                          : const Color(0xFF94A3B8),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          const Text(
            'Nombre completo',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            validator: (v) => (v ?? '').trim().length < 3
                ? 'Ingresa tu nombre completo'
                : null,
            decoration: _fieldDecoration(
              hint: 'Ej. María Fernanda López',
              icon: Icons.person_outline_rounded,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Correo electrónico',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              final text = (v ?? '').trim();
              if (text.isEmpty) return 'Ingresa tu correo';
              if (!_emailRegex.hasMatch(text)) return 'Correo no válido';
              return null;
            },
            decoration: _fieldDecoration(
              hint: 'nombre@correo.com',
              icon: Icons.mail_outline_rounded,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Contraseña',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            onChanged: (_) => setState(() {}),
            validator: (v) {
              if (!_strongPasswordRegex.hasMatch(v ?? '')) {
                return 'Usa mínimo 8 caracteres con letras y números';
              }
              return null;
            },
            decoration: _fieldDecoration(
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              suffix: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 19,
                  color: const Color(0xFF7C8BA1),
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _passwordStrength,
                    minHeight: 4,
                    backgroundColor: const Color(0xFFE2E8F0),
                    valueColor:
                        AlwaysStoppedAnimation<Color>(_passwordStrengthColor),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                _passwordStrengthLabel,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _passwordStrengthColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _goNextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Continuar',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepTwo(bool isWorkshop) {
    return Form(
      key: _step2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Perfil de $_selectedRoleTitle',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Completa tu ubicación para conectar prendas y talleres cercanos.',
            style: TextStyle(fontSize: 13.5, color: Color(0xFF526077)),
          ),
          const SizedBox(height: 18),
          const Text(
            'Ciudad',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _cityController,
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Ingresa tu ciudad' : null,
            decoration: _fieldDecoration(
              hint: 'Valle de Santiago',
              icon: Icons.location_on_outlined,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isWorkshop
                ? 'Teléfono o WhatsApp del taller (Obligatorio)'
                : 'Teléfono o WhatsApp (Opcional)',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0A1628),
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            validator: (v) {
              final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
              if (isWorkshop && digits.length < 10) {
                return 'Ingresa un teléfono de 10 dígitos para entregas';
              }
              return null;
            },
            decoration: _fieldDecoration(
              hint: '456 123 4567',
              icon: Icons.phone_outlined,
            ),
          ),
          if (isWorkshop) ...[
            const SizedBox(height: 14),
            const Text(
              'Nombre comercial del taller',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0A1628),
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _workshopNameController,
              validator: (v) => (v ?? '').trim().isEmpty
                  ? 'Ingresa el nombre de tu taller'
                  : null,
              decoration: _fieldDecoration(
                hint: 'Ej. Atelier Denim del Sur',
                icon: Icons.storefront_outlined,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Dirección o zona de entrega',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0A1628),
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _workshopAddressController,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Ingresa una dirección o zona' : null,
              decoration: _fieldDecoration(
                hint: 'Calle, colonia o referencia',
                icon: Icons.map_outlined,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Especialidades textiles',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0A1628),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _availableSpecialties.map((spec) {
                final active = _selectedSpecialties.contains(spec);
                return FilterChip(
                  label: Text(spec),
                  selected: active,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _selectedSpecialties.add(spec);
                      } else {
                        _selectedSpecialties.remove(spec);
                      }
                    });
                  },
                  selectedColor: const Color(0xFFDBEAFE),
                  checkmarkColor: const Color(0xFF1D4ED8),
                  backgroundColor: const Color(0xFFF6F9FC),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: active
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFF526077),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 16),
          CheckboxListTile(
            value: _acceptedTerms,
            onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: const Color(0xFF1D4ED8),
            title: const Text(
              'Acepto los términos y el aviso de privacidad para el escaneo AR de prendas.',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF526077)),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submitRegistration,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Crear cuenta y verificar correo',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}