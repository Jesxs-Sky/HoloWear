import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'reset_password_screen.dart';
import 'splash_screen.dart';

class VerificationCodeScreen extends StatefulWidget {
  final String email;
  final bool isPasswordReset;
  final String roleLabel;

  const VerificationCodeScreen({
    super.key,
    required this.email,
    this.isPasswordReset = false,
    this.roleLabel = 'Creador',
  });

  @override
  State<VerificationCodeScreen> createState() => _VerificationCodeScreenState();
}

class _VerificationCodeScreenState extends State<VerificationCodeScreen> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  Timer? _resendTimer;
  int _secondsRemaining = 45;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    _startResendCountdown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _secondsRemaining = 45);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  String get _currentCode => _controllers.map((c) => c.text.trim()).join();
  bool get _isComplete => _currentCode.length == 6;

  void _handleDigitChanged(int index, String value) {
    final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');

    if (digitsOnly.length > 1) {
      for (int i = 0; i < 6; i++) {
        _controllers[i].text = i < digitsOnly.length ? digitsOnly[i] : '';
      }
      final nextIndex = digitsOnly.length >= 6 ? 5 : digitsOnly.length;
      _focusNodes[nextIndex].requestFocus();
      setState(() {});
      return;
    }

    _controllers[index].text = digitsOnly;
    _controllers[index].selection = TextSelection.collapsed(
      offset: _controllers[index].text.length,
    );

    if (digitsOnly.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }
    setState(() {});
  }

  KeyEventResult _handleKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      setState(() {});
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _handleResendCode() async {
    if (_secondsRemaining > 0) return;

    final result = widget.isPasswordReset
        ? await AuthService.forgotPassword(email: widget.email)
        : await AuthService.resendVerificationCode(email: widget.email);

    if (!mounted) return;
    _startResendCountdown();

    final ok = result['ok'] == true;
    final message = (result['message'] ??
            (ok
                ? 'Código reenviado a ${widget.email}'
                : 'No se pudo reenviar el código'))
        .toString();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: ok ? const Color(0xFF0A1628) : const Color(0xFFB91C1C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _handleVerifyCode() async {
    if (!_isComplete) return;
    FocusScope.of(context).unfocus();

    final code = _currentCode;

    if (widget.isPasswordReset) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ResetPasswordScreen(
            email: widget.email,
            otpCode: code,
          ),
        ),
      );
      return;
    }

    setState(() => _isVerifying = true);
    final result = await AuthService.verifyEmail(
      email: widget.email,
      otpCode: code,
    );

    if (!mounted) return;
    setState(() => _isVerifying = false);

    final ok = result['ok'] == true;
    final message = (result['message'] ??
            (ok
                ? 'Correo verificado. Ya puedes iniciar sesión.'
                : 'Código inválido o expirado.'))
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
            right: -60,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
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
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 19,
                          color: Color(0xFF0A1628),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.isPasswordReset
                            ? 'Paso 2 de 3 · Código OTP'
                            : 'Verificación de correo',
                        style: const TextStyle(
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
                            Text(
                              widget.isPasswordReset
                                  ? 'Ingresa el código'
                                  : 'Revisa tu bandeja',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                                color: Color(0xFF0A1628),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Enviamos un código de 6 dígitos a\n${widget.email}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: Color(0xFF526077),
                              ),
                            ),
                            const SizedBox(height: 24),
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
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: List.generate(6, (index) {
                                          return SizedBox(
                                            width: 44,
                                            height: 54,
                                            child: Focus(
                                              onKeyEvent: (_, event) =>
                                                  _handleKeyEvent(index, event),
                                              child: TextField(
                                                controller: _controllers[index],
                                                focusNode: _focusNodes[index],
                                                textAlign: TextAlign.center,
                                                keyboardType:
                                                    TextInputType.number,
                                                maxLength: 6,
                                                style: const TextStyle(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF0A1628),
                                                ),
                                                onChanged: (v) =>
                                                    _handleDigitChanged(
                                                  index,
                                                  v,
                                                ),
                                                decoration: InputDecoration(
                                                  counterText: '',
                                                  filled: true,
                                                  fillColor:
                                                      const Color(0xFFF6F9FC),
                                                  contentPadding:
                                                      EdgeInsets.zero,
                                                  enabledBorder:
                                                      OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      12,
                                                    ),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Color(0xFFD6E4F5),
                                                    ),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      12,
                                                    ),
                                                    borderSide:
                                                        const BorderSide(
                                                      color: Color(0xFF1D4ED8),
                                                      width: 1.8,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        }),
                                      ),
                                      const SizedBox(height: 22),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 50,
                                        child: ElevatedButton(
                                          onPressed:
                                              (_isComplete && !_isVerifying)
                                                  ? _handleVerifyCode
                                                  : null,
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
                                          child: _isVerifying
                                              ? const SizedBox(
                                                  width: 22,
                                                  height: 22,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2.2,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : Text(
                                                  widget.isPasswordReset
                                                      ? 'Continuar a nueva contraseña'
                                                      : 'Verificar cuenta',
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      TextButton(
                                        onPressed: _secondsRemaining == 0
                                            ? _handleResendCode
                                            : null,
                                        child: Text(
                                          _secondsRemaining > 0
                                              ? 'Reenviar código en ${_secondsRemaining}s'
                                              : 'Reenviar código ahora',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: _secondsRemaining > 0
                                                ? const Color(0xFF7C8BA1)
                                                : const Color(0xFF1D4ED8),
                                          ),
                                        ),
                                      ),
                                    ],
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