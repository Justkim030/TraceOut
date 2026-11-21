import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../models/house.dart';
import '../models/favorite_house.dart';
import '../models/notification.dart';
import '../models/filters.dart';
import '../services/house_repository.dart';

part 'house_event.dart';
part 'house_state.dart';

class HouseBloc extends Bloc<HouseEvent, HouseState> {
  final HouseRepository houseRepository;

  HouseBloc({required this.houseRepository}) : super(HouseInitial()) {
    on<LoadHouses>((event, emit) async {
      emit(HouseLoading());
      try {
        final houses = await houseRepository.fetchHouses();
        emit(HouseLoaded(houses));
      } catch (e) {
        emit(HouseError('Failed to load houses: $e'));
      }
    });

    on<AddHouse>((event, emit) async {
      emit(HouseUploading());
      try {
        await houseRepository.addHouse(
          event.name,
          event.categoryId.toString(),
          event.address,
          event.countyId,
          event.latitude,
          event.longitude,
          event.price,
          event.totalUnits,
          event.availableUnits,
          event.imageUrls,
          event.description,
          event.hasGas,
          event.hasWater,
          event.hasElectricity,
          event.numOccupants,
          event.moveInDatePreference,
          event.token,
        );
        emit(const HouseOperationSuccess('House added successfully!'));
        add(const LoadHouses()); // Refresh the list
      } catch (e) {
        emit(HouseError('Failed to add house: $e'));
      }
    });

    on<EditHouse>((event, emit) async {
      emit(HouseUploading());
      try {
        await houseRepository.editHouse(
          event.houseId, event.name, event.categoryId.toString(), event.address, event.countyId,
          event.latitude, event.longitude, event.price, event.totalUnits,
          event.availableUnits, event.imageUrls, event.description,
          event.hasGas, event.hasWater, event.hasElectricity, 
          event.numOccupants, event.moveInDatePreference, event.token,
        );
        emit(const HouseOperationSuccess('House updated successfully!'));
        add(const LoadHouses()); // Refresh the list
      } catch (e) {
        emit(HouseError('Failed to update house: $e'));
      }
    });

    on<DeleteHouse>((event, emit) async {
      emit(HouseLoading());
      try {
        await houseRepository.deleteHouse(event.houseId, event.token);
        emit(const HouseOperationSuccess('House deleted successfully!'));
        add(const LoadHouses()); // Refresh the list
      } catch (e) {
        emit(HouseError('Failed to delete house: $e'));
      }
    });

    on<RequestRent>((event, emit) async {
      try {
        await houseRepository.requestRent(event.houseId, event.token, numOccupants: event.numOccupants, moveInDatePreference: event.moveInDatePreference);
        // Re-emit the current state if it's loaded, otherwise just show success.
        emit(const HouseOperationSuccess('Booking request sent! You can see its status in "My Bookings".'));
        add(const LoadHouses());
      } catch (e) {
        emit(HouseError('Failed to submit rent request: $e'));
      }
    });

    on<ConfirmBooking>((event, emit) async {
      emit(HouseLoading());
      try {
        await houseRepository.confirmBooking(event.bookingId, event.token);
        emit(const HouseOperationSuccess('Booking confirmed successfully!'));
        // We expect the UI to refetch bookings.
      } catch (e) {
        emit(HouseError('Failed to confirm booking: $e'));
      }
    });

    on<CancelBooking>((event, emit) async {
      emit(HouseLoading());
      try {
        await houseRepository.cancelBooking(event.bookingId, event.token);
        emit(const HouseOperationSuccess('Booking cancelled successfully!'));
        // Optionally, you might want to reload user-specific bookings here
        // For now, we'll rely on the _MyBookingsTab to refetch its data.
      } catch (e) {
        emit(HouseError('Failed to cancel booking: $e'));
      }
    });

    on<AddFavorite>((event, emit) async {
      emit(HouseLoading());
      try {
        await houseRepository.addFavorite(event.houseId, event.token);
        emit(const HouseOperationSuccess('Added to favorites!'));
        add(LoadFavorites(event.token)); // Refresh favorites list
      } catch (e) {
        emit(HouseError('Failed to add to favorites: $e'));
      }
    });

    on<RemoveFavorite>((event, emit) async {
      emit(HouseLoading());
      try {
        await houseRepository.removeFavorite(event.favoriteId, event.token);
        emit(const HouseOperationSuccess('Removed from favorites!'));
        add(LoadFavorites(event.token)); // Refresh favorites list
      } catch (e) {
        emit(HouseError('Failed to remove from favorites: $e'));
      }
    });

    on<LoadFavorites>((event, emit) async {
      emit(HouseLoading());
      try {
        final favorites = await houseRepository.fetchUserFavorites(event.token);
        emit(FavoritesLoaded(favorites));
      } catch (e) {
        emit(HouseError('Failed to load favorites: $e'));
      }
    });

    on<LoadNotifications>((event, emit) async {
      emit(HouseLoading());
      try {
        final notifications = await houseRepository.fetchUserNotifications(event.token);
        emit(NotificationsLoaded(notifications));
      } catch (e) {
        emit(HouseError('Failed to load notifications: $e'));
      }
    });

    on<MarkNotificationRead>((event, emit) async {
      try {
        await houseRepository.markNotificationAsRead(event.notificationId, event.token);
        if (state is NotificationsLoaded) {
          final updatedNotifications = (state as NotificationsLoaded).notifications.map((n) {
            if (n.id == event.notificationId) {
              n.isRead = true;
            }
            return n;
          }).toList();
          emit(NotificationsLoaded(updatedNotifications));
        }
        emit(const HouseOperationSuccess('Marked as read'));
      } catch (e) {
        emit(HouseError('Failed to mark notification: $e'));
      }
    });

    on<UpdateFilters>((event, emit) {
      if (state is HouseLoaded) {
        final currentState = state as HouseLoaded;
        emit(HouseLoaded(currentState.houses, filters: HouseFilters(
          category: event.category,
          minPrice: event.minPrice,
          maxPrice: event.maxPrice,
          hasGas: event.hasGas,
          hasWater: event.hasWater,
          hasElectricity: event.hasElectricity,
          isAvailable: event.isAvailable,
        )));
      }
    });
  }
}