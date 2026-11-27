import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_models.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_program.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_simulator.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_solver.dart';
import 'package:smk_tkj_lms/domain/circuit/circuit_templates.dart';

PlacedPart part(
  String id,
  PartKind kind, {
  double value = 0,
  int variant = 0,
  List<ProgramBlock> program = const [],
}) => PlacedPart(
  id: id,
  kind: kind,
  x: 0,
  y: 0,
  value: value,
  variant: variant,
  program: program,
);

CircuitDoc build(
  List<PlacedPart> parts,
  List<(String, int, String, int)> wires, {
  BoardKind board = BoardKind.plain,
}) {
  var doc = CircuitDoc(id: 't', name: 't', board: board);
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

/// Rangkaian: 3V3 -> resistor -> LED -> GND.
CircuitDoc esp32Led({int supplyPin = esp32Pin3v3}) => build(
  [
    part('p1', PartKind.esp32),
    part('p2', PartKind.resistor, value: 330),
    part('p3', PartKind.led),
  ],
  [
    ('p1', supplyPin, 'p2', 0),
    ('p2', 1, 'p3', 0),
    ('p3', 1, 'p1', esp32GroundPin),
  ],
);

void main() {
  group('papan ESP32', () {
    test('punya 15 pin: 3V3, GND, VIN, dan 12 GPIO', () {
      expect(PartKind.esp32.pinCount, esp32Pins.length);
      expect(esp32Pins.length, 16);
      expect(esp32PinAt(esp32Pin3v3).label, '3V3');
      expect(esp32PinAt(esp32GroundPin).label, 'GND');
      expect(esp32PinAt(esp32Pin5v).label, 'VIN');
      expect(esp32GpioPins.length, 12);
      expect(esp32PinAt(3).label, 'GPIO2');
      expect(esp32PinAt(3).isGpio, isTrue);
    });

    test('pin papan tersusun dua kolom dan tidak bertumpuk', () {
      final p = part('p1', PartKind.esp32);
      final seen = <String>{};
      for (var pin = 0; pin < esp32Pins.length; pin++) {
        final pos = p.pinPosition(pin);
        expect(seen.add('${pos.x}:${pos.y}'), isTrue, reason: 'pin $pin');
        expect(pos.x.abs(), greaterThan(60));
      }
      // Pin 0 dan pin 1 berada di kolom kiri, pin terakhir di kolom kanan.
      expect(p.pinPosition(0).x, lessThan(0));
      expect(p.pinPosition(esp32Pins.length - 1).x, greaterThan(0));
    });

    test('badan papan lebih besar dari komponen biasa', () {
      final p = part('p1', PartKind.esp32);
      expect(p.containsBody(0, 0), isTrue);
      expect(p.containsBody(0, 70), isTrue);
      expect(p.containsBody(0, 120), isFalse);
      expect(p.containsBody(90, 0), isFalse);
    });

    test('pin 3V3 menyalakan LED tanpa baterai', () {
      final s = CircuitSolver.solve(esp32Led());
      // (3,3 - 2,0) / (0,5 + 330 + 10)
      expect(s.readingOf('p3').current, closeTo(1.3 / 340.5, 1e-5));
      expect(s.readingOf('p3').lit, isTrue);
      expect(s.readingOf('p1').overload, isFalse);
      expect(anyWarning(s, 'Korsleting'), isFalse);
    });

    test('pin VIN 5 V memberi arus lebih besar dari 3V3', () {
      final s = CircuitSolver.solve(esp32Led(supplyPin: esp32Pin5v));
      expect(s.readingOf('p3').current, closeTo(3.0 / 340.5, 1e-5));
    });

    test('GND papan menjadi acuan 0 V walau tanpa baterai', () {
      final s = CircuitSolver.solve(esp32Led());
      expect(s.pinVoltages['p1:$esp32GroundPin'], closeTo(0, 1e-9));
      expect(s.pinVoltages['p1:$esp32Pin3v3'], closeTo(3.3, 0.01));
    });

    test('pin GPIO mengambang: LED padam', () {
      final doc = esp32Led(supplyPin: 3);
      final s = CircuitSolver.solve(doc);
      expect(s.readingOf('p3').current, closeTo(0, 1e-6));
      expect(s.readingOf('p3').lit, isFalse);
    });

    test('GPIO HIGH menyalakan LED, GPIO LOW memadamkannya', () {
      final doc = esp32Led(supplyPin: 3);

      final high = CircuitSolver.step(
        doc,
        const SimState(gpio: {'p1:3': GpioDrive.high}),
        0.005,
      ).solution;
      // (3,3 - 2,0) / (50 + 330 + 10)
      expect(high.readingOf('p3').current, closeTo(1.3 / 390, 1e-5));
      expect(high.readingOf('p3').lit, isTrue);

      final low = CircuitSolver.step(
        doc,
        const SimState(gpio: {'p1:3': GpioDrive.low}),
        0.005,
      ).solution;
      expect(low.readingOf('p3').current, closeTo(0, 1e-6));
      expect(low.readingOf('p3').lit, isFalse);
    });

    test('keadaan GPIO ikut terbawa ke langkah waktu berikutnya', () {
      final doc = esp32Led(supplyPin: 3);
      final r = CircuitSolver.step(
        doc,
        const SimState(gpio: {'p1:3': GpioDrive.high}),
        0.005,
      );
      expect(r.next.gpio['p1:3'], GpioDrive.high);
    });

    test('pin daya yang dihubung langsung ke GND dianggap korsleting', () {
      final s = CircuitSolver.solve(
        build(
          [part('p1', PartKind.esp32)],
          [('p1', esp32Pin3v3, 'p1', esp32GroundPin)],
        ),
      );
      expect(s.readingOf('p1').overload, isTrue);
      expect(anyWarning(s, 'Korsleting'), isTrue);
    });

    test('tanpa beban: catatan menyebut belum ada pin keluaran', () {
      final s = CircuitSolver.solve(
        build([part('p1', PartKind.esp32)], const []),
      );
      expect(s.solved, isTrue);
      expect(s.readingOf('p1').note, contains('pin keluaran'));
      expect(s.readingOf('p1').current, closeTo(0, 1e-3));
    });
  });

  group('program blok', () {
    test('set pin, tunggu, lalu ganti keadaan', () {
      final runner = ProgramRunner([
        const RepeatBlock(
          times: 0,
          body: [
            SetPinBlock(pin: 3, high: true),
            WaitBlock(ms: 500),
            SetPinBlock(pin: 3, high: false),
            WaitBlock(ms: 500),
          ],
        ),
      ]);

      runner.advance(5);
      expect(runner.driveOf(3), GpioDrive.high);
      expect(runner.waitingMs, closeTo(495, 1e-9));

      runner.advance(500);
      expect(runner.driveOf(3), GpioDrive.low);

      runner.advance(500);
      expect(runner.driveOf(3), GpioDrive.high);
      expect(runner.finished, isFalse);
    });

    test('program tanpa ulangan selesai dan keadaan pin bertahan', () {
      final runner = ProgramRunner([
        const SetPinBlock(pin: 3, high: true),
        const WaitBlock(ms: 100),
      ]);
      runner.advance(200);
      expect(runner.finished, isTrue);
      expect(runner.driveOf(3), GpioDrive.high);
    });

    test('blok JIKA memilih cabang menurut keadaan pin masuk', () {
      final program = [
        const IfPinBlock(
          pin: 4,
          high: true,
          thenBody: [SetPinBlock(pin: 3, high: true)],
          elseBody: [SetPinBlock(pin: 3, high: false)],
        ),
      ];

      final high = ProgramRunner(program);
      high.setInput(4, true);
      high.advance(1);
      expect(high.driveOf(3), GpioDrive.high);

      final low = ProgramRunner(program);
      low.setInput(4, false);
      low.advance(1);
      expect(low.driveOf(3), GpioDrive.low);
    });

    test('ulangan terbatas berhenti setelah jumlah yang diminta', () {
      final runner = ProgramRunner([
        const RepeatBlock(
          times: 3,
          body: [SetPinBlock(pin: 3, high: true), WaitBlock(ms: 10)],
        ),
      ]);
      runner.advance(100);
      expect(runner.finished, isTrue);
      expect(runner.driveOf(3), GpioDrive.high);
    });

    test('program kosong dianggap selesai', () {
      final runner = ProgramRunner();
      runner.advance(10);
      expect(runner.finished, isTrue);
      expect(runner.drives, isEmpty);
    });

    test('mengganti program mengulang dari awal', () {
      final runner = ProgramRunner([const SetPinBlock(pin: 3, high: true)]);
      runner.advance(10);
      expect(runner.finished, isTrue);
      runner.program = [const SetPinBlock(pin: 3, high: false)];
      expect(runner.finished, isFalse);
      runner.advance(10);
      expect(runner.driveOf(3), GpioDrive.low);
    });

    test('program tidak mengunci layar walau tanpa blok tunggu', () {
      final runner = ProgramRunner([
        const RepeatBlock(
          times: 0,
          body: [SetPinBlock(pin: 3, high: true)],
        ),
      ]);
      runner.advance(1000);
      expect(runner.driveOf(3), GpioDrive.high);
    });

    test('JSON bolak-balik mempertahankan seluruh blok', () {
      final program = [
        const SetPinBlock(pin: 3, high: true),
        const WaitBlock(ms: 250),
        const RepeatBlock(
          times: 2,
          body: [
            SetPinBlock(pin: 4, high: false),
            IfPinBlock(
              pin: 5,
              high: true,
              thenBody: [SetPinBlock(pin: 3, high: false)],
            ),
          ],
        ),
      ];
      final back = ProgramBlock.listFromJson(ProgramBlock.listToJson(program));
      expect(blocksEqual(back, program), isTrue);
    });

    test('JSON rusak dilewati, bukan melempar galat', () {
      expect(ProgramBlock.tryFromJson('bukan blok'), isNull);
      expect(ProgramBlock.tryFromJson({'type': 'set'}), isNull);
      expect(
        ProgramBlock.listFromJson([
          {'type': 'set', 'pin': 3, 'high': true},
          {'type': 'tidak-dikenal'},
          {'type': 'wait', 'ms': 100},
        ]).length,
        2,
      );
    });
  });

  group('penyimpanan tahap 3', () {
    test('program tersimpan pada komponen ESP32', () {
      final doc = build(
        [
          part(
            'p1',
            PartKind.esp32,
            program: const [
              SetPinBlock(pin: 3, high: true),
              WaitBlock(ms: 500),
            ],
          ),
        ],
        const [],
      );
      final back = CircuitDoc.tryFromJson(doc.toJson())!;
      expect(back.partById('p1')!.program.length, 2);
      expect(back.partById('p1')!.program.first, const SetPinBlock(pin: 3, high: true));
      expect(back, doc);
    });

    test('latar breadboard tersimpan dan proyek lama tetap terbaca', () {
      final doc = build([part('p1', PartKind.resistor, value: 330)], const [],
          board: BoardKind.breadboard);
      expect(CircuitDoc.tryFromJson(doc.toJson())!.board, BoardKind.breadboard);

      final lama = CircuitDoc.tryFromJson({
        'id': 'x',
        'name': 'Lama',
        'parts': [
          {'id': 'p1', 'kind': 'battery', 'x': 0, 'y': 0, 'value': 9},
        ],
        'wires': <dynamic>[],
      })!;
      expect(lama.board, BoardKind.plain);
      expect(lama.parts.first.kind, PartKind.battery);
      expect(lama.parts.first.program, isEmpty);
    });
  });

  group('simulasi program di rangkaian', () {
    CircuitDoc template(String id) {
      final t = circuitTemplates.firstWhere((t) => t.id == id);
      return t.build('x', t.title);
    }

    test('contoh ESP32 berkedip: LED menyala lalu padam', () {
      final sim = CircuitSimulator(template('esp32-blink'));

      final first = sim.step();
      expect(first.solution.readingOf('p3').lit, isTrue);
      expect(sim.gpio['p1:8'], GpioDrive.high);

      // 0,5 detik kemudian program mematikan pin.
      final off = sim.advance(100);
      expect(off.solution.readingOf('p3').lit, isFalse);
      expect(sim.gpio['p1:8'], GpioDrive.low);

      // Setengah detik lagi menyala kembali.
      final on = sim.advance(100);
      expect(on.solution.readingOf('p3').lit, isTrue);
      expect(sim.time, closeTo(1.005, 0.01));
    });

    test('rangkaian tanpa kapasitor tidak butuh pewaktu', () {
      expect(template('esp32-blink').parts.any((p) => p.kind == PartKind.capacitor), isFalse);
    });

    test('saklar mengubah masukan GPIO, program menyalakan LED', () {
      final doc = template('esp32-switch');
      final sim = CircuitSimulator(doc);

      final off = sim.advance(30);
      expect(off.solution.readingOf('p4').lit, isFalse);
      expect(sim.gpio['p1:8'], GpioDrive.low);

      // Tutup saklar: 3V3 masuk ke GPIO4.
      final closed = doc.replacePart(
        doc.partById('p2')!.copyWith(variant: 1),
      );
      sim.setDoc(closed);
      final on = sim.advance(40);
      expect(on.solution.readingOf('p4').lit, isTrue);
      expect(sim.gpio['p1:8'], GpioDrive.high);
    });

    test('program yang mematikan keluaran tidak memunculkan peringatan arus', () {
      final doc = template('esp32-blink');
      final sim = CircuitSimulator(doc);
      // 101 langkah: blok tunggu 500 ms habis, lalu pin dimatikan.
      final off = sim.advance(101);
      expect(off.solution.readingOf('p3').lit, isFalse);
      expect(off.solution.warnings, isEmpty);
    });

    test('mengosongkan simulasi mengulang program dari blok pertama', () {
      final sim = CircuitSimulator(template('esp32-blink'));
      sim.advance(101);
      expect(sim.gpio['p1:8'], GpioDrive.low);

      sim.reset();
      expect(sim.time, 0);
      expect(sim.gpio, isEmpty);

      final again = sim.step();
      expect(again.solution.readingOf('p3').lit, isTrue);
    });
  });
}
