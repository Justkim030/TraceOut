import 'dart:convert';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'app_config.dart';
import '../../constants/app_strings.dart';
import '../models/house.dart';
import '../models/catalog.dart';

class HouseService {
  final String baseUrl = AppConfig.apiBaseUrl;

  final http.Client _httpClient;

  HouseService([http.Client? httpClient]) : _httpClient = httpClient ?? http.Client();

  Future<List<House>> fetchHouses({
    String? category,
    double? minPrice,
    double? maxPrice,
    bool? hasGas,
    bool? hasWater,
    bool? hasElectricity,
    bool? isAvailable,
  }) async {
    final uri = Uri.parse('$baseUrl/houses/');
    final queryParams = <String, String>{};
    
    if (category != null && category.isNotEmpty) {
      queryParams['category__name'] = category;
    }
    if (minPrice != null) {
      queryParams['price__gte'] = minPrice.toString();
    }
    if (maxPrice != null) {
      queryParams['price__lte'] = maxPrice.toString();
    }
    if (hasGas != null) {
      queryParams['has_gas'] = hasGas.toString();
    }
    if (hasWater != null) {
      queryParams['has_water'] = hasWater.toString();
    }
    if (hasElectricity != null) {
      queryParams['has_electricity'] = hasElectricity.toString();
    }
    if (isAvailable == true) {
      queryParams['available_units__gt'] = '0';
    }
    
    final response = await _httpClient
        .get(uri.replace(queryParameters: queryParams))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final dynamic decoded = json.decode(response.body);
      final List<dynamic> data;

      if (decoded is Map<String, dynamic> && decoded.containsKey('results')) {
        data = decoded['results'] as List<dynamic>;
      } else {
        data = decoded as List<dynamic>;
      }
      return data.map((json) => House.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load houses');
    }
  }

  Future<House> fetchHouseById(int id) async {
    final uri = Uri.parse('$baseUrl/houses/$id/');
    final response = await _httpClient
        .get(uri)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return House.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to load house details');
    }
  }

  Future<List<CatalogCounty>> fetchCatalog() async {
    final uri = Uri.parse('$baseUrl/houses/catalog/');
    final response = await _httpClient
        .get(uri)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((json) => CatalogCounty.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load catalog');
    }
  }

  Future<void> requestRent(int houseId, String token) async {
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/houses/$houseId/request_rent/'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 403) {
      throw Exception(AppStrings.authRequiredError);
    } else if (response.statusCode != 200) {
      final errorBody = json.decode(response.body);
      throw Exception('Failed to request rent: ${errorBody['detail'] ?? response.reasonPhrase}');
    }
  }

   Future<void> addHouse({
     required String name,
     required String category,
     required String address,
     required int countyId,
     required double price,
     required int totalUnits,
     required int availableUnits,
     required double latitude,
     required double longitude,
     String description = '',
     bool hasGas = false,
     bool hasWater = false,
     bool hasElectricity = false,
     List<String> imageUrls = const [], // Parameter name is fine
     List<XFile> imageFiles = const [], // Parameter name is fine
     required String token,
   }) async {
     final uri = Uri.parse('$baseUrl/houses/');
     final addRequest = http.MultipartRequest('POST', uri);
     
     addRequest.headers['Authorization'] = 'Token $token';
     
     addRequest.fields['name'] = name;
     addRequest.fields['category'] = category;
     addRequest.fields['price'] = price.toString();
     addRequest.fields['total_units'] = totalUnits.toString();
     addRequest.fields['available_units'] = availableUnits.toString();
     addRequest.fields['description'] = description;
     addRequest.fields['has_gas'] = hasGas.toString();
     addRequest.fields['has_water'] = hasWater.toString();
     addRequest.fields['has_electricity'] = hasElectricity.toString();
     
     addRequest.fields['location'] = json.encode({
       'address': address,
       'latitude': latitude,
       'longitude': longitude,
       'county': countyId == 0 ? null : countyId,
     });

     if (imageUrls.isNotEmpty) {
       addRequest.fields['images_urls'] = json.encode(imageUrls);
     }

     for (var file in imageFiles) {
       addRequest.files.add(await http.MultipartFile.fromPath(
         'images',
         file.path,
         contentType: MediaType('image', 'jpeg'),
       ));
     }

     final streamedAddResponse = await addRequest.send().timeout(const Duration(seconds: 30));
     final addResponse = await http.Response.fromStream(streamedAddResponse);

     if (addResponse.statusCode != 201 && addResponse.statusCode != 200) {
       throw Exception('Failed to add house');
     }
   }

   Future<void> deleteHouse({
     required int houseId,
     required String token,
   }) async {
     final response = await _httpClient.delete(
       Uri.parse('$baseUrl/houses/$houseId/'),
       headers: {
         'Authorization': 'Bearer $token',
       },
     ).timeout(const Duration(seconds: 10));

     if (response.statusCode != 204 && response.statusCode != 200) {
       throw Exception('Failed to delete house');
     }
   }

   Future<void> editHouse({
     required int houseId,
     required String name,
     required String category,
     required String address,
     required int countyId,
     required double price,
     required int totalUnits,
     required int availableUnits,
     required double latitude,
     required double longitude,
     String description = '',
     bool hasGas = false,
     bool hasWater = false,
     bool hasElectricity = false,
     List<String> imageUrls = const [], // Parameter name is fine
     List<XFile> imageFiles = const [], // Parameter name is fine
     required String token,
   }) async {
     final uri = Uri.parse('$baseUrl/houses/$houseId/');
     final editRequest = http.MultipartRequest('PUT', uri);
     
     editRequest.headers['Authorization'] = 'Token $token';
     
     editRequest.fields['name'] = name;
     editRequest.fields['category'] = category;
     editRequest.fields['price'] = price.toString();
     editRequest.fields['total_units'] = totalUnits.toString();
     editRequest.fields['available_units'] = availableUnits.toString();
     editRequest.fields['description'] = description;
     editRequest.fields['has_gas'] = hasGas.toString();
     editRequest.fields['has_water'] = hasWater.toString();
     editRequest.fields['has_electricity'] = hasElectricity.toString();
     
     editRequest.fields['location'] = json.encode({
       'address': address,
       'latitude': latitude,
       'longitude': longitude,
       'county': countyId == 0 ? null : countyId,
     });

     if (imageUrls.isNotEmpty) {
       editRequest.fields['images_urls'] = json.encode(imageUrls);
     }

     for (var file in imageFiles) {
       editRequest.files.add(await http.MultipartFile.fromPath(
         'images',
         file.path,
         contentType: MediaType('image', 'jpeg'),
       ));
     }

     final streamedEditResponse = await editRequest.send().timeout(const Duration(seconds: 30));
     final editResponse = await http.Response.fromStream(streamedEditResponse);

     if (editResponse.statusCode != 200 && editResponse.statusCode != 204) {
       throw Exception('Failed to edit house');
     }
   }

  void dispose() {
    _httpClient.close();
  }
}