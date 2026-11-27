import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_format.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_geometry.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_models.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_solver.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_templates.dart';

math.Point<double> pt(double x, double y) => math.Point<double>(x, y);

CircuitDoc twoParts() => const CircuitDoc(id: 'd', name: 'Uji')
    .addPart(
      const PlacedPart(
        id: 'p1',
        kind: PartKind.resistor,
        x: 100,
        y: 100,
        value: 330,
      ),
    )
    .addPart(const PlacedPart(id: 'p2', kind: PartKind.led, x: 300, y: 100));

void main() {
  group('operasi dokumen', () {
    test('ID komponen dan kabel berurutan', () {
      var doc = twoParts();
      expect(doc.nextPartId(), 'p3');
      expect(doc.nextWireId(), 'w1');
      doc = doc.addWire(const PinRef('p1', 1), const PinRef('p2', 0));
      expect(doc.nextWireId(), 'w2');
    });

    test('kabel ganda, pin sama, dan komponen tidak ada ditolak', () {
      var doc = twoParts();
      doc = doc.addWire(const PinRef('p1', 1), const PinRef('p2', 0));

      expect(
        doc.wireIssue(const PinRef('p1', 1), const PinRef('p2', 0)),
        isNotNull,
      );
      expect(
        doc.wireIssue(const PinRef('p2', 0), const PinRef('p1', 1)),
        isNotNull,
      );
      expect(
        doc.wireIssue(const PinRef('p1', 0), const PinRef('p1', 0)),
        isNotNull,
      );
      expect(
        doc.wireIssue(const PinRef('p1', 0), const PinRef('zz', 0)),
        isNotNull,
      );
      expect(
        doc.wireIssue(const PinRef('p1', 0), const PinRef('p2', 1)),
        isNull,
      );

      final unchanged = doc.addWire(
        const PinRef('p1', 1),
        const PinRef('p2', 0),
      );
      expect(unchanged.wires.length, 1);
    });

    test('menghapus komponen ikut menghapus kabelnya', () {
      var doc = twoParts();
      doc = doc.addWire(const PinRef('p1', 1), const PinRef('p2', 0));
      doc = doc.removePart('p1');
      expect(doc.parts.length, 1);
      expect(doc.wires, isEmpty);
    });

    test('snap ke grid 20', () {
      expect(CircuitDoc.snap(29), 20);
      expect(CircuitDoc.snap(31), 40);
      expect(CircuitDoc.snap(-9), 0);
    });
  });

  group('geometri', () {
    test('posisi pin mengikuti putaran', () {
      PlacedPart at(int r) => PlacedPart(
        id: 'p',
        kind: PartKind.resistor,
        x: 100,
        y: 100,
        rotation: r,
      );

      expect(at(0).pinPosition(0), pt(60, 100));
      expect(at(0).pinPosition(1), pt(140, 100));
      expect(at(1).pinPosition(0), pt(100, 60));
      expect(at(1).pinPosition(1), pt(100, 140));
      expect(at(2).pinPosition(0), pt(140, 100));
      expect(at(3).pinPosition(0), pt(100, 140));
    });

    test('toLocal adalah kebalikan toWorld untuk semua putaran', () {
      for (var r = 0; r < 4; r++) {
        final p = PlacedPart(
          id: 'p',
          kind: PartKind.led,
          x: 50,
          y: 70,
          rotation: r,
        );
        final w = p.toWorld(13, -7);
        final l = p.toLocal(w.x, w.y);
        expect(l.x, closeTo(13, 1e-9));
        expect(l.y, closeTo(-7, 1e-9));
      }
    });

    test(
      'hit test: pin lebih utama dari badan, lalu badan, kabel, dan kosong',
      () {
        var doc = twoParts();
        doc = doc.addWire(const PinRef('p1', 1), const PinRef('p2', 0));

        final pin = hitTest(doc, pt(62, 102));
        expect(pin, isA<HitPin>());
        expect((pin as HitPin).pin, const PinRef('p1', 0));

        expect(hitTest(doc, pt(100, 100)), isA<HitPart>());
        expect(hitTest(doc, pt(200, 104)), isA<HitWire>());
        expect(hitTest(doc, pt(600, 600)), isA<HitNothing>());
      },
    );
  });

  group('penyimpanan JSON', () {
    test('bolak-balik mempertahankan komponen dan kabel', () {
      var doc = twoParts();
      doc = doc.addWire(const PinRef('p1', 1), const PinRef('p2', 0));
      final restored = CircuitDoc.tryFromJson(
        jsonDecode(jsonEncode(doc.toJson())),
      );

      expect(restored, isNotNull);
      expect(restored!.parts, doc.parts);
      expect(restored.wires.length, 1);
      expect(restored.wires.first.a, const PinRef('p1', 1));
      expect(restored.name, 'Uji');
    });

    test('data rusak dilewati tanpa crash', () {
      expect(CircuitDoc.tryFromJson('x'), isNull);
      expect(CircuitDoc.tryFromJson({'name': 'tanpa id'}), isNull);

      final doc = CircuitDoc.tryFromJson({
        'id': 'd',
        'name': '',
        'parts': [
          {'id': 'p1', 'kind': 'resistor', 'x': 0, 'y': 0, 'value': 100},
          {'id': 'p2', 'kind': 'tidak-ada', 'x': 0, 'y': 0},
          {'id': 'p1', 'kind': 'led', 'x': 0, 'y': 0},
          'sampah',
        ],
        'wires': [
          {'aPart': 'p1', 'aPin': 0, 'bPart': 'hilang', 'bPin': 0},
          {'aPart': 'p1', 'aPin': 0, 'bPart': 'p1', 'bPin': 1},
        ],
      });
      expect(doc!.parts.length, 1);
      expect(doc.parts.first.kind, PartKind.resistor);
      expect(doc.wires.length, 1);
      expect(doc.name, 'Tanpa nama');
    });
  });

  test('format nilai', () {
    expect(formatOhms(330), '330 Ω');
    expect(formatOhms(1000), '1 kΩ');
    expect(formatOhms(2200), '2.2 kΩ');
    expect(formatOhms(4700000), '4.7 MΩ');
    expect(formatVolts(9), '9 V');
    expect(formatVolts(4.5), '4.5 V');
    expect(formatCurrent(0.0205), '20.5 mA');
    expect(formatCurrent(9), '9.00 A');
    expect(formatCurrent(0), '0.0 mA');
    expect(formatPower(0.5), '500.0 mW');
  });

  group('contoh rangkaian', () {
    CircuitSolution solveTemplate(String id) {
      final t = circuitTemplates.firstWhere((t) => t.id == id);
      return CircuitSolver.solve(t.build('x', t.title));
    }

    test('semua contoh terbangun dengan kabel lengkap', () {
      final expectedWires = {
        'led-basic': 3,
        'led-no-resistor': 2,
        'switch-lamp': 3,
        'parallel-led': 6,
        'rc-charge': 3,
        'pot-dimmer': 4,
        'diode-direction': 4,
        'esp32-blink': 3,
        'esp32-switch': 5,
      };
      for (final t in circuitTemplates) {
        final doc = t.build('x', t.title);
        expect(doc.wires.length, expectedWires[t.id], reason: t.id);
      }
    });

    test('LED dan resistor: menyala dan aman', () {
      final s = solveTemplate('led-basic');
      expect(s.readingOf('p3').lit, isTrue);
      expect(s.warnings, isEmpty);
    });

    test('LED tanpa resistor: berbahaya', () {
      final s = solveTemplate('led-no-resistor');
      expect(s.readingOf('p2').overload, isTrue);
    });

    test('saklar dan lampu: awalnya padam, setelah ditutup menyala', () {
      final t = circuitTemplates.firstWhere((t) => t.id == 'switch-lamp');
      final doc = t.build('x', t.title);
      expect(CircuitSolver.solve(doc).readingOf('p3').lit, isFalse);

      final closed = doc.replacePart(doc.partById('p2')!.copyWith(variant: 1));
      final s = CircuitSolver.solve(closed);
      expect(s.readingOf('p3').lit, isTrue);
      expect(s.readingOf('p3').overload, isFalse);
    });

    test('dua LED paralel: keduanya menyala', () {
      final s = solveTemplate('parallel-led');
      expect(s.readingOf('p3').glow, greaterThan(0.9));
      expect(s.readingOf('p5').glow, greaterThan(0.9));
    });
  });
}
