class House {
  final int id;
  final String name;
  final String category;
  final String address;
  final double latitude;
  final double longitude;
  final int countyId;
  final double price;
  final int availableUnits;
  final int totalUnits;
  final String description;
  final bool hasGas;
  final bool hasWater;
  final bool hasElectricity;
  final bool isAvailable;
  final List<String> imageUrls;
  final String formattedPrice; // New field
  final String? contactPhone;
  final String? contactWhatsapp;
  final String? contactName;

  House({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.countyId,
    required this.price,
    required this.availableUnits,
    required this.totalUnits,
    this.description = '',
    this.hasGas = false,
    this.hasWater = false,
    this.hasElectricity = false,
    required this.imageUrls,
    required this.formattedPrice, // Initialize new field
    this.contactPhone,
    this.contactWhatsapp,
    this.contactName,
  }) : isAvailable = availableUnits > 0;

  static double _safeDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static int _safeInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static List<String> _safeStringList(dynamic value) {
    if (value is List) {
      return value.whereType<String>().toList();
    }
    return [];
  }

  factory House.fromJson(Map<String, dynamic> json) {
    return House(
      id: _safeInt(json['id']),
      name: json['name'] ?? '',
      category: json['category'] != null ? json['category']['name'] ?? '' : '',
      address: json['location'] != null ? json['location']['address'] ?? '' : '',
      latitude: json['location'] != null
          ? _safeDouble(json['location']['latitude'])
          : 0.0,
      longitude: json['location'] != null
          ? _safeDouble(json['location']['longitude'])
          : 0.0,
      countyId: json['location'] != null
          ? _safeInt(json['location']['county'])
          : 0,
      price: _safeDouble(json['price']),
      availableUnits: _safeInt(json['available_units']),
      totalUnits: _safeInt(json['total_units']),
      description: json['description'] ?? '',
      hasGas: json['has_gas'] ?? false,
      hasWater: json['has_water'] ?? false,
      hasElectricity: json['has_electricity'] ?? false,
      imageUrls: _safeStringList(json['images']?.map((img) => img['image'] as String).toList()),
      formattedPrice: json['formatted_price'] ?? 'KES 0.00', // Parse new field
      contactPhone: json['contact_phone'] as String?,
      contactWhatsapp: json['contact_whatsapp'] as String?,
      contactName: json['contact_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': {'name': category},
      'location': {
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'county': countyId,
      },
      'price': price,
      'available_units': availableUnits,
      'total_units': totalUnits,
      'description': description,
      'has_gas': hasGas,
      'has_water': hasWater,
      'has_electricity': hasElectricity,
      'contact_phone': contactPhone,
      'contact_whatsapp': contactWhatsapp,
      'contact_name': contactName,
      'images': imageUrls.map((url) => {'image': url}).toList(),
    };
  }
}