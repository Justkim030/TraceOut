import 'package:stay_nest/models/house.dart';

class CatalogCounty {
  final int id;
  final String name;
  final List<CatalogCategory> categories;

  CatalogCounty({
    required this.id,
    required this.name,
    required this.categories,
  });

  factory CatalogCounty.fromJson(Map<String, dynamic> json) {
    return CatalogCounty(
      id: json['county_id'] as int,
      name: json['county_name'] as String,
      categories: (json['categories'] as List)
          .map((categoryJson) => CatalogCategory.fromJson(categoryJson))
          .toList(),
    );
  }
}

class CatalogCategory {
  final int id;
  final String name;
  final List<House> houses;

  CatalogCategory({
    required this.id,
    required this.name,
    required this.houses,
  });

  factory CatalogCategory.fromJson(Map<String, dynamic> json) {
    return CatalogCategory(
      id: json['category_id'] as int,
      name: json['category_name'] as String,
      houses: (json['houses'] as List)
          .map((houseJson) => House.fromJson(houseJson))
          .toList(),
    );
  }
}