import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/domain/entities/progress_weights.dart';

void main() {
  group('balanced (genapkan jadi 100)', () {
    test('pre-test 0: 0/40/30/20 menjadi 0/44.5/33.3/22.2', () {
      final w = const ProgressWeights(
        preTest: 0,
        materials: 40,
        game: 30,
        postTest: 20,
      ).balanced(hasGame: true) as ProgressWeights;

      expect(w.preTest, 0);
      expect(w.materials, closeTo(44.5, 1e-9));
      expect(w.game, closeTo(33.3, 1e-9));
      expect(w.postTest, closeTo(22.2, 1e-9));
      expect(w.applicableTotal(hasGame: true), closeTo(100, 1e-9));
    });

    test(
      'course tanpa simulasi: bobot simulasi dibiarkan, sisanya jadi 100',
      () {
        final w = const ProgressWeights(
          preTest: 0,
          materials: 40,
          game: 30,
          postTest: 20,
        ).balanced(hasGame: false) as ProgressWeights;

        expect(w.materials, closeTo(66.7, 1e-9));
        expect(w.game, 30);
        expect(w.postTest, closeTo(33.3, 1e-9));
        expect(w.applicableTotal(hasGame: false), closeTo(100, 1e-9));
      },
    );

    test('pembagian seri: sisa pembulatan jatuh ke aktivitas terdepan', () {
      final w = const ProgressWeights(
        preTest: 1,
        materials: 1,
        game: 1,
        postTest: 0,
      ).balanced(hasGame: true) as ProgressWeights;

      expect(w.preTest, closeTo(33.4, 1e-9));
      expect(w.materials, closeTo(33.3, 1e-9));
      expect(w.game, closeTo(33.3, 1e-9));
      expect(w.postTest, 0);
    });

    test('bobot yang sudah 100 tidak berubah', () {
      final w = const ProgressWeights().balanced(hasGame: true) as ProgressWeights;
      expect(w.preTest, closeTo(10, 1e-9));
      expect(w.materials, closeTo(40, 1e-9));
      expect(w.game, closeTo(30, 1e-9));
      expect(w.postTest, closeTo(20, 1e-9));
    });

    test('total nol dikembalikan apa adanya', () {
      const zero = ProgressWeights(
        preTest: 0,
        materials: 0,
        game: 0,
        postTest: 0,
      );
      expect(zero.balanced(hasGame: true), zero);
    });
  });

  group('shares (porsi per aktivitas)', () {
    test('post-test saja tanpa pre-test, dengan simulasi', () {
      final s = const ProgressWeights(
        preTest: 0,
        materials: 40,
        game: 30,
        postTest: 30,
      ).shares(hasGame: true);

      expect(s['preTest'], 0);
      expect(s['materials'], closeTo(40, 1e-9));
      expect(s['game'], closeTo(30, 1e-9));
      expect(s['postTest'], closeTo(30, 1e-9));
    });

    test('tanpa simulasi: porsi dinormalkan ke sisanya', () {
      final s = const ProgressWeights(
        preTest: 0,
        materials: 40,
        game: 30,
        postTest: 30,
      ).shares(hasGame: false);

      expect(s['game'], 0);
      expect(s['materials'], closeTo(57.142857, 1e-5));
      expect(s['postTest'], closeTo(42.857142, 1e-5));
    });
  });

  group('validationError', () {
    test('minimal satu aktivitas harus berbobot', () {
      const zero = ProgressWeights(
        preTest: 0,
        materials: 0,
        game: 0,
        postTest: 0,
      );
      expect(zero.validationError(hasGame: true), isNotNull);

      // Hanya bobot simulasi, tetapi course tanpa simulasi: tidak ada yang dihitung.
      const gameOnly = ProgressWeights(
        preTest: 0,
        materials: 0,
        game: 50,
        postTest: 0,
      );
      expect(gameOnly.validationError(hasGame: false), isNotNull);
      expect(gameOnly.validationError(hasGame: true), isNull);
    });

    test('negatif dan melebihi batas ditolak', () {
      expect(
        const ProgressWeights(preTest: -1).validationError(hasGame: true),
        isNotNull,
      );
      expect(
        const ProgressWeights(materials: 1001).validationError(hasGame: true),
        isNotNull,
      );
      expect(const ProgressWeights().validationError(hasGame: true), isNull);
    });
  });

  group('fromTexts', () {
    WeightsParse parse(
      String a,
      String b,
      String c,
      String d, {
      bool game = true,
    }) => ProgressWeights.fromTexts(
      preTest: a,
      materials: b,
      game: c,
      postTest: d,
      hasGame: game,
    );

    test('angka valid termasuk koma desimal dan nol', () {
      final r = parse('0', '40', '30', '33,3');
      expect(r.ok, isTrue);
      expect(r.weights!.preTest, 0);
      expect(r.weights!.postTest, closeTo(33.3, 1e-9));
    });

    test('isian bukan angka atau kosong ditolak dengan pesan yang menyebut kolomnya', () {
      final bad = parse('abc', '40', '30', '20');
      expect(bad.ok, isFalse);
      expect(bad.error, contains('Pre-test'));

      final empty = parse('10', '', '30', '20');
      expect(empty.ok, isFalse);
      expect(empty.error, contains('Materi'));
    });

    test('semua nol ditolak', () {
      expect(parse('0', '0', '0', '0').ok, isFalse);
    });
  });

  test('bobot yang sama dianggap setara', () {
    expect(const ProgressWeights(), const ProgressWeights(preTest: 10));
    expect(
      const ProgressWeights() == const ProgressWeights(preTest: 11),
      isFalse,
    );
  });
}
