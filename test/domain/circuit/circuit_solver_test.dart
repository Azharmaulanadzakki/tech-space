import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_models.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_solver.dart';

PlacedPart part(
  String id,
  PartKind kind, {
  double value = 0,
  int variant = 0,
}) =>
    PlacedPart(id: id, kind: kind, x: 0, y: 0, value: value, variant: variant);

CircuitDoc build(
  List<PlacedPart> parts,
  List<(String, int, String, int)> wires,
) {
  var doc = const CircuitDoc(id: 't', name: 't');
  for (final p in parts) {
    doc = doc.addPart(p);
  }
  for (final w in wires) {
    doc = doc.addWire(PinRef(w.$1, w.$2), PinRef(w.$3, w.$4));
  }
  return doc;
}

bool anyWarning(CircuitSolution s, String text) =>
    s.warnings.any((w) => w.contains(text));

void main() {
  group('LED dengan resistor', () {
    CircuitDoc ledLoop({double ohms = 330, bool reversed = false}) => build(
      [
        part('p1', PartKind.battery, value: 9),
        part('p2', PartKind.resistor, value: ohms),
        part('p3', PartKind.led),
      ],
      reversed
          ? [('p1', 0, 'p2', 0), ('p2', 1, 'p3', 1), ('p3', 0, 'p1', 1)]
          : [('p1', 0, 'p2', 0), ('p2', 1, 'p3', 0), ('p3', 1, 'p1', 1)],
    );

    test('arus 20,5 mA dan LED menyala penuh tanpa kelebihan arus', () {
      final s = CircuitSolver.solve(ledLoop());
      // (9 V - 2 V) / (1 + 330 + 10) ohm
      expect(s.readingOf('p3').current, closeTo(7 / 341, 1e-5));
      expect(s.readingOf('p1').current, closeTo(7 / 341, 1e-5));
      expect(s.readingOf('p3').glow, closeTo(1, 1e-9));
      expect(s.readingOf('p3').overload, isFalse);
      expect(s.warnings, isEmpty);
    });

    test('resistor lebih besar membuat LED lebih redup', () {
      final s = CircuitSolver.solve(ledLoop(ohms: 1000));
      expect(s.readingOf('p3').current, closeTo(7 / 1011, 1e-5));
      expect(s.readingOf('p3').glow, lessThan(0.4));
      expect(s.readingOf('p3').lit, isTrue);
    });

    test('LED terbalik tidak menyala dan ada peringatan', () {
      final s = CircuitSolver.solve(ledLoop(reversed: true));
      expect(s.readingOf('p3').glow, 0);
      expect(s.readingOf('p3').current, closeTo(0, 1e-6));
      expect(anyWarning(s, 'terbalik'), isTrue);
    });
  });

  test('LED tanpa resistor melebihi arus aman', () {
    final s = CircuitSolver.solve(
      build(
        [part('p1', PartKind.battery, value: 9), part('p2', PartKind.led)],
        [('p1', 0, 'p2', 0), ('p2', 1, 'p1', 1)],
      ),
    );
    expect(s.readingOf('p2').current, closeTo(7 / 11, 1e-4));
    expect(s.readingOf('p2').overload, isTrue);
    expect(anyWarning(s, 'LED'), isTrue);
  });

  test('tegangan baterai di bawah tegangan maju: LED mati', () {
    final s = CircuitSolver.solve(
      build(
        [
          part('p1', PartKind.battery, value: 1.5),
          part('p2', PartKind.resistor, value: 100),
          part('p3', PartKind.led),
        ],
        [('p1', 0, 'p2', 0), ('p2', 1, 'p3', 0), ('p3', 1, 'p1', 1)],
      ),
    );
    expect(s.readingOf('p3').glow, 0);
    expect(s.readingOf('p1').current, closeTo(0, 1e-6));
  });

  test('korsleting baterai', () {
    final s = CircuitSolver.solve(
      build([part('p1', PartKind.battery, value: 9)], [('p1', 0, 'p1', 1)]),
    );
    expect(s.readingOf('p1').current, closeTo(9, 1e-3));
    expect(s.readingOf('p1').overload, isTrue);
    expect(anyWarning(s, 'Korsleting'), isTrue);
  });

  group('saklar', () {
    CircuitDoc switchLoop(int variant) => build(
      [
        part('p1', PartKind.battery, value: 9),
        part('p2', PartKind.toggleSwitch, variant: variant),
        part('p3', PartKind.resistor, value: 330),
        part('p4', PartKind.led),
      ],
      [
        ('p1', 0, 'p2', 0),
        ('p2', 1, 'p3', 0),
        ('p3', 1, 'p4', 0),
        ('p4', 1, 'p1', 1),
      ],
    );

    test('terbuka: tidak ada arus dan ada peringatan rangkaian terbuka', () {
      final s = CircuitSolver.solve(switchLoop(0));
      expect(s.readingOf('p4').glow, 0);
      expect(anyWarning(s, 'belum tertutup'), isTrue);
    });

    test('tertutup: LED menyala', () {
      final s = CircuitSolver.solve(switchLoop(1));
      expect(s.readingOf('p4').current, closeTo(7 / 341.05, 1e-5));
      expect(s.readingOf('p4').lit, isTrue);
      expect(s.warnings, isEmpty);
    });
  });

  group('lampu', () {
    CircuitDoc lampLoop(double volts) => build(
      [part('p1', PartKind.battery, value: volts), part('p2', PartKind.lamp)],
      [('p1', 0, 'p2', 0), ('p2', 1, 'p1', 1)],
    );

    test('6 V: hampir terang penuh dan aman', () {
      final s = CircuitSolver.solve(lampLoop(6));
      expect(s.readingOf('p2').current, closeTo(6 / 61, 1e-4));
      expect(s.readingOf('p2').glow, closeTo(0.9675, 0.01));
      expect(s.readingOf('p2').overload, isFalse);
    });

    test('9 V: terlalu terang', () {
      final s = CircuitSolver.solve(lampLoop(9));
      expect(s.readingOf('p2').overload, isTrue);
      expect(anyWarning(s, 'Lampu'), isTrue);
    });
  });

  test('resistor 10 ohm di 9 V kepanasan', () {
    final s = CircuitSolver.solve(
      build(
        [
          part('p1', PartKind.battery, value: 9),
          part('p2', PartKind.resistor, value: 10),
        ],
        [('p1', 0, 'p2', 0), ('p2', 1, 'p1', 1)],
      ),
    );
    expect(s.readingOf('p2').overload, isTrue);
    expect(anyWarning(s, 'Resistor'), isTrue);
  });

  test('dua cabang LED paralel sama-sama menyala', () {
    final s = CircuitSolver.solve(
      build(
        [
          part('p1', PartKind.battery, value: 9),
          part('p2', PartKind.resistor, value: 330),
          part('p3', PartKind.led),
          part('p4', PartKind.resistor, value: 330),
          part('p5', PartKind.led),
        ],
        [
          ('p1', 0, 'p2', 0),
          ('p1', 0, 'p4', 0),
          ('p2', 1, 'p3', 0),
          ('p4', 1, 'p5', 0),
          ('p3', 1, 'p1', 1),
          ('p5', 1, 'p1', 1),
        ],
      ),
    );
    // 7 / (330 + 10 + 2 * 1) untuk masing-masing cabang.
    expect(s.readingOf('p3').current, closeTo(7 / 342, 1e-4));
    expect(s.readingOf('p5').current, closeTo(7 / 342, 1e-4));
    expect(s.readingOf('p1').current, closeTo(14 / 342, 1e-4));
  });

  group('kasus tepi', () {
    test('dokumen kosong', () {
      final s = CircuitSolver.solve(const CircuitDoc(id: 't', name: 't'));
      expect(s.solved, isTrue);
      expect(s.readings, isEmpty);
    });

    test('tanpa baterai: tidak crash dan arus nol', () {
      final s = CircuitSolver.solve(
        build([part('p1', PartKind.resistor, value: 100)], const []),
      );
      expect(s.solved, isTrue);
      expect(s.readingOf('p1').current, closeTo(0, 1e-9));
    });

    test('baterai tanpa kabel: peringatan rangkaian belum tertutup', () {
      final s = CircuitSolver.solve(
        build([part('p1', PartKind.battery, value: 9)], const []),
      );
      expect(anyWarning(s, 'belum tertutup'), isTrue);
    });

    test('hasil deterministik', () {
      final doc = build(
        [
          part('p1', PartKind.battery, value: 9),
          part('p2', PartKind.resistor, value: 330),
          part('p3', PartKind.led),
        ],
        [('p1', 0, 'p2', 0), ('p2', 1, 'p3', 0), ('p3', 1, 'p1', 1)],
      );
      final a = CircuitSolver.solve(doc);
      final b = CircuitSolver.solve(doc);
      expect(a.pinVoltages, b.pinVoltages);
      expect(a.readingOf('p3').current, b.readingOf('p3').current);
    });
  });
}
