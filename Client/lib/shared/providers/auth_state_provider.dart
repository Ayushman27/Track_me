import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/auth_state.dart';
import '../enums/user_role.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../core/storage/preferences_service.dart';
import '../../core/constants/storage_keys.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/entities/user_entity.dart';

/// Notifier that holds the current authentication state.
/// GoRouter listens to this via [ChangeNotifier] to re-evaluate redirect guards.
final authStateProvider =
    NotifierProvider<AuthStateNotifier, AuthState>(AuthStateNotifier.new);

class AuthStateNotifier extends Notifier<AuthState> with ChangeNotifier {
  @override
  AuthState build() {
    // Initial state is unknown; [restoreSession] is called from SplashScreen to mark as initialized
    return AuthState.initial;
  }

  /// Called from SplashScreen to hydrate state from secure storage.
  Future<void> restoreSession() async {
    final storage = ref.read(secureStorageServiceProvider);
    final token = await storage.read(SecureStorageKeys.accessToken);
    final userId = await storage.read(SecureStorageKeys.userId);
    final businessId = await storage.read(SecureStorageKeys.businessId);
    final roleStr = await storage.read(SecureStorageKeys.userRole);
    final name = await storage.read(SecureStorageKeys.userName);
    final email = await storage.read(SecureStorageKeys.userEmail);
    final phone = await storage.read(SecureStorageKeys.userPhone);
    final dept = await storage.read(SecureStorageKeys.userDepartment);
    final desig = await storage.read(SecureStorageKeys.userDesignation);
    final profileImg = await storage.read(SecureStorageKeys.userProfileImage);
    final isActiveStr = await storage.read(SecureStorageKeys.userIsActive);

    if (token != null && userId != null) {
      final prefs = ref.read(preferencesServiceProvider);
      final biometricEnabled = await prefs.getBool(PrefKeys.biometricEnabled) ?? true;

      state = AuthState(
        isAuthenticated: true,
        isInitialized: true,
        userId: userId,
        businessId: businessId,
        accessToken: token,
        role:
            roleStr != null ? UserRole.fromString(roleStr) : UserRole.employee,
        name: name,
        email: email,
        phoneNumber: phone,
        department: dept,
        designation: desig,
        profileImageUrl: profileImg,
        isActive: isActiveStr != 'false',
        isLocked: biometricEnabled, // Lock initially only if biometric login is enabled
      );
    } else {
      state = AuthState.unauthenticated;
    }

    notifyListeners();
  }

  /// Called after successful login/OTP verification.
  Future<void> setAuthenticated({
    required String accessToken,
    required String refreshToken,
    required String userId,
    String? businessId,
    required UserRole role,
    String? name,
    String? email,
    String? phoneNumber,
    String? department,
    String? designation,
    String? profileImageUrl,
    bool isActive = true,
  }) async {
    final storage = ref.read(secureStorageServiceProvider);
    await storage.write(SecureStorageKeys.accessToken, accessToken);
    await storage.write(SecureStorageKeys.refreshToken, refreshToken);
    await storage.write(SecureStorageKeys.userId, userId);
    if (businessId != null) {
      await storage.write(SecureStorageKeys.businessId, businessId);
    }
    await storage.write(SecureStorageKeys.userRole, role.name);
    if (name != null) await storage.write(SecureStorageKeys.userName, name);
    if (email != null) await storage.write(SecureStorageKeys.userEmail, email);
    if (phoneNumber != null) {
      await storage.write(SecureStorageKeys.userPhone, phoneNumber);
    }
    if (department != null) {
      await storage.write(SecureStorageKeys.userDepartment, department);
    }
    if (designation != null) {
      await storage.write(SecureStorageKeys.userDesignation, designation);
    }
    if (profileImageUrl != null) {
      await storage.write(SecureStorageKeys.userProfileImage, profileImageUrl);
    }
    await storage.write(SecureStorageKeys.userIsActive, isActive.toString());

    state = AuthState(
      isAuthenticated: true,
      isInitialized: true,
      userId: userId,
      businessId: businessId,
      accessToken: accessToken,
      role: role,
      name: name,
      email: email,
      phoneNumber: phoneNumber,
      department: department,
      designation: designation,
      profileImageUrl: profileImageUrl,
      isActive: isActive,
      isLocked: false, // Explicitly log in, so not locked
    );
    notifyListeners();
  }

  /// Synchronises the profile with the backend and updates local cache.
  Future<void> syncProfile() async {
    if (!state.isAuthenticated) return;

    try {
      final repository = ref.read(authRepositoryProvider);
      final user = await repository.getCurrentUser();

      if (user != null) {
        await _updateLocalCache(user);

        state = state.copyWith(
          name: user.name,
          email: user.email,
          phoneNumber: user.phoneNumber,
          department: user.department,
          designation: user.designation,
          profileImageUrl: user.profileImageUrl,
          isActive: user.isActive,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Profile sync failed: $e. Using cached data.');
    }
  }

  Future<void> _updateLocalCache(UserEntity user) async {
    final storage = ref.read(secureStorageServiceProvider);
    if (user.name != null) {
      await storage.write(SecureStorageKeys.userName, user.name!);
    }
    if (user.email != null) {
      await storage.write(SecureStorageKeys.userEmail, user.email!);
    }
    await storage.write(SecureStorageKeys.userPhone, user.phoneNumber);
    if (user.department != null) {
      await storage.write(SecureStorageKeys.userDepartment, user.department!);
    }
    if (user.designation != null) {
      await storage.write(SecureStorageKeys.userDesignation, user.designation!);
    }
    if (user.profileImageUrl != null) {
      await storage.write(
          SecureStorageKeys.userProfileImage, user.profileImageUrl!);
    }
    await storage.write(
        SecureStorageKeys.userIsActive, user.isActive.toString());
  }

  /// Unlocks the session after biometric authentication
  void unlockSession() {
    state = state.copyWith(isLocked: false);
    notifyListeners();
  }

  /// Clears session — wipes secure storage and resets state.
  Future<void> logout() async {
    final storage = ref.read(secureStorageServiceProvider);
    await storage.deleteAll();
    state = AuthState.unauthenticated;
    notifyListeners();
  }
}
