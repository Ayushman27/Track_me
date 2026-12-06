// Typed constants for all local storage keys.
// Centralising here prevents key typos scattered across the codebase.

/// Keys stored in [FlutterSecureStorage] (encrypted Keychain / Keystore).
class SecureStorageKeys {
  SecureStorageKeys._();

  static const String accessToken = 'track_me_access_token';
  static const String refreshToken = 'track_me_refresh_token';
  static const String tokenExpiry = 'track_me_token_expiry';
  static const String userId = 'track_me_user_id';
  static const String businessId = 'track_me_business_id';
  static const String userRole = 'track_me_user_role';
  static const String userName = 'track_me_user_name';
  static const String userEmail = 'track_me_user_email';
  static const String userPhone = 'track_me_user_phone';
  static const String userDepartment = 'track_me_user_department';
  static const String userDesignation = 'track_me_user_designation';
  static const String userIsActive = 'track_me_user_is_active';
  static const String userProfileImage = 'track_me_user_profile_image';
  static const String biometricEnabled = 'track_me_biometric_enabled';
}

/// Keys stored in [SharedPreferences] (non-sensitive preferences).
class PrefKeys {
  PrefKeys._();

  static const String isOnboardingComplete = 'track_me_onboarding_complete';
  static const String themeMode = 'track_me_theme_mode';
  static const String language = 'track_me_language';
  static const String fcmToken = 'track_me_fcm_token';
  static const String lastSyncTimestamp = 'track_me_last_sync';
  static const String notificationsEnabled = 'track_me_notifications_enabled';
  static const String isPrivacyPolicyAccepted = 'track_me_privacy_policy_accepted';
  static const String biometricEnabled = 'track_me_biometric_enabled';
}
