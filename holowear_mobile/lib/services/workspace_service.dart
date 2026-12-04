import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';

typedef JsonMap = Map<String, dynamic>;
typedef JsonList = List<JsonMap>;

class WorkspaceService {
  static const String _projectsKey = 'hw_workspace_projects_v1';
  static const String _ordersKey = 'hw_workspace_orders_v1';

  static String get _apiRoot =>
      AuthService.baseUrl.replaceFirst('/api/auth', '');

  static Future<JsonList> loadProjects() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_projectsKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => JsonMap.from(e as Map)).toList();
    }

    final defaults = <JsonMap>[
      {
        'id': 'HW-088',
        'title': 'Chaqueta Denim Patchwork',
        'material': 'Mezclilla pesada',
        'threadColor': 'Índigo',
        'completed': true,
        'rescued': 88,
        'water': 2150,
        'scrapHint': '2 retazos > 10x10 cm aprovechados',
      },
      {
        'id': 'HW-091',
        'title': 'Pantalón Cargo Oversize',
        'material': 'Gabardina orgánica',
        'threadColor': 'Ocre',
        'completed': false,
        'rescued': 82,
        'water': 1420,
        'scrapHint': 'Retazos sugeridos: Bolsillo lateral + Parches',
      },
      {
        'id': 'HW-094',
        'title': 'Camisa Lino Crop',
        'material': 'Lino natural',
        'threadColor': 'Oliva',
        'completed': true,
        'rescued': 91,
        'water': 1890,
        'scrapHint': 'Pasaporte QR emitido · Cero residuos',
      },
    ];
    await saveProjects(defaults);
    return defaults;
  }

  static Future<void> saveProjects(JsonList projects) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_projectsKey, jsonEncode(projects));
  }

  static Future<void> addProject(JsonMap project) async {
    final current = await loadProjects();
    current.insert(0, project);
    await saveProjects(current);

    try {
      final session = await AuthService.getSavedSession();
      final token = session?['token']?.toString();
      if (token != null && token.isNotEmpty) {
        await http
            .post(
              Uri.parse('$_apiRoot/api/projects'),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $token',
              },
              body: jsonEncode({
                'name': project['title'],
                'status': project['completed'] == true ? 'completed' : 'draft',
                'arScan': {
                  'detectedMaterial': project['material'],
                },
              }),
            )
            .timeout(const Duration(seconds: 3));
      }
    } catch (_) {}
  }

  static Future<JsonList> loadOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_ordersKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => JsonMap.from(e as Map)).toList();
    }

    final defaults = <JsonMap>[
      {
        'folio': 'ORD-104',
        'garment': 'Chaqueta Denim Patchwork',
        'client': 'Ana Sofía Herrera',
        'workshop': 'Taller de Confección El Hilván',
        'stage': 'En corte',
        'price': 540,
      },
      {
        'folio': 'ORD-102',
        'garment': 'Saco Sastre Entallado',
        'client': 'Carlos Mendoza',
        'workshop': 'Sastrería Moderna del Bajío',
        'stage': 'Confeccionando',
        'price': 680,
      },
      {
        'folio': 'ORD-099',
        'garment': 'Chaleco Mezclilla Cero Residuos',
        'client': 'Lucía Ramírez',
        'workshop': 'Atelier Puntada Abierta',
        'stage': 'Lista para entrega',
        'price': 490,
      },
    ];
    await saveOrders(defaults);
    return defaults;
  }

  static Future<void> saveOrders(JsonList orders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ordersKey, jsonEncode(orders));
  }

  static Future<void> createOrderRequest({
    required String garment,
    required String clientName,
    required String workshopName,
    int estimatedPrice = 520,
  }) async {
    final orders = await loadOrders();
    final nextNum = 105 + orders.length;
    orders.insert(0, {
      'folio': 'ORD-$nextNum',
      'garment': garment,
      'client': clientName,
      'workshop': workshopName,
      'stage': 'En corte',
      'price': estimatedPrice,
    });
    await saveOrders(orders);
  }
}