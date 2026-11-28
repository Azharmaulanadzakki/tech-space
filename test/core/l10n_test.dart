import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/core/l10n/app_language.dart';
import 'package:smk_tkj_lms/core/l10n/catalog_en.dart';
import 'package:smk_tkj_lms/core/l10n/l10n.dart';

/// Semua penanda `{nama}` di dalam sebuah teks.
Set<String> _markers(String text) =>
    RegExp(r'\{(\w+)\}').allMatches(text).map((m) => m.group(1)!).toSet();

void main() {
  setUp(() => L10n.use(AppLanguage.indonesian));
  tearDown(() => L10n.use(AppLanguage.indonesian));

  group('L10n.t', () {
    test('bawaan memakai bahasa Indonesia', () {
      expect(L10n.language, AppLanguage.indonesian);
      expect(L10n.t('Keluar'), 'Keluar');
      expect(L10n.t('Belum ada proyek.'), 'Belum ada proyek.');
    });

    test('bahasa Inggris memakai katalog', () {
      L10n.use(AppLanguage.english);
      expect(L10n.t('Keluar'), 'Log out');
      expect(L10n.t('Beranda'), 'Home');
      expect(L10n.t('Kursus'), 'Courses');
    });

    test('teks yang belum ada di katalog tetap tampil apa adanya', () {
      L10n.use(AppLanguage.english);
      expect(
        L10n.t('Teks yang belum diterjemahkan'),
        'Teks yang belum diterjemahkan',
      );
    });

    test('penanda diisi menurut argumen', () {
      L10n.use(AppLanguage.english);
      expect(L10n.t('Halo, {nama} ', {'nama': 'Budi'}), 'Hello, Budi ');
      expect(
        L10n.t('{n} komponen · {m} kabel', {'n': 3, 'm': 4}),
        '3 components · 4 wires',
      );
    });

    test('penanda juga diisi pada bahasa Indonesia', () {
      expect(
        L10n.t('{n} komponen · {m} kabel', {'n': 3, 'm': 4}),
        '3 komponen · 4 kabel',
      );
    });
  });

  group('katalog', () {
    test('tidak ada terjemahan kosong', () {
      englishCatalog.forEach((key, value) {
        expect(value.trim(), isNotEmpty, reason: key);
      });
    });

    test('entri yang tidak berubah hanya istilah yang memang sama', () {
      const allowed = {
        'Email',
        'Password',
        'Admin',
        'Register',
        'Login',
        'Wiper',
        'Program',
        'Pin',
        'Resistor',
        'Pre-test',
        'Post-test',
        'Edit',
        'Reset',
        'LED',
        'ESP32',
        'ON',
        'OFF',
        'Pin {n} {level}',
        'Marker: {n}',
      };
      final same = englishCatalog.entries
          .where((e) => e.key == e.value)
          .map((e) => e.key)
          .toSet();
      expect(
        same.difference(allowed),
        isEmpty,
        reason: 'entri ini belum diterjemahkan: ${same.difference(allowed)}',
      );
    });

    test('penanda pada kunci dan terjemahan selalu cocok', () {
      englishCatalog.forEach((key, value) {
        expect(
          _markers(value),
          _markers(key),
          reason: 'penanda tidak cocok untuk "$key"',
        );
      });
    });

    test('katalog sudah mencakup layar utama', () {
      expect(englishCatalog.length, greaterThan(150));
      for (final key in [
        'Keluar',
        'Beranda',
        'Kursus',
        'Profil',
        'Selamat Datang',
        'Mulai simulasi',
        'Program blok',
      ]) {
        expect(englishCatalog.containsKey(key), isTrue, reason: key);
      }
    });
  });

  group('AppLanguage', () {
    test('kode bahasa dan nama', () {
      expect(AppLanguage.indonesian.code, 'id');
      expect(AppLanguage.english.code, 'en');
      expect(AppLanguage.indonesian.label, 'Bahasa Indonesia');
      expect(AppLanguage.english.label, 'English');
      expect(AppLanguage.fromCode('en'), AppLanguage.english);
    });

    test('kode tak dikenal kembali ke Indonesia', () {
      expect(AppLanguage.fromCode('fr'), AppLanguage.indonesian);
      expect(AppLanguage.fromCode(null), AppLanguage.indonesian);
    });
  });
}
