import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_translations.dart';

final languageProvider = StateNotifierProvider<LanguageNotifier, AppLanguage>((ref) {
  return LanguageNotifier();
});

class LanguageNotifier extends StateNotifier<AppLanguage> {
  LanguageNotifier() : super(AppTranslations.supportedLanguages.first);

  AppLanguage get currentAppLanguage => state;

  void setLanguage(String code) {
    state = AppTranslations.supportedLanguages.firstWhere(
      (lang) => lang.code == code,
      orElse: () => AppTranslations.supportedLanguages.first,
    );
  }

  String translate(String key) {
    return AppTranslations.translate(key, state.code);
  }
}
