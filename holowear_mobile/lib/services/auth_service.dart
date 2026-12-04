import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef JsonMap = Map<String, dynamic>;

class AuthService {
  // Funciona directo por cable USB usando: adb reverse tcp:5000 tcp:5000
  // Si pruebas sin cable por Wi-Fi, cambia localhost por la IPv4 de tu PC (ej. 192.168.1.70)
  static const String baseUrl = 'http://localhost:5000/api/auth';

  static const String _tokenKey = 'holowear_jwt_token';
  static const String _userKey = 'holowear_user_data';

  static bool _isRequestOk(http.Response response, JsonMap data) {
    final httpOk = response.statusCode >= 200 && response.statusCode < 300;
    if (!httpOk) return false;
    if (data.containsKey('success')) return data['success'] == true;
    if (data.containsKey('ok')) return data['ok'] == true;
    return true;
  }

  static JsonMap _decodeBody(String body) {
    if (body.isEmpty) return {};
    try {
      return jsonDecode(body) as JsonMap;
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveSession(
    String token,
    JsonMap user,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user));
  }

  static Future<JsonMap?> getSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final userRaw = prefs.getString(_userKey);
    if (token == null || userRaw == null) return null;

    return {
      'token': token,
      'user': jsonDecode(userRaw) as JsonMap,
    };
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  static Future<JsonMap> register({
    required String fullName,
    required String email,
    required String password,
    required String role,
    required String city,
    String? phone,
    JsonMap? workshopProfile,
  }) async {
    try {
      final JsonMap body = {
        'fullName': fullName,
        'email': email,
        'password': password,
        'role': role,
        'city': city,
      };
      if (phone != null && phone.isNotEmpty) {
        body['phone'] = phone;
      }
      if (workshopProfile != null) {
        body['workshopProfile'] = workshopProfile;
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 12));

      final data = _decodeBody(response.body);
      final ok = _isRequestOk(response, data);

      return {
        'ok': ok,
        'success': ok,
        'message': data['message'] ?? 'Error al registrar cuenta.',
        'email': data['email'] ?? email,
      };
    } catch (e) {
      return {
        'ok': false,
        'success': false,
        'message':
            'No se pudo conectar con el servidor. Verifica Node.js y adb reverse.',
      };
    }
  }

  static Future<JsonMap> verifyEmail({
    required String email,
    required String otpCode,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/verify-email'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'otpCode': otpCode}),
          )
          .timeout(const Duration(seconds: 12));

      final data = _decodeBody(response.body);
      final ok = _isRequestOk(response, data);

      if (ok && data['token'] != null && data['user'] != null) {
        await saveSession(
          data['token'] as String,
          data['user'] as JsonMap,
        );
      }

      return {
        'ok': ok,
        'success': ok,
        'message': data['message'] ?? 'No se pudo verificar el código.',
        'user': data['user'],
      };
    } catch (e) {
      return {
        'ok': false,
        'success': false,
        'message': 'Error de conexión con el servidor.',
      };
    }
  }

  static Future<JsonMap> resendVerificationCode({
    required String email,
    bool isPasswordReset = false,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/resend-otp'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email,
              'isPasswordReset': isPasswordReset,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final data = _decodeBody(response.body);
      final ok = _isRequestOk(response, data);

      return {
        'ok': ok,
        'success': ok,
        'message': data['message'] ?? 'No se pudo reenviar el código.',
      };
    } catch (e) {
      return {
        'ok': false,
        'success': false,
        'message': 'Error de conexión con el servidor.',
      };
    }
  }

  static Future<JsonMap> resendOtp({
    required String email,
    bool isPasswordReset = false,
  }) {
    return resendVerificationCode(
      email: email,
      isPasswordReset: isPasswordReset,
    );
  }

  static Future<JsonMap> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 12));

      final data = _decodeBody(response.body);
      final ok = _isRequestOk(response, data);

      if (ok && data['token'] != null && data['user'] != null) {
        await saveSession(
          data['token'] as String,
          data['user'] as JsonMap,
        );
      }

      return {
        'ok': ok,
        'success': ok,
        'needsVerification': data['needsVerification'] == true,
        'email': data['email'] ?? email,
        'message': data['message'] ?? 'Error al iniciar sesión.',
        'user': data['user'],
      };
    } catch (e) {
      return {
        'ok': false,
        'success': false,
        'message':
            'No se pudo conectar con el servidor. Verifica Node.js y adb reverse.',
      };
    }
  }

  static Future<JsonMap> forgotPassword({
    required String email,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/forgot-password'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email}),
          )
          .timeout(const Duration(seconds: 12));

      final data = _decodeBody(response.body);
      final ok = _isRequestOk(response, data);

      return {
        'ok': ok,
        'success': ok,
        'message': data['message'] ?? 'No se pudo enviar el código.',
      };
    } catch (e) {
      return {
        'ok': false,
        'success': false,
        'message': 'Error de conexión con el servidor.',
      };
    }
  }

  static Future<JsonMap> resetPassword({
    required String email,
    required String otpCode,
    required String newPassword,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/reset-password'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email,
              'otpCode': otpCode,
              'newPassword': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final data = _decodeBody(response.body);
      final ok = _isRequestOk(response, data);

      return {
        'ok': ok,
        'success': ok,
        'message': data['message'] ?? 'No se pudo actualizar la contraseña.',
      };
    } catch (e) {
      return {
        'ok': false,
        'success': false,
        'message': 'Error de conexión con el servidor.',
      };
    }
  }
}