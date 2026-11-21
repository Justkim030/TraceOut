// File: lib/bloc/auth_state.dart
part of 'auth_bloc.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  final String token;
  final String userId;
  final bool isAdmin;
  final String role;
  bool get isLandlord => role == 'landlord';
  final String? refreshToken;
  final bool rememberMe;

  const AuthAuthenticated({
    required this.token,
    required this.userId,
    this.isAdmin = false,
    this.role = 'renter',
    this.refreshToken,
    this.rememberMe = false,
  });

  @override
  List<Object?> get props => [token, userId, isAdmin, role, refreshToken, rememberMe];
}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}

class AuthLogout extends AuthState {
  const AuthLogout();
}