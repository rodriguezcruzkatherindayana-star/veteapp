
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class ReservationsService {
  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null || token.isEmpty) {
      throw Exception('Tu sesión ha expirado. Inicia sesión nuevamente.');
    }

    return token;
  }

  Future<Map<String, dynamic>> createReservation({
    required String petId,
    required String serviceId,
    required DateTime date,
    String? notes,
  }) async {
    final token = await _getToken();
    final url = Uri.parse('${ApiConfig.baseUrl}/reservations');

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'petId': petId,
          'serviceId': serviceId,
          'date': date.toUtc().toIso8601String(),
          'notes': notes,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        return Map<String, dynamic>.from(data);
      }

      throw Exception(
        data['message'] ?? 'No fue posible crear la reserva.',
      );
    } catch (error) {
      if (error is Exception) rethrow;
      throw Exception('No se pudo conectar con el servidor de VeteApp.');
    }
  }

  Future<List<Map<String, dynamic>>> getMyReservations() async {
    final token = await _getToken();
    final url = Uri.parse('${ApiConfig.baseUrl}/reservations/mine');

    try {
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final reservations = data as List;
        return reservations
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      throw Exception(
        data['message'] ?? 'No fue posible consultar las reservas.',
      );
    } catch (error) {
      if (error is Exception) rethrow;
      throw Exception('No se pudo conectar con el servidor de VeteApp.');
    }
  }

  Future<void> cancelReservation(String reservationId) async {
    final token = await _getToken();
    final url = Uri.parse(
      '${ApiConfig.baseUrl}/reservations/$reservationId/cancel',
    );

    final response = await http.patch(
      url,
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        data['message'] ?? 'No fue posible cancelar la reserva.',
      );
    }
  }
}
