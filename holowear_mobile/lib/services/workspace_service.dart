import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';

typedef JsonMap = Map<String, dynamic>;
typedef JsonList = List<JsonMap>;

class WorkspaceService {
  static const String _projectsKey = 'hw_workspace_projects_v2';
  static const String _ordersKey = 'hw_workspace_orders_v2';
  static const String _workshopAvailKey = 'hw_workshop_available_v1';

  static String get _apiRoot =>
      AuthService.baseUrl.replaceFirst('/api/auth', '');

  static Future<String?> _getToken() async {
    final session = await AuthService.getSavedSession();
    return session?['token']?.toString();
  }

  static Map<String, String> _authHeaders(String token) => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

  static String _statusToSpanish(String status) {
    switch (status) {
      case 'sewing':
        return 'Confeccionando';
      case 'ready':
      case 'delivered':
        return 'Lista para entrega';
      case 'cutting':
      case 'accepted':
      case 'quoting':
      default:
        return 'En corte';
    }
  }

  static String _spanishToStatus(String stage) {
    switch (stage) {
      case 'Confeccionando':
        return 'sewing';
      case 'Lista para entrega':
        return 'ready';
      case 'En corte':
      default:
        return 'cutting';
    }
  }

  static JsonMap _mapProjectFromApi(JsonMap raw) {
    final arScan = raw['arScan'] is Map
        ? JsonMap.from(raw['arScan'] as Map)
        : <String, dynamic>{};
    final status = (raw['status'] ?? 'draft').toString();

    return {
      '_id': raw['_id']?.toString(),
      'id': (raw['folio'] ?? raw['_id'] ?? 'HW-001').toString(),
      'title': (raw['name'] ?? 'Proyecto AR').toString(),
      'material': (arScan['detectedMaterial'] ?? 'Mezclilla').toString(),
      'threadColor': (arScan['threadColor'] ?? 'Índigo').toString(),
      'completed': status == 'completed' || status == 'Terminado',
      'rescued': arScan['rescuedPercentage'] ??
          raw['recycledFabricPercentage'] ??
          85,
      'water': arScan['waterSavedLiters'] ?? 2100,
      'scrapHint': (arScan['scrapHint'] ?? 'Corte AR verificado').toString(),
    };
  }

  static JsonMap _mapOrderFromApi(JsonMap raw) {
    final status = (raw['orderStatus'] ?? 'cutting').toString();
    return {
      '_id': raw['_id']?.toString(),
      'folio': (raw['folio'] ?? 'ORD-101').toString(),
      'garment': (raw['garmentTitle'] ?? 'Prenda AR').toString(),
      'client': (raw['clientName'] ?? 'Cliente').toString(),
      'workshop': (raw['workshopName'] ?? 'Taller local').toString(),
      'stage': _statusToSpanish(status),
      'price': raw['agreedPrice'] ?? 520,
    };
  }

  // ---------------------------------------------------------------------------
  // PROYECTOS (Creador -> MongoDB /api/projects)
  // ---------------------------------------------------------------------------

  static Future<JsonList> loadProjects() async {
    final token = await _getToken();

    if (token != null && token.isNotEmpty) {
      try {
        final response = await http
            .get(
              Uri.parse('$_apiRoot/api/projects'),
              headers: _authHeaders(token),
            )
            .timeout(const Duration(seconds: 6));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as JsonMap;
          final rawList = (data['projects'] as List<dynamic>? ?? []);
          final mapped = rawList
              .map((e) => _mapProjectFromApi(JsonMap.from(e as Map)))
              .toList();
          await saveProjects(mapped);
          return mapped;
        }
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_projectsKey);
    if (cached != null && cached.isNotEmpty) {
      final decoded = jsonDecode(cached) as List<dynamic>;
      return decoded.map((e) => JsonMap.from(e as Map)).toList();
    }

    return <JsonMap>[];
  }

