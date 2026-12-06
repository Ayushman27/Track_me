import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/verify_otp_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/signup_usecase.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../../core/localization/language_provider.dart';

// Use-case providers
final signupUseCaseProvider = Provider<SignupUseCase>((ref) {
  return SignupUseCase(ref.read(authRepositoryProvider));
});
final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(ref.read(authRepositoryProvider));
});

final verifyOtpUseCaseProvider = Provider<VerifyOtpUseCase>((ref) {
  return VerifyOtpUseCase(ref.read(authRepositoryProvider));
});

final logoutUseCaseProvider = Provider<LogoutUseCase>((ref) {
  return LogoutUseCase(ref.read(authRepositoryProvider));
});

// Auth controller state
class AuthControllerState {
  const AuthControllerState({
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  AuthControllerState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? successMessage,
  }) {
    return AuthControllerState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthControllerState>(
  (ref) => AuthController(ref),
);

class AuthController extends StateNotifier<AuthControllerState> {
  AuthController(this._ref) : super(const AuthControllerState());

  final Ref _ref;

  /// AUTH-002: Login with phone + password
  Future<bool> login({
    required String phoneNumber,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final useCase = _ref.read(loginUseCaseProvider);
      final (tokens, user) = await useCase(
        phoneNumber: phoneNumber,
        password: password,
      );

      await _ref.read(authStateProvider.notifier).setAuthenticated(
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
            userId: user.id,
            businessId: user.businessId,
            role: user.role,
            name: user.name,
            email: user.email,
            phoneNumber: user.phoneNumber,
            department: user.department,
            designation: user.designation,
            profileImageUrl: user.profileImageUrl,
            isActive: user.isActive,
          );

      // Trigger Notification
      _ref.read(notificationsProvider.notifier).triggerEvent(NotificationEvent.loginSuccess);

      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _messageFromError(e),
      );
      return false;
    }
  }

  /// AUTH-001: Verify OTP
  Future<bool> verifyOtp({
    required String phoneNumber,
    required String otpCode,
    UserRole? role,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final useCase = _ref.read(verifyOtpUseCaseProvider);
      final (tokens, user) = await useCase(
        phoneNumber: phoneNumber,
        otpCode: otpCode,
        role: role,
      );

      await _ref.read(authStateProvider.notifier).setAuthenticated(
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
            userId: user.id,
            businessId: user.businessId,
            role: user.role,
            name: user.name,
            email: user.email,
            phoneNumber: user.phoneNumber,
            department: user.department,
            designation: user.designation,
            profileImageUrl: user.profileImageUrl,
            isActive: user.isActive,
          );

      // Trigger Notification
      _ref.read(notificationsProvider.notifier).triggerEvent(NotificationEvent.loginSuccess);

      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _messageFromError(e),
      );
      return false;
    }
  }

  /// Logout and clear session
  Future<void> logout() async {
    try {
      final useCase = _ref.read(logoutUseCaseProvider);
      await useCase();
    } catch (_) {
      // Best effort
    } finally {
      await _ref.read(authStateProvider.notifier).logout();
    }
  }

  /// AUTH-004: Admin Signup
  Future<bool> signup({
    required String phoneNumber,
    required String firstName,
    required String lastName,
    required String password,
    String? email,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final useCase = _ref.read(signupUseCaseProvider);
      await useCase(
        phoneNumber: phoneNumber,
        firstName: firstName,
        lastName: lastName,
        password: password,
        email: email,
      );

      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _messageFromError(e),
      );
      return false;
    }
  }

  /// AUTH-001: Request OTP
  Future<bool> requestOtp({required String phoneNumber}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      await _ref.read(authRepositoryProvider).requestOtp(phoneNumber: phoneNumber);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _messageFromError(e),
      );
      return false;
    }
  }

  void clearError() => state = state.copyWith(errorMessage: null);

  String _messageFromError(Object e) {
    String msg = e.toString().replaceFirst('Exception: ', '').replaceFirst(RegExp(r'^AppException\([^)]*\):\s*'), '');
    if (msg.toLowerCase().contains('invalid credentials')) {
      return _ref.read(languageProvider.notifier).translate('invalid_credentials_msg');
    }
    return msg;
  }
}
