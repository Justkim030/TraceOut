import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/app_config.dart';
import '../models/house.dart';
import '../models/favorite_house.dart';
import '../models/notification.dart';
import '../models/booking.dart';
import '../models/county.dart';
import '../models/dimension_category.dart';

class HouseRepository {
  String get _baseUrl => AppConfig.apiBaseUrl;

  Future<List<House>> fetchHouses({String? token}) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/houses/'),
      headers: token == null ? null : {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      final List<dynamic> data = decoded is Map && decoded.containsKey('results') ? decoded['results'] : (decoded as List<dynamic>);
      return data.map((json) => House.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load houses');
    }
  }

  Future<List<County>> fetchCounties() async {
    final response = await http.get(Uri.parse('$_baseUrl/counties/'));
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((e) => County.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load counties');
  }

  Future<List<DimensionCategory>> fetchCategories() async {
    final response = await http.get(Uri.parse('$_baseUrl/categories/'));
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((e) => DimensionCategory.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load categories');
  }

  int? getCategoryIdFromName(List<DimensionCategory> categories, String name) {
    try {
      final category = categories.firstWhere((c) => c.name == name);
      return category.id;
    } catch (_) {
      return null;
    }
  }

  Future<void> addHouse(
    String name, String category, String address, int countyId,
    double latitude, double longitude, double price, int totalUnits,
    int availableUnits, List<String> imageUrls, String description,
    bool hasGas, bool hasWater, bool hasElectricity, 
    int numOccupants, DateTime? moveInDatePreference, String token,
  ) async {
    final Map<String, dynamic> houseData = {
      'name': name,
      'category': category,
      'location': {
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'county': countyId,
      },
      'price': price,
      'total_units': totalUnits,
      'available_units': availableUnits,
      'description': description,
      'has_gas': hasGas,
      'has_water': hasWater,
      'has_electricity': hasElectricity,
      'num_occupants': numOccupants,
      'move_in_date_preference': moveInDatePreference?.toIso8601String().split('T')[0],
      'images_urls': imageUrls,
    };

    final response = await http.post(
      Uri.parse('$_baseUrl/houses/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode(houseData),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to add house: ${response.body}');
    }
  }

  Future<void> editHouse(
    int houseId, String name, String category, String address, int countyId,
    double latitude, double longitude, double price, int totalUnits,
    int availableUnits, List<String> imageUrls, String description,
    bool hasGas, bool hasWater, bool hasElectricity, 
    int numOccupants, DateTime? moveInDatePreference, String token,
  ) async {
    final Map<String, dynamic> houseData = {
      'name': name,
      'category': category,
      'location': {
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'county': countyId,
      },
      'price': price,
      'total_units': totalUnits,
      'available_units': availableUnits,
      'description': description,
      'has_gas': hasGas,
      'has_water': hasWater,
      'has_electricity': hasElectricity,
      'num_occupants': numOccupants,
      'move_in_date_preference': moveInDatePreference?.toIso8601String().split('T')[0],
      'images_urls': imageUrls,
    };

    final response = await http.put(
      Uri.parse('$_baseUrl/houses/$houseId/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode(houseData),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update house: ${response.body}');
    }
  }

  Future<void> deleteHouse(int houseId, String token) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/houses/$houseId/'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 204) {
      throw Exception('Failed to delete house: ${response.body}');
    }
  }

  Future<void> requestRent(int houseId, String token, {int numOccupants = 1, String? moveInDatePreference}) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/houses/$houseId/request_rent/'),
      body: json.encode({
        'num_occupants': numOccupants,
        'move_in_date_preference': moveInDatePreference,
      }),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to submit rent request: ${response.body}');
    }
  }

  Future<void> confirmBooking(int bookingId, String token) async {
    final url = Uri.parse('$_baseUrl/bookings/$bookingId/confirm/');
    final response = await http.post(
      url,
      headers: {'Authorization': 'Token $token'},
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to confirm booking: ${response.body}');
    }
  }

  Future<void> cancelBooking(int bookingId, String token) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/bookings/$bookingId/cancel/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to cancel booking: ${response.body}');
    }
  }

  Future<List<Booking>> fetchUserBookings(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/bookings/'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final dynamic decoded = json.decode(response.body);
      final List<dynamic> data;
      if (decoded is Map<String, dynamic> && decoded.containsKey('results')) {
        data = decoded['results'] as List<dynamic>;
      } else {
        data = decoded as List<dynamic>;
      }
      return data.map((json) => Booking.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load user bookings: ${response.body}');
    }
  }

  Future<void> addFavorite(int houseId, String token) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/favorites/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({'house': houseId}),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to add to favorites: ${response.body}');
    }
  }

  Future<void> removeFavorite(int favoriteId, String token) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/favorites/$favoriteId/'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 204) {
      throw Exception('Failed to remove from favorites: ${response.body}');
    }
  }

  Future<List<FavoriteHouse>> fetchUserFavorites(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/favorites/'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((json) => FavoriteHouse.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load user favorites: ${response.body}');
    }
  }

  Future<List<UserNotification>> fetchUserNotifications(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/notifications/'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((json) => UserNotification.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load user notifications: ${response.body}');
    }
  }

  Future<void> markNotificationAsRead(int notificationId, String token) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/notifications/$notificationId/mark_as_read/'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to mark notification as read: ${response.body}');
    }
  }
}