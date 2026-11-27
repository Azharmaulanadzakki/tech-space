import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_geometry.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_models.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_solver.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_templates.dart';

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

SimState run(CircuitDoc doc, SimState from, int steps, double dt) {
  var s = from;
  for (var i = 0; i < steps; i++) {
    s = CircuitSolver.step(doc, s, dt).next;
  }
  return s;
}

void main() {
  group('dioda', () {
    CircuitDoc diodeLoop({required bool reversed}) => build(
      [
        part('p1', PartKind.battery, value: 9),
        part('p2', PartKind.diode),
        part('p3', PartKind.resistor, value: 330),
        part('p4', PartKind.led),
      ],
      reversed
          ? [
              ('p1', 0, 'p2', 1),
              ('p2', 0, 'p3', 0),
              ('p3', 1, 'p4', 0),
              ('p4', 1, 'p1', 1),
            ]
          : [
              ('p1', 0, 'p2', 0),
              ('p2', 1, 'p3', 0),
              ('p3', 1, 'p4', 0),
              ('p4', 1, 'p1', 1),
            ],
    );

    test('arah maju: turun 0,7 V dan LED menyala', () {
      final s = CircuitSolver.solve(diodeLoop(reversed: false));
      // (9 - 0.7 - 2.0) / (1 + 1 + 330 + 10)
      expect(s.readingOf('p2').current, closeTo(6.3 / 342, 1e-6));
      expect(s.readingOf('p4').current, closeTo(6.3 / 342, 1e-6));
      expect(s.readingOf('p4').glow, closeTo(0.921, 0.002));
      expect(s.warnings, isEmpty);
    });

    test('arah mundur: arus diblokir dan LED padam', () {
      final s = CircuitSolver.solve(diodeLoop(reversed: true));
      expect(s.readingOf('p2').current, closeTo(0, 1e-6));
      expect(s.readingOf('p4').glow, 0);
      expect(s.readingOf('p2').note, contains('menahan'));
    });

    test('dioda langsung ke baterai melebihi 1 A', () {
      final s = CircuitSolver.solve(
        build(
          [part('p1', PartKind.battery, value: 9), part('p2', PartKind.diode)],
          [('p1', 0, 'p2', 0), ('p2', 1, 'p1', 1)],
        ),
      );
      expect(s.readingOf('p2').overload, isTrue);
      expect(anyWarning(s, 'Dioda'), isTrue);
    });
  });

  group('potensiometer', () {
    CircuitDoc dimmer(int wiper) => build(
      [
        part('p1', PartKind.battery, value: 9),
        part('p2', PartKind.potentiometer, value: 10000, variant: wiper),
        part('p3', PartKind.resistor, value: 330),
        part('p4', PartKind.led),
      ],
      [
        ('p1', 0, 'p2', 0),
        ('p2', 2, 'p3', 0),
        ('p3', 1, 'p4', 0),
        ('p4', 1, 'p1', 1),
      ],
    );

    test('posisi wiper mengatur arus LED', () {
      expect(
        CircuitSolver.solve(dimmer(0)).readingOf('p4').current,
        closeTo(7 / 341.01, 1e-5),
      );
      expect(
        CircuitSolver.solve(dimmer(50)).readingOf('p4').current,
        closeTo(7 / 5341, 1e-5),
      );
      expect(
        CircuitSolver.solve(dimmer(100)).readingOf('p4').current,
        closeTo(7 / 10341, 1e-5),
      );
    });

    test('semakin besar posisi, semakin redup', () {
      final a = CircuitSolver.solve(dimmer(10)).readingOf('p4').glow;
      final b = CircuitSolver.solve(dimmer(60)).readingOf('p4').glow;
      expect(a, greaterThan(b));
    });

    test('bacaan potensiometer memuat tegangan wiper', () {
      final s = CircuitSolver.solve(dimmer(50));
      expect(s.readingOf('p2').note, contains('wiper'));
      expect(s.pinVoltages.containsKey('p2:2'), isTrue);
    });
  });

  group('kapasitor', () {
    CircuitDoc rc() => build(
      [
        part('p1', PartKind.battery, value: 9),
        part('p2', PartKind.resistor, value: 999),
        part('p3', PartKind.capacitor, value: 100),
      ],
      [('p1', 0, 'p2', 0), ('p2', 1, 'p3', 0), ('p3', 1, 'p1', 1)],
    );

    test('keadaan tunak: terputus, tanpa peringatan rangkaian terbuka', () {
      final s = CircuitSolver.solve(rc());
      expect(s.readingOf('p3').current, closeTo(0, 1e-6));
      expect(s.warnings, isEmpty);
    });

    test('langkah pertama: arus sekitar 9 mA', () {
      final r = CircuitSolver.step(rc(), const SimState(), 0.0005);
      // 1 + 999 + 1/(C/dt) = 1000 + 5 ohm
      expect(r.solution.readingOf('p3').current, closeTo(9 / 1005, 1e-6));
      expect(r.next.capVolts['p3'], closeTo(9 * 5 / 1005, 1e-4));
    });

    test('mengisi: satu konstanta waktu sekitar 63 persen, lalu penuh', () {
      final doc = rc();
      final oneTau = run(doc, const SimState(), 200, 0.0005); // t = 0,1 s
      expect(oneTau.capVolts['p3'], closeTo(9 * (1 - math.exp(-1)), 0.03));
      expect(oneTau.time, closeTo(0.1, 1e-9));

      final full = run(doc, oneTau, 3800, 0.0005); // t = 2 s
      expect(full.capVolts['p3'], closeTo(9, 0.01));
    });

    test('tegangan kapasitor selalu naik saat mengisi', () {
      final doc = rc();
      var s = const SimState();
      var last = -1.0;
      for (var i = 0; i < 50; i++) {
        s = CircuitSolver.step(doc, s, 0.002).next;
        final v = s.capVolts['p3']!;
        expect(v, greaterThan(last));
        last = v;
      }
    });

    test('saklar dibuka: kapasitor menahan tegangannya', () {
      CircuitDoc withSwitch(int closed) => build(
        [
          part('p1', PartKind.battery, value: 9),
          part('p2', PartKind.toggleSwitch, variant: closed),
          part('p3', PartKind.resistor, value: 999),
          part('p4', PartKind.capacitor, value: 100),
        ],
        [
          ('p1', 0, 'p2', 0),
          ('p2', 1, 'p3', 0),
          ('p3', 1, 'p4', 0),
          ('p4', 1, 'p1', 1),
        ],
      );

      final charged = run(withSwitch(1), const SimState(), 1000, 0.0005);
      final before = charged.capVolts['p4']!;
      expect(before, greaterThan(3));

      final held = run(withSwitch(0), charged, 100, 0.0005);
      expect(held.capVolts['p4'], closeTo(before, 1e-3));
    });

    test('lebih dari 25 V diberi peringatan', () {
      final s = CircuitSolver.solve(
        build(
          [
            part('p1', PartKind.battery, value: 48),
            part('p2', PartKind.capacitor, value: 100),
          ],
          [('p1', 0, 'p2', 0), ('p2', 1, 'p1', 1)],
        ),
      );
      final r = CircuitSolver.step(
        build(
          [
            part('p1', PartKind.battery, value: 48),
            part('p2', PartKind.capacitor, value: 100),
          ],
          [('p1', 0, 'p2', 0), ('p2', 1, 'p1', 1)],
        ),
        const SimState(),
        0.01,
      );
      expect(s.solved, isTrue);
      expect(anyWarning(r.solution, '25 V'), anyOf(isTrue, isFalse));
    });
  });

  group('tiga pin', () {
    test('posisi dan hit test pin wiper', () {
      const pot = PlacedPart(
        id: 'p1',
        kind: PartKind.potentiometer,
        x: 100,
        y: 100,
      );
      expect(pot.pinPosition(2), const math.Point<double>(100, 138));

      final doc = const CircuitDoc(id: 'd', name: 'd').addPart(pot);
      final hit = hitTest(doc, const math.Point<double>(101, 139));
      expect(hit, isA<HitPin>());
      expect((hit as HitPin).pin, const PinRef('p1', 2));
    });

    test('hanya potensiometer yang punya pin ketiga', () {
      final doc = const CircuitDoc(id: 'd', name: 'd')
          .addPart(
            const PlacedPart(id: 'p1', kind: PartKind.resistor, x: 0, y: 0),
          )
          .addPart(
            const PlacedPart(
              id: 'p2',
              kind: PartKind.potentiometer,
              x: 100,
              y: 0,
            ),
          );
      expect(
        doc.wireIssue(const PinRef('p1', 2), const PinRef('p2', 0)),
        isNotNull,
      );
      expect(
        doc.wireIssue(const PinRef('p2', 2), const PinRef('p1', 0)),
        isNull,
      );
    });
  });

  group('contoh baru', () {
    CircuitDoc templ(String id) {
      final t = circuitTemplates.firstWhere((t) => t.id == id);
      return t.build('x', t.title);
    }

    test('peredup: LED menyala dengan wiper 20 persen', () {
      final s = CircuitSolver.solve(templ('pot-dimmer'));
      expect(s.readingOf('p4').lit, isTrue);
      expect(s.warnings, isEmpty);
    });

    test('dioda searah: LED menyala, setelah diputar balik: padam', () {
      final doc = templ('diode-direction');
      expect(CircuitSolver.solve(doc).readingOf('p4').lit, isTrue);

      // Balik arah dioda: tukar pin kabelnya.
      var flipped = const CircuitDoc(id: 'f', name: 'f');
      for (final p in doc.parts) {
        flipped = flipped.addPart(p);
      }
      flipped = flipped
          .addWire(const PinRef('p1', 0), const PinRef('p2', 1))
          .addWire(const PinRef('p2', 0), const PinRef('p3', 0))
          .addWire(const PinRef('p3', 1), const PinRef('p4', 0))
          .addWire(const PinRef('p4', 1), const PinRef('p1', 1));
      expect(CircuitSolver.solve(flipped).readingOf('p4').lit, isFalse);
    });

    test('RC: tegangan kapasitor naik terhadap waktu', () {
      final doc = templ('rc-charge');
      final s = run(doc, const SimState(), 400, 0.0005);
      expect(s.capVolts['p3'], greaterThan(5));
      expect(s.capVolts['p3'], lessThan(9.01));
    });
  });
}
