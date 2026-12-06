
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class PetsService {
  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null || token.isEmpty) {
      throw Exception('Tu sesión ha expirado. Inicia sesión nuevamente.');
    }

    return token;
  }

  Future<List<Map<String, dynamic>>> getPets() async {
    final token = await _getToken();

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/pets'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      final List<dynamic> pets = data is List
          ? data
          : (data['pets'] as List<dynamic>? ?? []);

      return pets
          .map((pet) => Map<String, dynamic>.from(pet))
          .toList();
    }

    throw Exception(
      data is Map
          ? data['message'] ?? 'No fue posible consultar las mascotas.'
          : 'No fue posible consultar las mascotas.',
    );
  }

  Future<Map<String, dynamic>> addPet({
    required String name,
    required String type,
    String? breed,
    DateTime? birthDate,
    double? weight,
    String? observations,
  }) async {
    final token = await _getToken();

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/pets'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'name': name,
        'type': type,
        'breed': breed,
        'birthDate': birthDate?.toIso8601String(),
        'weight': weight,
        'observations': observations,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201 || response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      data is Map
          ? data['message'] ?? 'No fue posible registrar la mascota.'
          : 'No fue posible registrar la mascota.',
    );
  }

  Future<void> updatePet(
    String id, {
    required String name,
    required String type,
    String? breed,
    DateTime? birthDate,
    double? weight,
    String? observations,
  }) async {
    final token = await _getToken();

    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/pets/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'name': name,
        'type': type,
        'breed': breed,
        'birthDate': birthDate?.toIso8601String(),
        'weight': weight,
        'observations': observations,
      }),
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(
        data is Map
            ? data['message'] ?? 'No fue posible actualizar la mascota.'
            : 'No fue posible actualizar la mascota.',
      );
    }
  }

  Future<void> deletePet(String id) async {
    final token = await _getToken();

    final response = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/pets/$id'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      final data = jsonDecode(response.body);
      throw Exception(
        data is Map
            ? data['message'] ?? 'No fue posible eliminar la mascota.'
            : 'No fue posible eliminar la mascota.',
      );
    }
  }
}
