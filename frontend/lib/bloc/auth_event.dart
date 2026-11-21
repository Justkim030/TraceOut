part of 'auth_bloc.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AppStarted extends AuthEvent {
  const AppStarted();
}

class LoginRequested extends AuthEvent {
  final String identifier;
  final String password;
  final String role;
  final bool rememberMe;

  const LoginRequested({
    required this.identifier,
    required this.password,
    required this.role,
    this.rememberMe = false,
  });

  @override
  List<Object?> get props => [identifier, password, role, rememberMe];
}

class RegisterRequested extends AuthEvent {
  final String email;
  final String password;
  final String firstName;
  final String lastName;
  final bool rememberMe;

  const RegisterRequested({
    required this.email,
    required this.password,
    required this.firstName,
    required this.lastName,
    this.rememberMe = false,
  });

  @override
  List<Object?> get props => [email, password, firstName, lastName, rememberMe];
}

class LogoutRequested extends AuthEvent {
  const LogoutRequested();

  @override
  List<Object?> get props => [];
}

class TokenRefreshRequested extends AuthEvent {
  const TokenRefreshRequested();

  @override
  List<Object?> get props => [];
}