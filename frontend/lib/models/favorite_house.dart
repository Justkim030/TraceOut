class FavoriteHouse {
  final int id;
  final int houseId;
  final String houseName;
  final String houseAddress;
  final String? houseImageUrl;
  final DateTime createdAt;

  FavoriteHouse({
    required this.id,
    required this.houseId,
    required this.houseName,
    required this.houseAddress,
    this.houseImageUrl,
    required this.createdAt,
  });

  factory FavoriteHouse.fromJson(Map<String, dynamic> json) {
    return FavoriteHouse(
      id: json['id'],
      houseId: json['house'],
      houseName: json['house_name'],
      houseAddress: json['house_address'],
      houseImageUrl: json['house_image_url'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}