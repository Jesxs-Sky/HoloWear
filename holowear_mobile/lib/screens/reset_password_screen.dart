import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'splash_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String email;
  final String otpCode;

  const ResetPasswordScreen({
    super.key,
    required this.email,
    required this.otpCode,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;

  static final RegExp _strongPasswordRegex =
      RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{8,}$');

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _handleSavePassword() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final result = await AuthService.resetPassword(
      email: widget.email,
      otpCode: widget.otpCode,
      newPassword: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    final ok = result['ok'] == true || result['success'] == true;
    final message = (result['message'] ??
            (ok
                ? 'Contraseña actualizada. Ahora puedes iniciar sesión.'
                : 'No se pudo actualizar la contraseña.'))
        .toString();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: ok ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    if (ok) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: Stack(
        children: [
          Positioned(
            top: -70,
            left: -60,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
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
                width: 250,
                height: 250,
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
                  padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Volver',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 19,
                          color: Color(0xFF0A1628),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'Paso 3 de 3 · Nueva contraseña',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF526077),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Center(child: BrandEmblem(size: 62)),
                            const SizedBox(height: 18),
                            const Text(
                              'Crea tu nueva contraseña',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                                color: Color(0xFF0A1628),
                              ),
                            ),
                            const SizedBox(height: 22),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(
                                  sigmaX: 12,
                                  sigmaY: 12,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color:
                                        const Color(0xFFFFFFFF).withAlpha(208),
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: const Color(0xFFBFDBFE)
                                          .withAlpha(190),
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x121D4ED8),
                                        blurRadius: 24,
                                        offset: Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: Form(
                                    key: _formKey,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        const Text(
                                          'Nueva contraseña',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF0A1628),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        TextFormField(
                                          controller: _passwordController,
                                          obscureText: _obscureNew,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            color: Color(0xFF0A1628),
                                          ),
                                          validator: (value) {
                                            final text = value ?? '';
                                            if (text.isEmpty) {
                                              return 'Escribe una nueva contraseña';
                                            }
                                            if (!_strongPasswordRegex
                                                .hasMatch(text)) {
                                              return 'Mín. 8 caracteres con letras y números';
                                            }
                                            return null;
                                          },
                                          decoration: InputDecoration(
                                            hintText:
                                                'Mín. 8 caracteres, letras y números',
                                            hintStyle: const TextStyle(
                                              fontSize: 13.5,
                                              color: Color(0xFF94A3B8),
                                            ),
                                            prefixIcon: const Icon(
                                              Icons.lock_outline_rounded,
                                              size: 19,
                                              color: Color(0xFF7C8BA1),
                                            ),
                                            suffixIcon: IconButton(
                                              icon: Icon(
                                                _obscureNew
                                                    ? Icons.visibility_outlined
                                                    : Icons
                                                        .visibility_off_outlined,
                                                size: 19,
                                                color: const Color(0xFF7C8BA1),
                                              ),
                                              onPressed: () => setState(
                                                () =>
                                                    _obscureNew = !_obscureNew,
                                              ),
                                            ),
                                            filled: true,
                                            fillColor: const Color(0xFFF6F9FC),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 15,
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              borderSide: const BorderSide(
                                                color: Color(0xFFD6E4F5),
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              borderSide: const BorderSide(
                                                color: Color(0xFF1D4ED8),
                                                width: 1.6,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        const Text(
                                          'Confirmar contraseña',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF0A1628),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        TextFormField(
                                          controller: _confirmController,
                                          obscureText: _obscureConfirm,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            color: Color(0xFF0A1628),
                                          ),
                                          validator: (value) {
                                            if ((value ?? '') !=
                                                _passwordController.text) {
                                              return 'Las contraseñas no coinciden';
                                            }
                                            return null;
                                          },
                                          decoration: InputDecoration(
                                            hintText: 'Repite la contraseña',
                                            hintStyle: const TextStyle(
                                              fontSize: 13.5,
                                              color: Color(0xFF94A3B8),
                                            ),
                                            prefixIcon: const Icon(
                                              Icons.verified_user_outlined,
                                              size: 19,
                                              color: Color(0xFF7C8BA1),
                                            ),
                                            suffixIcon: IconButton(
                                              icon: Icon(
                                                _obscureConfirm
                                                    ? Icons.visibility_outlined
                                                    : Icons
                                                        .visibility_off_outlined,
                                                size: 19,
                                                color: const Color(0xFF7C8BA1),
                                              ),
                                              onPressed: () => setState(
                                                () => _obscureConfirm =
                                                    !_obscureConfirm,
                                              ),
                                            ),
                                            filled: true,
                                            fillColor: const Color(0xFFF6F9FC),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 15,
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              borderSide: const BorderSide(
                                                color: Color(0xFFD6E4F5),
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              borderSide: const BorderSide(
                                                color: Color(0xFF1D4ED8),
                                                width: 1.6,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 22),
                                        SizedBox(
                                          height: 50,
                                          child: ElevatedButton(
                                            onPressed: _isSaving
                                                ? null
                                                : _handleSavePassword,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  const Color(0xFF1D4ED8),
                                              foregroundColor: Colors.white,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                            ),
                                            child: _isSaving
                                                ? const SizedBox(
                                                    width: 22,
                                                    height: 22,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2.2,
                                                      color: Colors.white,
                                                    ),
                                                  )
                                                : const Text(
                                                    'Guardar nueva contraseña',
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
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
}