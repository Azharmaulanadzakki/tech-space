import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/l10n/l10n.dart';
import '../../../domain/settings/language_store.dart';

/// Bahasa antarmuka yang sedang dipakai. Indonesia adalah bawaannya.
class LanguageCubit extends Cubit<AppLanguage> {
  LanguageCubit(this._store) : super(AppLanguage.indonesian);

  final LanguageStore _store;

  /// Membaca pilihan tersimpan. Aman dipanggil sekali saat aplikasi mulai.
  Future<void> load() async {
    final saved = await _store.load();
    L10n.use(saved);
    if (isClosed) return;
    emit(saved);
  }

  Future<void> select(AppLanguage language) async {
    if (language == state) return;
    // Variabel global harus sudah berganti sebelum emit, karena teks dibaca
    // saat pohon widget dibangun ulang.
    L10n.use(language);
    emit(language);
    await _store.save(language);
  }

  /// Berganti antara Indonesia dan Inggris, untuk tombol pintas.
  Future<void> toggle() => select(
    state == AppLanguage.indonesian
        ? AppLanguage.english
        : AppLanguage.indonesian,
  );
}
