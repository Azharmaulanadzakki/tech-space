import 'package:flutter/widgets.dart';

import 'app_language.dart';
import 'app_localizations.dart';
import 'catalog_en.dart';

/// Penerjemah teks aplikasi.
///
/// Kunci katalog adalah teks Indonesianya sendiri, jadi layar yang belum
/// diterjemahkan tetap tampil wajar (memakai teks aslinya) alih-alih kosong.
/// Teks dinamis memakai penanda `{nama}`:
///
/// ```dart
/// L10n.t('Halo {nama}', {'nama': user.name});
/// ```
class L10n {
  L10n._();

  static AppLanguage _language = AppLanguage.indonesian;

  static AppLanguage get language => _language;

  static bool get isEnglish => _language == AppLanguage.english;

  /// Dipakai oleh [LanguageCubit] sebelum pohon widget dibangun ulang.
  static void use(AppLanguage language) => _language = language;

  /// Terjemahan [source] menurut bahasa aktif, lalu isi penandanya.
  static String t(String source, [Map<String, Object?>? args]) {
    var text = isEnglish ? (englishCatalog[source] ?? source) : source;
    if (args == null || args.isEmpty) return text;
    for (final entry in args.entries) {
      text = text.replaceAll('{${entry.key}}', '${entry.value}');
    }
    return text;
  }

  /// Bentuk jamak sederhana untuk bahasa Inggris.
  static String plural(int count, String singular, String plural) =>
      count == 1 ? singular : plural;

  /// Jumlah entri yang sudah diterjemahkan, untuk layar pengaturan.
  static int get translatedCount => englishCatalog.length;
}

/// Pintasan terjemahan untuk widget.
///
/// Memakai [AppLocalizations.of] lebih dulu supaya widget ini tercatat sebagai
/// pendengar [Localizations]; tanpa itu, teks tidak ikut berubah saat bahasa
/// diganti karena [L10n.t] dibaca langsung dari variabel global.
extension L10nBuildContext on BuildContext {
  String tr(String source, [Map<String, Object?>? args]) {
    AppLocalizations.of(this);
    return L10n.t(source, args);
  }

  /// Untuk teks panjang (tagline, paragraf) yang lebih enak ditulis
  /// berpasangan daripada lewat katalog.
  String trRaw(String indonesian, String english) {
    AppLocalizations.of(this);
    return L10n.isEnglish ? english : indonesian;
  }
}
