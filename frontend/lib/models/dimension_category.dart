class DimensionCategory {
  final int id;
  final String name;

  const DimensionCategory({
    required this.id,
    required this.name,
  });

  factory DimensionCategory.fromJson(Map<String, dynamic> json) {
    return DimensionCategory(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
    );
  }
}