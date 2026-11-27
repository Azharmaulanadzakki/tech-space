import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/app_language.dart';
import '../../domain/settings/language_store.dart';

/// Pilihan bahasa disimpan di penyimpanan lokal perangkat.
/// Jika gagal dibaca, aplikasi kembali ke bahasa Indonesia.
class PrefsLanguageStore implements LanguageStore {
  static const _key = 'app_language';

  @override
  Future<AppLanguage> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return AppLanguage.fromCode(prefs.getString(_key));
    } catch (_) {
      return AppLanguage.indonesian;
    }
  }

  @override
  Future<void> save(AppLanguage language) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, language.code);
    } catch (_) {
      // Gagal menyimpan tidak boleh menghalangi pemakaian aplikasi.
    }
  }
}
