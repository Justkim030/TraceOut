class County {
  final int id;
  final String name;

  const County({required this.id, required this.name});

  factory County.fromJson(Map<String, dynamic> json) {
    return County(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
    );
  }
}