  static Future<void> saveProjects(JsonList projects) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_projectsKey, jsonEncode(projects));
  }

  static Future<void> addProject(JsonMap project) async {
    JsonMap toStore = JsonMap.from(project);
    final token = await _getToken();

    if (token != null && token.isNotEmpty) {
      try {
        final response = await http
            .post(
              Uri.parse('$_apiRoot/api/projects'),
              headers: _authHeaders(token),
              body: jsonEncode({
                'folio': project['id'],
                'name': project['title'],
                'status': project['completed'] == true ? 'completed' : 'draft',
                'recycledFabricPercentage': project['rescued'] ?? 85,
                'arScan': {
                  'detectedMaterial': project['material'] ?? 'Mezclilla',
                  'threadColor': project['threadColor'] ?? 'Índigo',
                  'rescuedPercentage': project['rescued'] ?? 85,
                  'waterSavedLiters': project['water'] ?? 2100,
                  'scrapHint': project['scrapHint'] ?? '',
                },
              }),
            )
            .timeout(const Duration(seconds: 6));

        if (response.statusCode == 201) {
          final data = jsonDecode(response.body) as JsonMap;
          if (data['project'] is Map) {
            toStore = _mapProjectFromApi(
              JsonMap.from(data['project'] as Map),
            );
          }
        }
      } catch (_) {}
    }

    final current = await loadProjects();
    final alreadyExists = toStore['_id'] != null &&
        current.any((item) => item['_id'] == toStore['_id']);
    if (!alreadyExists) {
      current.insert(0, toStore);
      await saveProjects(current);
    }
  }

  // ---------------------------------------------------------------------------
  // TALLERES, DISPONIBILIDAD Y ÓRDENES (MongoDB /api/orders)
  // ---------------------------------------------------------------------------

  static Future<bool> getWorkshopAvailability() async {
    final prefs = await SharedPreferences.getInstance();
    final token = await _getToken();

    if (token != null && token.isNotEmpty) {
      try {
        final response = await http
            .get(
              Uri.parse('$_apiRoot/api/orders/workshops/me'),
              headers: _authHeaders(token),
            )
            .timeout(const Duration(seconds: 5));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as JsonMap;
          final available = data['isAvailable'] != false;
          await prefs.setBool(_workshopAvailKey, available);
          return available;
        }
      } catch (_) {}
    }

    return prefs.getBool(_workshopAvailKey) ?? true;
  }

  static Future<bool> updateWorkshopAvailability(bool isAvailable) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_workshopAvailKey, isAvailable);

    final token = await _getToken();
    if (token != null && token.isNotEmpty) {
      try {
        final response = await http
            .patch(
              Uri.parse('$_apiRoot/api/orders/workshops/availability'),
              headers: _authHeaders(token),
              body: jsonEncode({'isAvailable': isAvailable}),
            )
            .timeout(const Duration(seconds: 5));

        return response.statusCode == 200;
      } catch (_) {}
    }
    return false;
  }

  static Future<JsonList> loadWorkshops() async {
    try {
      final response = await http
          .get(Uri.parse('$_apiRoot/api/orders/workshops'))
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as JsonMap;
        final rawList = (data['workshops'] as List<dynamic>? ?? []);
        return rawList.map((e) => JsonMap.from(e as Map)).toList();
      }
    } catch (_) {}

    return <JsonMap>[];
  }

  static Future<JsonList> loadOrders() async {
    final token = await _getToken();

    if (token != null && token.isNotEmpty) {
      try {
        final response = await http
            .get(
              Uri.parse('$_apiRoot/api/orders'),
              headers: _authHeaders(token),
            )
            .timeout(const Duration(seconds: 6));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as JsonMap;
          final rawList = (data['orders'] as List<dynamic>? ?? []);
          final mapped = rawList
              .map((e) => _mapOrderFromApi(JsonMap.from(e as Map)))
              .toList();
          await saveOrders(mapped);
          return mapped;
        }
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_ordersKey);
    if (cached != null && cached.isNotEmpty) {
      final decoded = jsonDecode(cached) as List<dynamic>;
      return decoded.map((e) => JsonMap.from(e as Map)).toList();
    }

    return <JsonMap>[];
  }

  static Future<void> saveOrders(JsonList orders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ordersKey, jsonEncode(orders));

    final token = await _getToken();
    if (token == null || token.isEmpty) return;

    for (final order in orders) {
      final mongoId = order['_id']?.toString();
      if (mongoId != null && mongoId.isNotEmpty) {
        try {
          await http
              .patch(
                Uri.parse('$_apiRoot/api/orders/$mongoId/status'),
                headers: _authHeaders(token),
                body: jsonEncode({
                  'orderStatus':
                      _spanishToStatus((order['stage'] ?? 'En corte').toString()),
                }),
              )
              .timeout(const Duration(seconds: 5));
        } catch (_) {}
      }
    }
  }

  static Future<void> createOrderRequest({
    required String garment,
    required String clientName,
    required String workshopName,
    int estimatedPrice = 520,
    String? workshopId,
  }) async {
    final token = await _getToken();
    JsonMap? createdOrder;

    if (token != null && token.isNotEmpty) {
      try {
        final response = await http
            .post(
              Uri.parse('$_apiRoot/api/orders'),
              headers: _authHeaders(token),
              body: jsonEncode({
                'garmentTitle': garment,
                'clientName': clientName,
                'workshopName': workshopName,
                'workshopId': workshopId,
                'agreedPrice': estimatedPrice,
              }),
            )
            .timeout(const Duration(seconds: 6));

        if (response.statusCode == 201) {
          final data = jsonDecode(response.body) as JsonMap;
          if (data['order'] is Map) {
            createdOrder = _mapOrderFromApi(
              JsonMap.from(data['order'] as Map),
            );
          }
        }
      } catch (_) {}
    }

    final current = await loadOrders();
    if (createdOrder != null) {
      final exists = current.any((o) => o['_id'] == createdOrder!['_id']);
      if (!exists) {
        current.insert(0, createdOrder);
      }
    } else {
      final nextNum = 105 + current.length;
      current.insert(0, {
        'folio': 'ORD-$nextNum',
        'garment': garment,
        'client': clientName,
        'workshop': workshopName,
        'stage': 'En corte',
        'price': estimatedPrice,
      });
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ordersKey, jsonEncode(current));
  }
}