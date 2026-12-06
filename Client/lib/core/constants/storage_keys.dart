// Typed constants for all local storage keys.
// Centralising here prevents key typos scattered across the codebase.

/// Keys stored in [FlutterSecureStorage] (encrypted Keychain / Keystore).
class SecureStorageKeys {
  SecureStorageKeys._();

  static const String accessToken = 'htrack_access_token';
  static const String refreshToken = 'htrack_refresh_token';
  static const String tokenExpiry = 'htrack_token_expiry';
  static const String userId = 'htrack_user_id';
  static const String businessId = 'htrack_business_id';
  static const String userRole = 'htrack_user_role';
  static const String userName = 'htrack_user_name';
  static const String userEmail = 'htrack_user_email';
  static const String userPhone = 'htrack_user_phone';
  static const String userDepartment = 'htrack_user_department';
  static const String userDesignation = 'htrack_user_designation';
  static const String userIsActive = 'htrack_user_is_active';
  static const String userProfileImage = 'htrack_user_profile_image';
  static const String biometricEnabled = 'htrack_biometric_enabled';
}

/// Keys stored in [SharedPreferences] (non-sensitive preferences).
class PrefKeys {
  PrefKeys._();

  static const String isOnboardingComplete = 'htrack_onboarding_complete';
  static const String themeMode = 'htrack_theme_mode';
  static const String language = 'htrack_language';
  static const String fcmToken = 'htrack_fcm_token';
  static const String lastSyncTimestamp = 'htrack_last_sync';
  static const String notificationsEnabled = 'htrack_notifications_enabled';
  static const String isPrivacyPolicyAccepted = 'htrack_privacy_policy_accepted';
  static const String biometricEnabled = 'htrack_biometric_enabled';
}
