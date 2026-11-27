import 'package:equatable/equatable.dart';

/// Hasil membaca bobot dari isian teks.
class WeightsParse {
  const WeightsParse({this.weights, this.error});

  final ProgressWeights? weights;
  final String? error;

  bool get ok => error == null && weights != null;
}

/// Bobot tiap aktivitas dalam menghitung persentase progress course.
/// Tidak harus berjumlah 100: hasil akhirnya dinormalkan. Bobot 0 berarti
/// aktivitas itu tidak dihitung dan tidak wajib.
class ProgressWeights extends Equatable {
  const ProgressWeights({
    this.preTest = 10,
    this.materials = 40,
    this.game = 30,
    this.postTest = 20,
  });

  final double preTest;
  final double materials;
  final double game;
  final double postTest;

  static const defaults = ProgressWeights();

  /// Batas atas isian admin, untuk mencegah angka tidak masuk akal.
  static const double maxWeight = 1000;

  Map<String, double> toMap() => {
    'preTest': preTest,
    'materials': materials,
    'game': game,
    'postTest': postTest,
  };

  /// Membaca bobot dari data Firestore.
  /// Mengembalikan null jika ada field hilang, bukan angka, negatif,
  /// atau seluruh bobot bernilai 0.
  static ProgressWeights? tryParse(Map<String, dynamic>? data) {
    if (data == null) return null;

    double? read(String key) {
      final value = data[key];
      if (value is! num) return null;
      final number = value.toDouble();
      if (number.isNaN || number.isInfinite || number < 0) return null;
      return number;
    }

    final pre = read('preTest');
    final materials = read('materials');
    final game = read('game');
    final post = read('postTest');

    if (pre == null || materials == null || game == null || post == null) {
      return null;
    }
    if (pre + materials + game + post <= 0) return null;

    return ProgressWeights(
      preTest: pre,
      materials: materials,
      game: game,
      postTest: post,
    );
  }

  /// Membaca bobot dari empat isian teks (koma desimal diterima).
  static WeightsParse fromTexts({
    required String preTest,
    required String materials,
    required String game,
    required String postTest,
    required bool hasGame,
  }) {
    double? read(String text) {
      final cleaned = text.trim().replaceAll(',', '.');
      if (cleaned.isEmpty) return null;
      final value = double.tryParse(cleaned);
      if (value == null || value.isNaN || value.isInfinite) return null;
      return value;
    }

    final values = <String, double?>{
      'Pre-test': read(preTest),
      'Materi': read(materials),
      'Simulasi': read(game),
      'Post-test': read(postTest),
    };

    for (final entry in values.entries) {
      if (entry.value == null) {
        return WeightsParse(error: 'Bobot ${entry.key} harus berupa angka.');
      }
    }

    final weights = ProgressWeights(
      preTest: values['Pre-test']!,
      materials: values['Materi']!,
      game: values['Simulasi']!,
      postTest: values['Post-test']!,
    );

    final error = weights.validationError(hasGame: hasGame);
    return error == null
        ? WeightsParse(weights: weights)
        : WeightsParse(error: error);
  }

  /// Jumlah bobot yang benar-benar dihitung. Bobot simulasi hanya dihitung
  /// pada course yang punya simulasi.
  double applicableTotal({required bool hasGame}) =>
      preTest + materials + (hasGame ? game : 0) + postTest;

  /// Pesan galat jika bobot tidak bisa dipakai, atau null jika valid.
  String? validationError({required bool hasGame}) {
    for (final v in [preTest, materials, game, postTest]) {
      if (v.isNaN || v.isInfinite) return 'Bobot harus berupa angka.';
      if (v < 0) return 'Bobot tidak boleh negatif.';
      if (v > maxWeight) return 'Bobot maksimal ${maxWeight.round()}.';
    }
    if (applicableTotal(hasGame: hasGame) <= 0) {
      return 'Minimal satu aktivitas harus punya bobot lebih dari 0.';
    }
    return null;
  }

  /// Porsi tiap aktivitas (persen) setelah dinormalkan.
  /// Kunci: preTest, materials, game, postTest.
  Map<String, double> shares({
    required bool hasGame,
    bool hasMaterials = true,
  }) {
    final w = <String, double>{
      'preTest': preTest,
      'materials': hasMaterials ? materials : 0.0,
      'game': hasGame ? game : 0.0,
      'postTest': postTest,
    };
    final total = w.values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return {for (final k in w.keys) k: 0.0};
    return {for (final e in w.entries) e.key: e.value / total * 100};
  }

  /// Bobot yang berlaku diskalakan agar totalnya tepat 100 (ketelitian 0,1).
  /// Bobot simulasi pada course tanpa simulasi dibiarkan apa adanya.
  ProgressWeights balanced({required bool hasGame}) {
    final parts = [preTest, materials, hasGame ? game : 0.0, postTest];
    final total = parts.fold<double>(0, (a, b) => a + b);
    if (total <= 0 || total.isNaN || total.isInfinite) return this;

    final raw = [for (final p in parts) p / total * 1000];
    final units = [for (final r in raw) r.floor()];
    var remainder = 1000 - units.fold<int>(0, (a, b) => a + b);

    // Sisa dibagikan ke bagian dengan pecahan terbesar. Seri: urutan terdepan.
    final order = List<int>.generate(parts.length, (i) => i)
      ..sort((a, b) {
        final byFraction = (raw[b] - units[b]).compareTo(raw[a] - units[a]);
        return byFraction != 0 ? byFraction : a.compareTo(b);
      });

    for (var k = 0; k < order.length && remainder > 0; k++) {
      units[order[k]]++;
      remainder--;
    }

    return ProgressWeights(
      preTest: units[0] / 10,
      materials: units[1] / 10,
      game: hasGame ? units[2] / 10 : game,
      postTest: units[3] / 10,
    );
  }

  @override
  List<Object?> get props => [preTest, materials, game, postTest];
}
