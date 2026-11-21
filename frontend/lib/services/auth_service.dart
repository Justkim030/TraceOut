import 'dart:convert';
import 'package:http/http.dart' as http;
import 'app_config.dart';

class AuthService {
  final String baseUrl = AppConfig.apiBaseUrl;
  final http.Client _httpClient;

  AuthService([http.Client? httpClient]) : _httpClient = httpClient ?? http.Client();

  Future<Map<String, dynamic>> register(
      String email, String password, String firstName, String lastName, bool rememberMe) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/auth/register/'),
      headers: {
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'email': email,
        'password': password,
        'first_name': firstName,
        'last_name': lastName,
        'remember_me': rememberMe,
      }),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      final dynamic decoded = json.decode(response.body);
      final String message =
          (decoded is Map && decoded['detail'] != null) ? decoded['detail'].toString() : decoded.toString();
      throw Exception(message);
    }
  }

  Future<Map<String, dynamic>> login(String email, String password, bool rememberMe) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/auth/login/'),
      headers: {
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'email': email,
        'password': password,
        'remember_me': rememberMe,
      }),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      final dynamic decoded = json.decode(response.body);
      final String message =
          (decoded is Map && decoded['detail'] != null) ? decoded['detail'].toString() : decoded.toString();
      throw Exception(message);
    }
  }

  Future<Map<String, dynamic>> refreshToken(String refresh) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/auth/token/refresh/'),
      headers: {
        'Content-Type': 'application/json',
      },
      body: json.encode({'refresh': refresh}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      final dynamic decoded = json.decode(response.body);
      final String message =
          (decoded is Map && decoded['detail'] != null) ? decoded['detail'].toString() : decoded.toString();
      throw Exception(message);
    }
  }

  Future<void> deleteAccount(String token, String password) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/auth/account/delete/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({'password': password}),
    );

    if (response.statusCode != 204) {
      final dynamic decoded = json.decode(response.body);
      final String message =
          (decoded is Map && decoded['detail'] != null) ? decoded['detail'].toString() : decoded.toString();
      throw Exception(message);
    }
  }

  void dispose() {
    _httpClient.close();
  }
}