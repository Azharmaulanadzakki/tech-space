import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import '../../core/l10n/l10n.dart';
import 'circuit_program.dart';

enum PartKind {
  battery,
  resistor,
  led,
  toggleSwitch,
  lamp,
  diode,
  potentiometer,
  capacitor,
  esp32,
}

/// Peran sebuah pin pada papan ESP32.
enum Esp32Role { supply3v3, ground, supply5v, gpio }

class Esp32Pin {
  const Esp32Pin(this.label, this.role);

  final String label;
  final Esp32Role role;

  bool get isGpio => role == Esp32Role.gpio;
}

/// Pin papan ESP32 virtual. Urutan di sini adalah nomor pin komponen:
/// pin 0 selalu 3V3, pin 1 selalu GND, pin 2 selalu VIN 5 V.
const List<Esp32Pin> esp32Pins = [
  Esp32Pin('3V3', Esp32Role.supply3v3),
  Esp32Pin('GND', Esp32Role.ground),
  Esp32Pin('VIN', Esp32Role.supply5v),
  Esp32Pin('GPIO2', Esp32Role.gpio),
  Esp32Pin('GPIO4', Esp32Role.gpio),
  Esp32Pin('GPIO5', Esp32Role.gpio),
  Esp32Pin('GPIO12', Esp32Role.gpio),
  Esp32Pin('GPIO13', Esp32Role.gpio),
  Esp32Pin('GPIO14', Esp32Role.gpio),
  Esp32Pin('GPIO15', Esp32Role.gpio),
  Esp32Pin('GPIO18', Esp32Role.gpio),
  Esp32Pin('GPIO19', Esp32Role.gpio),
  Esp32Pin('GPIO21', Esp32Role.gpio),
  Esp32Pin('GPIO22', Esp32Role.gpio),
  Esp32Pin('GPIO23', Esp32Role.gpio),
  Esp32Pin('GND', Esp32Role.ground),
];

const int esp32Pin3v3 = 0;
const int esp32GroundPin = 1;
const int esp32Pin5v = 2;

/// Jarak antar pin dan jarak kolom pin dari pusat papan (satuan dunia).
const double esp32PinGap = 20;
const double esp32PinX = 76;
const double esp32BodyHalfWidth = 64;
const double esp32BodyHalfHeight = 78;

Esp32Pin esp32PinAt(int index) =>
    index >= 0 && index < esp32Pins.length ? esp32Pins[index] : esp32Pins.last;

/// Pin yang bisa dipakai blok program: hanya GPIO.
List<int> get esp32GpioPins => [
  for (var i = 0; i < esp32Pins.length; i++)
    if (esp32Pins[i].isGpio) i,
];

/// Latar papan: kanvas polos atau breadboard.
enum BoardKind { plain, breadboard }

extension PartKindX on PartKind {
  String get label => switch (this) {
    PartKind.battery => L10n.t('Baterai'),
    PartKind.resistor => L10n.t('Resistor'),
    PartKind.led => L10n.t('LED'),
    PartKind.toggleSwitch => L10n.t('Saklar'),
    PartKind.lamp => L10n.t('Lampu'),
    PartKind.diode => L10n.t('Dioda'),
    PartKind.potentiometer => L10n.t('Potensiometer'),
    PartKind.capacitor => L10n.t('Kapasitor'),
    PartKind.esp32 => L10n.t('ESP32'),
  };

  int get pinCount => switch (this) {
    PartKind.potentiometer => 3,
    PartKind.esp32 => esp32Pins.length,
    _ => 2,
  };

  List<String> get pinNames => switch (this) {
    PartKind.battery => const ['Positif (+)', 'Negatif (-)'],
    PartKind.led || PartKind.diode => const ['Anoda (+)', 'Katoda (-)'],
    PartKind.potentiometer => const ['Kaki A', 'Kaki B', 'Wiper'],
    PartKind.esp32 => [for (final p in esp32Pins) p.label],
    _ => const ['Kaki A', 'Kaki B'],
  };
}

enum LedColor { red, green, yellow, blue, white }

