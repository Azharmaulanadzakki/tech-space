import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/core/l10n/app_language.dart';
import 'package:smk_tkj_lms/core/l10n/app_localizations.dart';
import 'package:smk_tkj_lms/core/l10n/l10n.dart';
import 'package:smk_tkj_lms/domain/settings/language_store.dart';
import 'package:smk_tkj_lms/presentation/blocs/language/language_cubit.dart';

class _MemoryStore implements LanguageStore {
  _MemoryStore([this.saved = AppLanguage.indonesian]);

  AppLanguage saved;
  int saveCount = 0;

  @override
  Future<AppLanguage> load() async => saved;

  @override
  Future<void> save(AppLanguage language) async {
    saved = language;
    saveCount++;
  }
}

/// Meniru pemasangan di app.dart: locale mengikuti cubit, delegasi terpasang.
Widget _harness(LanguageCubit cubit) {
  return BlocProvider.value(
    value: cubit,
    child: BlocBuilder<LanguageCubit, AppLanguage>(
      builder: (context, language) => MaterialApp(
        locale: language.locale,
        supportedLocales: [for (final l in AppLanguage.values) l.locale],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                Text(context.tr('Keluar')),
                Text(context.tr('Beranda')),
                Text(
                  context.tr('{n} komponen · {m} kabel', {'n': 2, 'm': 3}),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  tearDown(() => L10n.use(AppLanguage.indonesian));

  testWidgets('teks di layar ikut berganti saat bahasa dipilih', (tester) async {
    final store = _MemoryStore();
    final cubit = LanguageCubit(store);
    addTearDown(cubit.close);

    await tester.pumpWidget(_harness(cubit));
    // Delegasi dimuat secara asinkron, jadi tunggu satu bingkai penuh.
    await tester.pumpAndSettle();
    expect(find.text('Keluar'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('2 komponen · 3 kabel'), findsOneWidget);

    await cubit.select(AppLanguage.english);
    await tester.pumpAndSettle();

    expect(find.text('Log out'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('2 components · 3 wires'), findsOneWidget);
    expect(find.text('Keluar'), findsNothing);
  });

  testWidgets('pilihan bahasa tersimpan dan dipakai saat dibuka lagi', (
    tester,
  ) async {
    final store = _MemoryStore();
    final first = LanguageCubit(store);
    addTearDown(first.close);

    await tester.pumpWidget(_harness(first));
    await tester.pumpAndSettle();
    await first.select(AppLanguage.english);
    await tester.pumpAndSettle();
    expect(store.saved, AppLanguage.english);
    expect(store.saveCount, 1);

    // Cubit baru, seperti aplikasi dibuka ulang.
    final second = LanguageCubit(store);
    addTearDown(second.close);
    await second.load();
    expect(second.state, AppLanguage.english);

    await tester.pumpWidget(_harness(second));
    await tester.pumpAndSettle();
    expect(find.text('Log out'), findsOneWidget);
  });

  testWidgets('toggle bolak-balik antara dua bahasa', (tester) async {
    final cubit = LanguageCubit(_MemoryStore());
    addTearDown(cubit.close);

    await tester.pumpWidget(_harness(cubit));
    await tester.pumpAndSettle();
    await cubit.toggle();
    await tester.pumpAndSettle();
    expect(cubit.state, AppLanguage.english);

    await cubit.toggle();
    await tester.pumpAndSettle();
    expect(cubit.state, AppLanguage.indonesian);
    expect(find.text('Keluar'), findsOneWidget);
  });

  testWidgets('memilih bahasa yang sama tidak menyimpan ulang', (tester) async {
    final store = _MemoryStore();
    final cubit = LanguageCubit(store);
    addTearDown(cubit.close);

    await tester.pumpWidget(_harness(cubit));
    await tester.pumpAndSettle();
    await cubit.select(AppLanguage.indonesian);
    expect(store.saveCount, 0);
  });
}
