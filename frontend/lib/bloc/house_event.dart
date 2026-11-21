part of 'house_bloc.dart';

abstract class HouseEvent extends Equatable {
  const HouseEvent();

  @override
  List<Object?> get props => [];
}

class LoadHouses extends HouseEvent {
  const LoadHouses();
}

class AddHouse extends HouseEvent {
  final String name;
  final int categoryId;
  final String address;
  final int countyId;
  final double latitude;
  final double longitude;
  final double price;
  final int totalUnits;
  final int availableUnits;
  final List<String> imageUrls;
  final String description;
  final bool hasGas;
  final bool hasWater;
  final bool hasElectricity;
  final int numOccupants;
  final DateTime? moveInDatePreference;
  final String token;

  const AddHouse({
    required this.name,
    required this.categoryId,
    required this.address,
    required this.countyId,
    required this.latitude,
    required this.longitude,
    required this.price,
    required this.totalUnits,
    required this.availableUnits,
    required this.imageUrls,
    required this.description,
    required this.hasGas,
    required this.hasWater,
    required this.hasElectricity,
    required this.numOccupants,
    this.moveInDatePreference,
    required this.token,
  });

  @override
  List<Object?> get props => [name, categoryId, address, countyId, latitude, longitude, price, totalUnits, availableUnits, imageUrls, description, hasGas, hasWater, hasElectricity, numOccupants];
}

class EditHouse extends HouseEvent {
  final int houseId;
  final String name;
  final int categoryId;
  final String address;
  final int countyId;
  final double latitude;
  final double longitude;
  final double price;
  final int totalUnits;
  final int availableUnits;
  final List<String> imageUrls;
  final String description;
  final bool hasGas;
  final bool hasWater;
  final bool hasElectricity;
  final int numOccupants;
  final DateTime? moveInDatePreference;
  final String token;

  const EditHouse({
    required this.houseId,
    required this.name,
    required this.categoryId,
    required this.address,
    required this.countyId,
    required this.latitude,
    required this.longitude,
    required this.price,
    required this.totalUnits,
    required this.availableUnits,
    required this.imageUrls,
    required this.description,
    required this.hasGas,
    required this.hasWater,
    required this.hasElectricity,
    required this.numOccupants,
    this.moveInDatePreference,
    required this.token,
  });

  @override
  List<Object?> get props => [houseId, name, categoryId, address, countyId, latitude, longitude, price, totalUnits, availableUnits, imageUrls, description, hasGas, hasWater, hasElectricity, numOccupants];
}

class DeleteHouse extends HouseEvent {
  final int houseId;
  final String token;

  const DeleteHouse(this.houseId, this.token);

  @override
  List<Object> get props => [houseId];
}

class RequestRent extends HouseEvent {
  final int houseId;
  final int numOccupants;
  final String? moveInDatePreference;
  final String token;

  const RequestRent({
    required this.houseId,
    this.numOccupants = 1,
    this.moveInDatePreference,
    required this.token,
  });

  @override
  List<Object?> get props => [houseId, numOccupants, moveInDatePreference];
}

class ConfirmBooking extends HouseEvent {
  final int bookingId;
  final String token;

  const ConfirmBooking(this.bookingId, this.token);

  @override
  List<Object> get props => [bookingId];
}

class CancelBooking extends HouseEvent {
  final int bookingId;
  final String token;

  const CancelBooking(this.bookingId, this.token);

  @override
  List<Object?> get props => [bookingId];
}

class AddFavorite extends HouseEvent {
  final int houseId;
  final String token;

  const AddFavorite(this.houseId, this.token);

  @override
  List<Object> get props => [houseId];
}

class RemoveFavorite extends HouseEvent {
  final int favoriteId;
  final String token;

  const RemoveFavorite(this.favoriteId, this.token);

  @override
  List<Object> get props => [favoriteId];
}

class LoadFavorites extends HouseEvent {
  final String token;

  const LoadFavorites(this.token);

  @override
  List<Object> get props => [];
}

class LoadNotifications extends HouseEvent {
  final String token;

  const LoadNotifications(this.token);

  @override
  List<Object> get props => [];
}

class MarkNotificationRead extends HouseEvent {
  final int notificationId;
  final String token;

  const MarkNotificationRead(this.notificationId, this.token);

  @override
  List<Object> get props => [notificationId];
}

class UpdateFilters extends HouseEvent {
  final String? category;
  final double? minPrice;
  final double? maxPrice;
  final bool hasGas;
  final bool hasWater;
  final bool hasElectricity;
  final bool isAvailable;

  const UpdateFilters({
    this.category,
    this.minPrice,
    this.maxPrice,
    this.hasGas = false,
    this.hasWater = false,
    this.hasElectricity = false,
    this.isAvailable = false,
  });

  @override
  List<Object?> get props => [category, minPrice, maxPrice, hasGas, hasWater, hasElectricity, isAvailable];
}
