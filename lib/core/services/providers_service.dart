
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ProvidersService {
  Future<List<Map<String, dynamic>>> getProviders() async {
    final url = Uri.parse('${ApiConfig.baseUrl}/providers');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        return data
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      throw Exception('No fue posible consultar los proveedores.');
    } catch (error) {
      if (error is Exception) rethrow;
      throw Exception('No se pudo conectar con VeteApp.');
    }
  }

  Future<List<Map<String, dynamic>>> getProviderServices(
    String providerId,
  ) async {
    final url = Uri.parse(
      '${ApiConfig.baseUrl}/providers/$providerId/services',
    );

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        return data
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      throw Exception('No fue posible consultar los servicios.');
    } catch (error) {
      if (error is Exception) rethrow;
      throw Exception('No se pudo conectar con VeteApp.');
    }
  }
}
