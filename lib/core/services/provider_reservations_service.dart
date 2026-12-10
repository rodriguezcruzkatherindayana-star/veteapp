
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class ProviderReservationsService {
  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null || token.isEmpty) {
      throw Exception(
        'Tu sesión ha expirado. Inicia sesión nuevamente.',
      );
    }

    return token;
  }

  Future<List<Map<String, dynamic>>> getReservations() async {
    final token = await _getToken();

    final response = await http.get(
      Uri.parse(
        '${ApiConfig.baseUrl}/reservations/provider/mine',
      ),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return (data as List)
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    throw Exception(
      data['message'] ?? 'No fue posible consultar las reservas.',
    );
  }

  Future<void> confirmReservation(String reservationId) async {
    await _updateReservation(
      reservationId,
      'confirm',
    );
  }

  Future<void> completeReservation(String reservationId) async {
    await _updateReservation(
      reservationId,
      'complete',
    );
  }

  Future<void> _updateReservation(
    String reservationId,
    String action,
  ) async {
    final token = await _getToken();

    final response = await http.patch(
      Uri.parse(
        '${ApiConfig.baseUrl}/reservations/$reservationId/$action',
      ),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        data['message'] ?? 'No fue posible actualizar la reserva.',
      );
    }
  }
}
