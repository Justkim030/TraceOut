part of 'house_bloc.dart';

abstract class HouseState extends Equatable {
  const HouseState();

  @override
  List<Object> get props => [];
}

class HouseInitial extends HouseState {}

class HouseLoading extends HouseState {}

class HouseLoaded extends HouseState {
  final List<House> houses;
  final HouseFilters filters;

  const HouseLoaded(this.houses, {this.filters = const HouseFilters()});

  @override
  List<Object> get props => [houses, filters];
}

class HouseOperationSuccess extends HouseState {
  final String message;

  const HouseOperationSuccess(this.message);

  @override
  List<Object> get props => [message];
}

class FavoritesLoaded extends HouseState {
  final List<FavoriteHouse> favorites;

  const FavoritesLoaded(this.favorites);

  @override
  List<Object> get props => [favorites];
}

class NotificationsLoaded extends HouseState {
  final List<UserNotification> notifications;

  const NotificationsLoaded(this.notifications);

  @override
  List<Object> get props => [notifications];
}

class HouseUploading extends HouseState {}

class HouseError extends HouseState {
  final String message;

  const HouseError(this.message);

  @override
  List<Object> get props => [message];
}