extension LedColorX on LedColor {
  String get label => switch (this) {
    LedColor.red => L10n.t('Merah'),
    LedColor.green => L10n.t('Hijau'),
    LedColor.yellow => L10n.t('Kuning'),
    LedColor.blue => L10n.t('Biru'),
    LedColor.white => L10n.t('Putih'),
  };

  /// Tegangan maju (volt) saat LED menyala.
  double get forwardVoltage => switch (this) {
    LedColor.red => 2.0,
    LedColor.green => 2.2,
    LedColor.yellow => 2.1,
    LedColor.blue => 3.0,
    LedColor.white => 3.1,
  };

  int get argb => switch (this) {
    LedColor.red => 0xFFEF4444,
    LedColor.green => 0xFF22C55E,
    LedColor.yellow => 0xFFEAB308,
    LedColor.blue => 0xFF3B82F6,
    LedColor.white => 0xFFF8FAFC,
  };
}

/// Acuan ke satu pin: komponen dan nomor pin (0 atau 1).
class PinRef extends Equatable {
  const PinRef(this.partId, this.pin);

  final String partId;
  final int pin;

  String get key => '$partId:$pin';

  @override
  List<Object?> get props => [partId, pin];
}

/// Komponen yang sudah diletakkan di kanvas.
class PlacedPart extends Equatable {
  const PlacedPart({
    required this.id,
    required this.kind,
    required this.x,
    required this.y,
    this.rotation = 0,
    this.value = 0,
    this.variant = 0,
    this.program = const [],
  });

  factory PlacedPart.create({
    required String id,
    required PartKind kind,
    required double x,
    required double y,
  }) {
    return PlacedPart(
      id: id,
      kind: kind,
      x: x,
      y: y,
      value: switch (kind) {
        PartKind.battery => 9.0,
        PartKind.resistor => 330.0,
        PartKind.potentiometer => 10000.0,
        PartKind.capacitor => 100.0,
        _ => 0.0,
      },
      variant: kind == PartKind.potentiometer ? 50 : 0,
    );
  }

  static const double halfWidth = 40;
  static const double bodyHalfWidth = 34;
  static const double bodyHalfHeight = 22;

  final String id;
  final PartKind kind;

  /// Pusat komponen (satuan dunia).
  final double x;
  final double y;

  /// Putaran dalam kelipatan 90 derajat searah jarum jam: 0 sampai 3.
  final int rotation;

  /// Baterai: volt. Resistor: ohm.
  final double value;

  /// LED: indeks [LedColor]. Saklar: 1 = tertutup, 0 = terbuka.
  final int variant;

  /// Program blok yang berjalan di papan ESP32 ini. Kosong untuk komponen lain.
  final List<ProgramBlock> program;

  bool get isClosed => variant == 1;

  LedColor get ledColor =>
      LedColor.values[math.max(
        0,
        math.min(variant, LedColor.values.length - 1),
      )];

  PlacedPart copyWith({
    double? x,
    double? y,
    int? rotation,
    double? value,
    int? variant,
    List<ProgramBlock>? program,
  }) {
    return PlacedPart(
      id: id,
      kind: kind,
      x: x ?? this.x,
      y: y ?? this.y,
      rotation: rotation ?? this.rotation,
      value: value ?? this.value,
      variant: variant ?? this.variant,
      program: program ?? this.program,
    );
  }

  /// Titik lokal (relatif ke pusat, belum diputar) ke koordinat dunia.
  math.Point<double> toWorld(double lx, double ly) {
    final double dx;
    final double dy;
    switch (rotation % 4) {
      case 0:
        dx = lx;
        dy = ly;
      case 1:
        dx = -ly;
        dy = lx;
      case 2:
        dx = -lx;
        dy = -ly;
      default:
        dx = ly;
        dy = -lx;
    }
    return math.Point<double>(x + dx, y + dy);
  }

  /// Kebalikan [toWorld].
  math.Point<double> toLocal(double wx, double wy) {
    final dx = wx - x;
    final dy = wy - y;
    switch (rotation % 4) {
      case 0:
        return math.Point<double>(dx, dy);
      case 1:
        return math.Point<double>(dy, -dx);
      case 2:
        return math.Point<double>(-dx, -dy);
      default:
        return math.Point<double>(-dy, dx);
    }
  }

