import 'dart:convert';
import 'package:http/http.dart' as http;
import 'app_config.dart';
import '../models/booking.dart';

class BookingService {
  final String baseUrl = AppConfig.apiBaseUrl;
  final http.Client _httpClient;

  BookingService([http.Client? httpClient]) : _httpClient = httpClient ?? http.Client();

  Future<List<Booking>> fetchBookings({required String token}) async {
    final uri = Uri.parse('$baseUrl/bookings/');
    final response = await _httpClient.get(uri, headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    }).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final dynamic decoded = json.decode(response.body);
      final List<dynamic> data;
      if (decoded is Map<String, dynamic> && decoded.containsKey('results')) {
        data = decoded['results'] as List<dynamic>;
      } else {
        data = decoded as List<dynamic>;
      }
      return data.map((j) => Booking.fromJson(j)).toList();
    }
    throw Exception('Failed to load bookings');
  }

  Future<Booking> createBooking({required int houseId, required String startDate, required String endDate, required String token}) async {
    final uri = Uri.parse('$baseUrl/bookings/');
    final response = await _httpClient.post(uri, headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    }, body: json.encode({
      'house': houseId,
      'start_date': startDate,
      'end_date': endDate,
    })).timeout(const Duration(seconds: 10));

    if (response.statusCode == 201 || response.statusCode == 200) {
      return Booking.fromJson(json.decode(response.body));
    }
    throw Exception('Failed to create booking');
  }

  Future<void> confirmBooking({required int bookingId, required String token}) async {
    final uri = Uri.parse('$baseUrl/bookings/$bookingId/confirm/');
    final response = await _httpClient.post(uri, headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    }).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Failed to confirm booking');
    }
  }

  void dispose() => _httpClient.close();
}
