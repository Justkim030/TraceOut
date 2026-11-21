class Booking {
  final int id;
  final int userId;
  final String userEmail;
  final int houseId;
  final String houseName;
  final DateTime startDate;
  final DateTime endDate;
  final int numOccupants; // New field
  final DateTime? moveInDatePreference; // New field
  final String? notes; // New field
  final String status; // e.g., 'PENDING', 'CONFIRMED', 'CANCELLED'
  final DateTime createdAt;

  Booking({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.houseId,
    required this.houseName,
    required this.startDate,
    required this.endDate,
    required this.numOccupants, // New field
    this.moveInDatePreference, // New field
    this.notes, // New field
    required this.status,
    required this.createdAt,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'],
      userId: json['user'],
      userEmail: json['user_email'],
      houseId: json['house'],
      houseName: json['house_name'],
      startDate: DateTime.parse(json['start_date']),
      endDate: DateTime.parse(json['end_date']),
      numOccupants: json['num_occupants'] ?? 1, // Default to 1
      moveInDatePreference: json['move_in_date_preference'] != null ? DateTime.parse(json['move_in_date_preference']) : null,
      notes: json['notes'],
      status: json['status'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}