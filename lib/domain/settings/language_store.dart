import '../../core/l10n/app_language.dart';

/// Tempat menyimpan pilihan bahasa pengguna.
abstract class LanguageStore {
  Future<AppLanguage> load();

  Future<void> save(AppLanguage language);
}
