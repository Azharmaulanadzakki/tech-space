// ignore_for_file: prefer_initializing_formals

import '../../core/l10n/l10n.dart';
import 'circuit_models.dart';
import 'circuit_program.dart';

class CircuitTemplate {
  const CircuitTemplate({
    required this.id,
    required String title,
    required String description,
    required this.build,
  }) : _title = title,
       _description = description;

  final String id;
  final String _title;
  final String _description;

  String get title => L10n.t(_title);
  String get description => L10n.t(_description);

  /// Membuat salinan baru dengan ID dan nama yang diberikan.
  final CircuitDoc Function(String docId, String name) build;
}

PlacedPart _p(
  String id,
  PartKind kind,
  double x,
  double y, {
  double value = 0,
  int variant = 0,
  List<ProgramBlock> program = const [],
}) => PlacedPart(
  id: id,
  kind: kind,
  x: x,
  y: y,
  value: value,
  variant: variant,
  program: program,
);

CircuitDoc _wire(CircuitDoc doc, String a, int ap, String b, int bp) =>
    doc.addWire(PinRef(a, ap), PinRef(b, bp));

final List<CircuitTemplate> circuitTemplates = [
  CircuitTemplate(
    id: 'led-basic',
    title: 'LED dan resistor',
    description: 'Rangkaian dasar: baterai 9 V, resistor 330 Ω, dan LED merah.',
    build: (id, name) {
      var doc = CircuitDoc(id: id, name: name)
          .addPart(_p('p1', PartKind.battery, 200, 260, value: 9))
          .addPart(_p('p2', PartKind.resistor, 160, 120, value: 330))
          .addPart(_p('p3', PartKind.led, 360, 120));
      doc = _wire(doc, 'p1', 0, 'p2', 0);
      doc = _wire(doc, 'p2', 1, 'p3', 0);
      doc = _wire(doc, 'p3', 1, 'p1', 1);
      return doc;
    },
  ),
  CircuitTemplate(
    id: 'led-no-resistor',
    title: 'LED tanpa resistor (bahaya)',
    description: 'LED langsung ke baterai 9 V. Jalankan simulasi untuk melihat peringatannya.',
    build: (id, name) {
      var doc = CircuitDoc(id: id, name: name)
          .addPart(_p('p1', PartKind.battery, 200, 260, value: 9))
          .addPart(_p('p2', PartKind.led, 300, 120));
      doc = _wire(doc, 'p1', 0, 'p2', 0);
      doc = _wire(doc, 'p2', 1, 'p1', 1);
      return doc;
    },
  ),
  CircuitTemplate(
    id: 'switch-lamp',
    title: 'Saklar dan lampu',
    description: 'Baterai 6 V, saklar, dan lampu. Saat simulasi, ketuk saklar untuk menyalakannya.',
    build: (id, name) {
      var doc = CircuitDoc(id: id, name: name)
          .addPart(_p('p1', PartKind.battery, 200, 260, value: 6))
          .addPart(_p('p2', PartKind.toggleSwitch, 160, 120))
          .addPart(_p('p3', PartKind.lamp, 360, 120));
      doc = _wire(doc, 'p1', 0, 'p2', 0);
      doc = _wire(doc, 'p2', 1, 'p3', 0);
      doc = _wire(doc, 'p3', 1, 'p1', 1);
      return doc;
    },
  ),
  CircuitTemplate(
    id: 'parallel-led',
    title: 'Dua LED paralel',
    description:
        'Dua cabang LED dengan resistor masing-masing dari satu baterai.',
    build: (id, name) {
      var doc = CircuitDoc(id: id, name: name)
          .addPart(_p('p1', PartKind.battery, 180, 340, value: 9))
          .addPart(_p('p2', PartKind.resistor, 240, 120, value: 330))
          .addPart(_p('p3', PartKind.led, 400, 120))
          .addPart(_p('p4', PartKind.resistor, 240, 220, value: 330))
          .addPart(_p('p5', PartKind.led, 400, 220, variant: 1));
      doc = _wire(doc, 'p1', 0, 'p2', 0);
      doc = _wire(doc, 'p1', 0, 'p4', 0);
      doc = _wire(doc, 'p2', 1, 'p3', 0);
      doc = _wire(doc, 'p4', 1, 'p5', 0);
      doc = _wire(doc, 'p3', 1, 'p1', 1);
      doc = _wire(doc, 'p5', 1, 'p1', 1);
      return doc;
    },
  ),
  CircuitTemplate(
    id: 'rc-charge',
    title: 'Pengisian kapasitor (RC)',
    description: 'Resistor 1 kΩ dan kapasitor 100 µF. Jalankan simulasi, lalu ketuk kapasitor: tegangannya naik perlahan ke 9 V.',
    build: (id, name) {
      var doc = CircuitDoc(id: id, name: name)
          .addPart(_p('p1', PartKind.battery, 200, 260, value: 9))
          .addPart(_p('p2', PartKind.resistor, 160, 120, value: 1000))
          .addPart(_p('p3', PartKind.capacitor, 360, 120, value: 100));
      doc = _wire(doc, 'p1', 0, 'p2', 0);
      doc = _wire(doc, 'p2', 1, 'p3', 0);
      doc = _wire(doc, 'p3', 1, 'p1', 1);
      return doc;
    },
  ),
  CircuitTemplate(
    id: 'pot-dimmer',
    title: 'Peredup LED (potensiometer)',
    description: 'Potensiometer 10 kΩ mengatur arus ke LED. Saat simulasi, geser slider wiper untuk meredupkan atau menerangkan.',
    build: (id, name) {
      var doc = CircuitDoc(id: id, name: name)
          .addPart(_p('p1', PartKind.battery, 200, 260, value: 9))
          .addPart(
            _p(
              'p2',
              PartKind.potentiometer,
              160,
              120,
              value: 10000,
              variant: 20,
            ),
          )
          .addPart(_p('p3', PartKind.resistor, 320, 120, value: 330))
          .addPart(_p('p4', PartKind.led, 460, 120));
      doc = _wire(doc, 'p1', 0, 'p2', 0);
      doc = _wire(doc, 'p2', 2, 'p3', 0);
      doc = _wire(doc, 'p3', 1, 'p4', 0);
      doc = _wire(doc, 'p4', 1, 'p1', 1);
      return doc;
    },
  ),
  CircuitTemplate(
    id: 'diode-direction',
    title: 'Dioda: arah arus',
    description: 'Dioda di depan LED. Putar dioda 180 derajat lalu jalankan lagi: arus terblokir dan LED padam.',
    build: (id, name) {
      var doc = CircuitDoc(id: id, name: name)
          .addPart(_p('p1', PartKind.battery, 200, 260, value: 9))
          .addPart(_p('p2', PartKind.diode, 160, 120))
          .addPart(_p('p3', PartKind.resistor, 320, 120, value: 330))
          .addPart(_p('p4', PartKind.led, 460, 120));
      doc = _wire(doc, 'p1', 0, 'p2', 0);
      doc = _wire(doc, 'p2', 1, 'p3', 0);
      doc = _wire(doc, 'p3', 1, 'p4', 0);
      doc = _wire(doc, 'p4', 1, 'p1', 1);
      return doc;
    },
  ),
  CircuitTemplate(
    id: 'esp32-blink',
    title: 'ESP32: LED berkedip',
    description: 'GPIO14 menyalakan LED lewat resistor 330 Ω. Program blok membuat LED berkedip setiap 0,5 detik.',
    build: (id, name) {
      var doc = CircuitDoc(id: id, name: name)
          .addPart(
            _p(
              'p1',
              PartKind.esp32,
              200,
              260,
              program: const [
                RepeatBlock(
                  times: 0,
                  body: [
                    SetPinBlock(pin: 8, high: true),
                    WaitBlock(ms: 500),
                    SetPinBlock(pin: 8, high: false),
                    WaitBlock(ms: 500),
                  ],
                ),
              ],
            ),
          )
          .addPart(_p('p2', PartKind.resistor, 420, 190, value: 330))
          .addPart(_p('p3', PartKind.led, 560, 190));
      doc = _wire(doc, 'p1', 8, 'p2', 0);
      doc = _wire(doc, 'p2', 1, 'p3', 0);
      doc = _wire(doc, 'p3', 1, 'p1', 15);
      return doc;
    },
  ),
  CircuitTemplate(
    id: 'esp32-switch',
    title: 'ESP32: saklar ke GPIO',
    description: 'Saklar menghubungkan 3V3 ke GPIO4. Program blok menyalakan LED di GPIO14 selama saklar tertutup.',
    build: (id, name) {
      var doc = CircuitDoc(id: id, name: name)
          .addPart(
            _p(
              'p1',
              PartKind.esp32,
              200,
              280,
              program: const [
                RepeatBlock(
                  times: 0,
                  body: [
                    IfPinBlock(
                      pin: 4,
                      high: true,
                      thenBody: [SetPinBlock(pin: 8, high: true)],
                      elseBody: [SetPinBlock(pin: 8, high: false)],
                    ),
                    WaitBlock(ms: 100),
                  ],
                ),
              ],
            ),
          )
          .addPart(_p('p2', PartKind.toggleSwitch, 400, 160))
          .addPart(_p('p3', PartKind.resistor, 420, 210, value: 330))
          .addPart(_p('p4', PartKind.led, 560, 210));
      doc = _wire(doc, 'p1', esp32Pin3v3, 'p2', 0);
      doc = _wire(doc, 'p2', 1, 'p1', 4);
      doc = _wire(doc, 'p1', 8, 'p3', 0);
      doc = _wire(doc, 'p3', 1, 'p4', 0);
      doc = _wire(doc, 'p4', 1, 'p1', 15);
      return doc;
    },
  ),
];
