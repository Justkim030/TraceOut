import 'package:flutter_test/flutter_test.dart';
import 'package:stay_nest/models/house.dart';

void main() {
  test('House parses listing contact fields', () {
    final house = House.fromJson({
      'id': 1,
      'name': 'Verified Rental',
      'category': {'name': 'Bedsitter'},
      'location': {'address': 'Embu', 'latitude': -0.5, 'longitude': 37.45},
      'price': '8500.00',
      'available_units': 1,
      'total_units': 1,
      'images': [],
      'contact_phone': '+254712345678',
      'contact_whatsapp': '+254712345678',
      'contact_name': 'Caretaker',
    });

    expect(house.contactPhone, '+254712345678');
    expect(house.contactWhatsapp, '+254712345678');
    expect(house.contactName, 'Caretaker');
  });
}
