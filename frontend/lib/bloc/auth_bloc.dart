import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stay_nest/services/auth_service.dart';
import 'package:stay_nest/services/secure_storage_service.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthService _authService;
  final SecureStorageService _secureStorage;

  AuthBloc(this._authService) : _secureStorage = SecureStorageService(), super(const AuthInitial()) {
    on<AppStarted>(_onAppStarted);
    on<LoginRequested>(_onLoginRequested);
    on<RegisterRequested>(_onRegisterRequested);
    on<LogoutRequested>(_onLogoutRequested);
    on<TokenRefreshRequested>(_onTokenRefreshRequested);
  }

  Future<void> _onAppStarted(
    AppStarted event,
    Emitter<AuthState> emit,
  ) async {
    final auth = await _secureStorage.getAuth();
    final token = auth['token'];
    final refreshToken = auth['refresh'];
    final userId = auth['userId'];
    final isAdmin = auth['isAdmin'] == 'true';
    final role = auth['role'] ?? (isAdmin ? 'admin' : 'renter');
    final rememberMe = auth['rememberMe'] == 'true';

    if (userId != null && refreshToken != null) {
      if (token != null && token.isNotEmpty) {
        emit(AuthAuthenticated(
          token: token,
          userId: userId,
          isAdmin: isAdmin,
          role: role,
          refreshToken: refreshToken,
          rememberMe: rememberMe,
        ));
      } else {
        try {
          final response = await _authService.refreshToken(refreshToken);
          final accessToken = (response['access'] ?? '').toString();
          await _secureStorage.updateAccessToken(accessToken);
          emit(AuthAuthenticated(
            token: accessToken,
            userId: userId,
            isAdmin: isAdmin,
            role: role,
            refreshToken: refreshToken,
            rememberMe: rememberMe,
          ));
        } catch (e) {
          await _secureStorage.clearAuth();
          emit(const AuthUnauthenticated());
        }
      }
    } else {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final response = await _authService.login(
        event.identifier,
        event.password,
        event.rememberMe,
      );

      final accessToken = response['access']?.toString() ?? '';
      final refresh = response['refresh']?.toString() ?? '';
      final userId = response['user_id']?.toString() ?? '';
      final isAdmin = response['is_staff'] == true;
      final role = response['role']?.toString() ?? (isAdmin ? 'admin' : 'renter');
      final rememberMe = response['remember_me'] == true || event.rememberMe;

      if (accessToken.isEmpty || userId.isEmpty) {
        throw Exception('Invalid credentials');
      }

      await _secureStorage.saveAuth(
        accessToken,
        userId,
        isAdmin,
        role: role,
        refreshToken: refresh,
        rememberMe: rememberMe,
      );

      emit(AuthAuthenticated(
        token: accessToken,
        userId: userId,
        isAdmin: isAdmin,
        role: role,
        refreshToken: refresh,
        rememberMe: rememberMe,
      ));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onRegisterRequested(
    RegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final response = await _authService.register(
        event.email,
        event.password,
        event.firstName,
        event.lastName,
        event.rememberMe,
      );

      final accessToken = response['access']?.toString() ?? '';
      final refresh = response['refresh']?.toString() ?? '';
      final userId = response['user_id']?.toString() ?? '';
      final role = response['role']?.toString() ?? 'renter';
      final rememberMe = response['remember_me'] == true || event.rememberMe;

      if (accessToken.isEmpty || userId.isEmpty) {
        throw Exception('Registration failed');
      }

      await _secureStorage.saveAuth(
        accessToken,
        userId,
        false,
        role: role,
        refreshToken: refresh,
        rememberMe: rememberMe,
      );

      emit(AuthAuthenticated(
        token: accessToken,
        userId: userId,
        isAdmin: false,
        role: role,
        refreshToken: refresh,
        rememberMe: rememberMe,
      ));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _secureStorage.clearAuth();
    emit(const AuthLogout());
  }

  Future<void> _onTokenRefreshRequested(
    TokenRefreshRequested event,
    Emitter<AuthState> emit,
  ) async {
    final auth = await _secureStorage.getAuth();
    final refreshToken = auth['refresh'];
    final userId = auth['userId'];
    final isAdmin = auth['isAdmin'] == 'true';
    final role = auth['role'] ?? (isAdmin ? 'admin' : 'renter');
    final rememberMe = auth['rememberMe'] == 'true';

    if (refreshToken == null || userId == null) {
      emit(const AuthUnauthenticated());
      return;
    }

    try {
      final response = await _authService.refreshToken(refreshToken);
      final accessToken = (response['access'] ?? '').toString();
      await _secureStorage.updateAccessToken(accessToken);
      emit(AuthAuthenticated(
        token: accessToken,
        userId: userId,
        isAdmin: isAdmin,
        role: role,
        refreshToken: refreshToken,
        rememberMe: rememberMe,
      ));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
}