  math.Point<double> pinPosition(int pin) {
    if (kind == PartKind.esp32) {
      final leftCount = (esp32Pins.length + 1) ~/ 2;
      final onLeft = pin < leftCount;
      final row = onLeft ? pin : pin - leftCount;
      final rows = onLeft ? leftCount : esp32Pins.length - leftCount;
      final ly = (row - (rows - 1) / 2) * esp32PinGap;
      return toWorld(onLeft ? -esp32PinX : esp32PinX, ly);
    }
    return toWorld(
      pin == 2 ? 0 : (pin == 0 ? -halfWidth : halfWidth),
      pin == 2 ? 38 : 0,
    );
  }

  bool containsBody(double wx, double wy) {
    final l = toLocal(wx, wy);
    if (kind == PartKind.esp32) {
      return l.x.abs() <= esp32BodyHalfWidth &&
          l.y.abs() <= esp32BodyHalfHeight;
    }
    return l.x.abs() <= bodyHalfWidth && l.y.abs() <= bodyHalfHeight;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'x': x,
    'y': y,
    'rotation': rotation,
    'value': value,
    'variant': variant,
    if (program.isNotEmpty) 'program': ProgramBlock.listToJson(program),
  };

  static PlacedPart? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final kind = PartKind.values.asNameMap()[json['kind']];
    final x = json['x'];
    final y = json['y'];
    if (id is! String || id.isEmpty || kind == null) return null;
    if (x is! num || y is! num || !x.isFinite || !y.isFinite) return null;

    final rotation = json['rotation'];
    final value = json['value'];
    final variant = json['variant'];

    return PlacedPart(
      id: id,
      kind: kind,
      x: x.toDouble(),
      y: y.toDouble(),
      rotation: rotation is int ? ((rotation % 4) + 4) % 4 : 0,
      value: value is num && value.isFinite ? value.toDouble() : 0,
      variant: variant is int && variant >= 0 ? variant : 0,
      program: ProgramBlock.listFromJson(json['program']),
    );
  }

  @override
  List<Object?> get props => [
    id,
    kind,
    x,
    y,
    rotation,
    value,
    variant,
    program,
  ];
}

class CircuitWire extends Equatable {
  const CircuitWire({required this.id, required this.a, required this.b});

  final String id;
  final PinRef a;
  final PinRef b;

  @override
  List<Object?> get props => [id, a, b];
}

/// Satu proyek rangkaian. Tidak bisa diubah: setiap perubahan menghasilkan
/// objek baru, sehingga undo dan redo cukup menyimpan objek lama.
class CircuitDoc extends Equatable {
  const CircuitDoc({
    required this.id,
    required this.name,
    this.parts = const [],
    this.wires = const [],
    this.board = BoardKind.plain,
    this.updatedAt,
  });

  static const double grid = 20;

  final String id;
  final String name;
  final List<PlacedPart> parts;
  final List<CircuitWire> wires;

  /// Latar papan: polos atau breadboard. Breadboard hanya latar visual;
  /// sambungan tetap memakai kabel seperti biasa.
  final BoardKind board;
  final DateTime? updatedAt;

  static double snap(double v) => (v / grid).round() * grid;

  PlacedPart? partById(String id) {
    for (final p in parts) {
      if (p.id == id) return p;
    }
    return null;
  }

  bool isPinConnected(PinRef pin) => wires.any((w) => w.a == pin || w.b == pin);

  static int _maxSuffix(Iterable<String> ids, String prefix) {
    var max = 0;
    for (final id in ids) {
      if (!id.startsWith(prefix)) continue;
      final n = int.tryParse(id.substring(prefix.length));
      if (n != null && n > max) max = n;
    }
    return max;
  }

  String nextPartId() => 'p${_maxSuffix(parts.map((p) => p.id), 'p') + 1}';

  String nextWireId() => 'w${_maxSuffix(wires.map((w) => w.id), 'w') + 1}';

