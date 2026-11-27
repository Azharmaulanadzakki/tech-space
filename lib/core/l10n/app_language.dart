import 'package:flutter/widgets.dart';

/// Bahasa yang tersedia di aplikasi. Indonesia adalah bawaan.
enum AppLanguage {
  indonesian('id', 'Bahasa Indonesia', 'ID'),
  english('en', 'English', 'EN');

  const AppLanguage(this.code, this.label, this.short);

  /// Kode bahasa untuk [Locale].
  final String code;

  /// Nama bahasa seperti yang ditulis penuturnya sendiri.
  final String label;

  /// Singkatan untuk tombol ringkas.
  final String short;

  Locale get locale => Locale(code);

  static AppLanguage fromCode(String? code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return AppLanguage.indonesian;
  }
}
