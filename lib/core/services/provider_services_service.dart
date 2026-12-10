
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class ProviderServicesService {
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<Map<String, String>> _headers() async {
    final token = await _getToken();

    if (token == null || token.isEmpty) {
      throw Exception('No hay una sesión activa.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<List<Map<String, dynamic>>> getMyServices() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/services/mine'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }

      throw Exception('Formato de respuesta inesperado.');
    }

    throw Exception(
      'Error al consultar servicios: ${response.body}',
    );
  }

  Future<Map<String, dynamic>> createService({
    required String name,
    required String category,
    String? description,
    required double price,
    required int duration,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/services'),
      headers: await _headers(),
      body: jsonEncode({
        'name': name,
        'category': category,
        'description': description,
        'price': price,
        'duration': duration,
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Error al crear servicio: ${response.body}');
  }

  Future<Map<String, dynamic>> updateService({
    required String id,
    required String name,
    required String category,
    String? description,
    required double price,
    required int duration,
  }) async {
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/services/$id'),
      headers: await _headers(),
      body: jsonEncode({
        'name': name,
        'category': category,
        'description': description,
        'price': price,
        'duration': duration,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Error al actualizar servicio: ${response.body}');
  }

  Future<void> deleteService(String id) async {
    final response = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/services/$id'),
      headers: await _headers(),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al desactivar servicio: ${response.body}');
    }
  }
}