  CircuitDoc _with({
    String? name,
    List<PlacedPart>? parts,
    List<CircuitWire>? wires,
    BoardKind? board,
    DateTime? updatedAt,
  }) {
    return CircuitDoc(
      id: id,
      name: name ?? this.name,
      parts: parts ?? this.parts,
      wires: wires ?? this.wires,
      board: board ?? this.board,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  CircuitDoc rename(String name) => _with(name: name);

  CircuitDoc touch(DateTime now) => _with(updatedAt: now);

  CircuitDoc withBoard(BoardKind board) => _with(board: board);

  CircuitDoc addPart(PlacedPart part) => _with(parts: [...parts, part]);

  CircuitDoc replacePart(PlacedPart part) =>
      _with(parts: [for (final p in parts) p.id == part.id ? part : p]);

  /// Menghapus komponen beserta semua kabel yang tersambung ke pinnya.
  CircuitDoc removePart(String partId) => _with(
    parts: [
      for (final p in parts)
        if (p.id != partId) p,
    ],
    wires: [
      for (final w in wires)
        if (w.a.partId != partId && w.b.partId != partId) w,
    ],
  );

  /// Alasan kabel tidak bisa dibuat, atau null jika boleh.
  String? wireIssue(PinRef a, PinRef b) {
    if (partById(a.partId) == null || partById(b.partId) == null) {
      return L10n.t('Komponen tidak ditemukan.');
    }
    final partA = partById(a.partId)!;
    final partB = partById(b.partId)!;
    if (a.pin < 0 ||
        a.pin >= partA.kind.pinCount ||
        b.pin < 0 ||
        b.pin >= partB.kind.pinCount) {
      return L10n.t('Pin tidak valid.');
    }
    if (a == b) return L10n.t('Pilih dua pin yang berbeda.');
    final exists = wires.any(
      (w) => (w.a == a && w.b == b) || (w.a == b && w.b == a),
    );
    if (exists) return L10n.t('Kedua pin itu sudah tersambung.');
    return null;
  }

  /// Menambah kabel. Jika tidak valid, objek ini dikembalikan tanpa perubahan.
  CircuitDoc addWire(PinRef a, PinRef b) {
    if (wireIssue(a, b) != null) return this;
    return _with(
      wires: [
        ...wires,
        CircuitWire(id: nextWireId(), a: a, b: b),
      ],
    );
  }

  CircuitDoc removeWire(String wireId) => _with(
    wires: [
      for (final w in wires)
        if (w.id != wireId) w,
    ],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'board': board.name,
    'updatedAt': updatedAt?.toUtc().toIso8601String(),
    'parts': [for (final p in parts) p.toJson()],
    'wires': [
      for (final w in wires)
        {
          'id': w.id,
          'aPart': w.a.partId,
          'aPin': w.a.pin,
          'bPart': w.b.partId,
          'bPin': w.b.pin,
        },
    ],
  };

  /// Null jika bentuknya tidak dikenal. Komponen dan kabel rusak dilewati.
  static CircuitDoc? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String || id.isEmpty) return null;

    final name = json['name'];
    final updated = json['updatedAt'];
    final board = BoardKind.values.asNameMap()[json['board']];

    final parts = <PlacedPart>[];
    final seen = <String>{};
    final rawParts = json['parts'];
    if (rawParts is List) {
      for (final raw in rawParts) {
        final part = PlacedPart.tryFromJson(raw);
        if (part != null && seen.add(part.id)) parts.add(part);
      }
    }

    var doc = CircuitDoc(
      id: id,
      name: name is String && name.trim().isNotEmpty
          ? name
          : L10n.t('Tanpa nama'),
      parts: parts,
      board: board ?? BoardKind.plain,
      updatedAt: updated is String ? DateTime.tryParse(updated) : null,
    );

    final rawWires = json['wires'];
    if (rawWires is List) {
      for (final raw in rawWires) {
        if (raw is! Map) continue;
        final aPart = raw['aPart'];
        final bPart = raw['bPart'];
        final aPin = raw['aPin'];
        final bPin = raw['bPin'];
        if (aPart is String && bPart is String && aPin is int && bPin is int) {
          doc = doc.addWire(PinRef(aPart, aPin), PinRef(bPart, bPin));
        }
      }
    }
    return doc;
  }

  @override
  List<Object?> get props => [id, name, parts, wires, board, updatedAt];
}
