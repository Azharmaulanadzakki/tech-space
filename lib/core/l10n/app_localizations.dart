import 'package:flutter/widgets.dart';

import 'app_language.dart';

/// Objek terjemahan yang dipasang lewat [Localizations], supaya widget yang
/// memakainya ikut dibangun ulang begitu bahasa berganti.
class AppLocalizations {
  const AppLocalizations(this.language);

  final AppLanguage language;

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// Null jika delegate belum terpasang (misalnya pada tes widget terpisah).
  static AppLocalizations? of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLanguage.values.any((l) => l.code == locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(AppLanguage.fromCode(locale.languageCode));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
