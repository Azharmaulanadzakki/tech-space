// ignore_for_file: prefer_initializing_formals

import '../../core/l10n/l10n.dart';
import 'logic_blocks.dart';

/// Jenis pin pada papan kontrol (ESP32 virtual).
enum PinKind { digital, analog, pwm }

extension PinKindX on PinKind {
  String get label => switch (this) {
    PinKind.digital => 'Digital',
    PinKind.analog => 'Analog',
    PinKind.pwm => 'PWM',
  };
}

/// Besaran lingkungan yang dibaca sensor.
enum EnvVar { temperature, light, motion }

extension EnvVarX on EnvVar {
  String get label => switch (this) {
    EnvVar.temperature => L10n.t('Suhu'),
    EnvVar.light => L10n.t('Cahaya'),
    EnvVar.motion => L10n.t('Gerakan'),
  };

  String get unit => switch (this) {
    EnvVar.temperature => '°C',
    EnvVar.light => 'lux',
    EnvVar.motion => '',
  };
}

/// Jenis dudukan tempat perangkat dipasang.
enum SlotKind { sensor, ceiling, wall, door }

extension SlotKindX on SlotKind {
  String get label => switch (this) {
    SlotKind.sensor => L10n.t('Dudukan sensor'),
    SlotKind.ceiling => L10n.t('Plafon'),
    SlotKind.wall => L10n.t('Dinding'),
    SlotKind.door => L10n.t('Pintu'),
  };
}

enum DeviceKind {
  tempSensor,
  motionSensor,
  lightSensor,
  lamp,
  fan,
  buzzer,
  doorLock,
}

extension DeviceKindX on DeviceKind {
  String get label => switch (this) {
    DeviceKind.tempSensor => L10n.t('Sensor Suhu (DHT22)'),
    DeviceKind.motionSensor => L10n.t('Sensor Gerak (PIR)'),
    DeviceKind.lightSensor => L10n.t('Sensor Cahaya (LDR)'),
    DeviceKind.lamp => L10n.t('Lampu'),
    DeviceKind.fan => L10n.t('Kipas'),
    DeviceKind.buzzer => L10n.t('Buzzer Alarm'),
    DeviceKind.doorLock => L10n.t('Kunci Pintu (Servo)'),
  };

  bool get isSensor =>
      this == DeviceKind.tempSensor ||
      this == DeviceKind.motionSensor ||
      this == DeviceKind.lightSensor;

  bool get isActuator => !isSensor;

  /// Besaran yang dibaca, khusus sensor.
  EnvVar? get senses => switch (this) {
    DeviceKind.tempSensor => EnvVar.temperature,
    DeviceKind.motionSensor => EnvVar.motion,
    DeviceKind.lightSensor => EnvVar.light,
    _ => null,
  };

  SlotKind get slotKind => switch (this) {
    DeviceKind.tempSensor ||
    DeviceKind.motionSensor ||
    DeviceKind.lightSensor => SlotKind.sensor,
    DeviceKind.lamp => SlotKind.ceiling,
    DeviceKind.fan || DeviceKind.buzzer => SlotKind.wall,
    DeviceKind.doorLock => SlotKind.door,
  };

  /// Jenis pin papan yang bisa dipakai perangkat ini.
  Set<PinKind> get acceptedPins => switch (this) {
    DeviceKind.tempSensor || DeviceKind.motionSensor => const {PinKind.digital},
    DeviceKind.lightSensor => const {PinKind.analog},
    DeviceKind.lamp ||
    DeviceKind.fan ||
    DeviceKind.buzzer => const {PinKind.digital, PinKind.pwm},
    DeviceKind.doorLock => const {PinKind.pwm},
  };

  String stateLabel(bool on) => switch (this) {
    DeviceKind.lamp => L10n.t(on ? 'Menyala' : 'Mati'),
    DeviceKind.fan => L10n.t(on ? 'Berputar' : 'Mati'),
    DeviceKind.buzzer => L10n.t(on ? 'Berbunyi' : 'Diam'),
    DeviceKind.doorLock => L10n.t(on ? 'Terkunci' : 'Terbuka'),
    _ => L10n.t(on ? 'Aktif' : 'Nonaktif'),
  };
}

/// Satu komponen yang tersedia di rak pada sebuah misi.
class DeviceItem {
  const DeviceItem(this.id, this.kind, [this.name = '']);

  final String id;
  final DeviceKind kind;
  final String name;

  String get displayName => name.isEmpty ? kind.label : name;
}

/// Tempat memasang perangkat di ruangan.
class MountSlot {
  const MountSlot(this.id, this.kind, String label) : _label = label;

  final String id;
  final SlotKind kind;
  final String _label;

  String get label => L10n.t(_label);
}

/// Pin pada papan kontrol.
class PinSpec {
  const PinSpec(this.id, this.kind);

  final String id;
  final PinKind kind;
}

const List<PinSpec> defaultBoardPins = [
  PinSpec('D1', PinKind.digital),
  PinSpec('D2', PinKind.digital),
  PinSpec('D3', PinKind.digital),
  PinSpec('A1', PinKind.analog),
  PinSpec('P1', PinKind.pwm),
  PinSpec('P2', PinKind.pwm),
];

/// Perubahan kondisi lingkungan pada detik tertentu.
class ScenarioEvent {
  const ScenarioEvent(this.atSec, this.variable, this.value);

  final double atSec;
  final EnvVar variable;
  final double value;
}

/// Skenario lingkungan selama simulasi.
class Scenario {
  const Scenario({
    required this.durationSec,
    required this.initial,
    this.events = const [],
    this.coolRatePerSec = 0.7,
    this.warmRatePerSec = 0.3,
    this.maxCooling = 12,
  });

  final int durationSec;
  final Map<EnvVar, double> initial;
  final List<ScenarioEvent> events;

  /// Kipas menyala: suhu terbaca turun sebesar ini per detik.
  final double coolRatePerSec;

  /// Kipas mati: pengaruh pendinginan hilang sebesar ini per detik.
  final double warmRatePerSec;
  final double maxCooling;
}

/// Syarat penilaian sebuah misi. Jumlah poin seluruh objektif harus 100.
sealed class Objective {
  const Objective({
    required this.id,
    required String title,
    required this.points,
    required String hint,
  }) : _title = title,
       _hint = hint;

  final String id;
  final String _title;
  final int points;

  String get title => L10n.t(_title);

  /// Petunjuk yang ditampilkan jika objektif gagal.
  final String _hint;

  String get hint => L10n.t(_hint);
}

/// Semua perangkat sudah terpasang dan terhubung ke pin.
final class AllWiredObjective extends Objective {
  const AllWiredObjective({
    required super.id,
    required super.title,
    required super.points,
    required super.hint,
  });
}

/// Perangkat keluaran harus berada pada keadaan [on] sepanjang rentang waktu.
final class ActuatorWindowObjective extends Objective {
  const ActuatorWindowObjective({
    required super.id,
    required super.title,
    required super.points,
    required super.hint,
    required this.deviceId,
    required this.on,
    required this.fromSec,
    required this.toSec,
  });

  final String deviceId;
  final bool on;
  final double fromSec;
  final double toSec;
}

/// Nilai yang terbaca sensor tidak boleh melebihi [maxValue] pada rentang waktu.
final class EnvBoundObjective extends Objective {
  const EnvBoundObjective({
    required super.id,
    required super.title,
    required super.points,
    required super.hint,
    required this.variable,
    required this.maxValue,
    required this.fromSec,
    required this.toSec,
  });

  final EnvVar variable;
  final double maxValue;
  final double fromSec;
  final double toSec;
}

/// Jawaban acuan. Dipakai untuk menguji misi dan nanti untuk petunjuk guru.
class ReferenceSolution {
  const ReferenceSolution({
    required this.installed,
    required this.wires,
    required this.rules,
  });

  /// ID perangkat → ID dudukan.
  final Map<String, String> installed;

  /// ID perangkat → ID pin.
  final Map<String, String> wires;
  final List<Rule> rules;
}

class MissionDefinition {
  const MissionDefinition({
    required this.id,
    required this.order,
    required String title,
    required String goal,
    required String initialState,
    required this.devices,
    required this.slots,
    required this.scenario,
    required this.objectives,
    required this.reference,
    this.pins = defaultBoardPins,
    this.initialOn = const {},
  }) : _title = title,
       _goal = goal,
       _initialState = initialState;

  final String id;
  final int order;
  final String _title;

  String get title => L10n.t(_title);

  /// Tujuan misi, tampil di awal.
  final String _goal;

  String get goal => L10n.t(_goal);

  /// Kondisi awal rumah, tampil di awal.
  final String _initialState;

  String get initialState => L10n.t(_initialState);
  final List<DeviceItem> devices;
  final List<MountSlot> slots;
  final List<PinSpec> pins;
  final Scenario scenario;
  final List<Objective> objectives;
  final ReferenceSolution reference;

  /// Keadaan awal perangkat keluaran. Yang tidak disebut dianggap mati.
  final Map<String, bool> initialOn;

  DeviceItem? deviceById(String id) {
    for (final d in devices) {
      if (d.id == id) return d;
    }
    return null;
  }

  MountSlot? slotById(String id) {
    for (final s in slots) {
      if (s.id == id) return s;
    }
    return null;
  }

  PinSpec? pinById(String id) {
    for (final p in pins) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Memeriksa kesalahan penulisan misi. Daftar kosong berarti misi valid.
  List<String> validate() {
    final problems = <String>[];

    void checkUnique(String what, Iterable<String> ids) {
      final seen = <String>{};
      for (final id in ids) {
        if (!seen.add(id)) {
          problems.add(L10n.t('{what} ganda: {id}', {'what': what, 'id': id}));
        }
      }
    }

    checkUnique(L10n.t('Perangkat'), devices.map((d) => d.id));
    checkUnique(L10n.t('Dudukan'), slots.map((s) => s.id));
    checkUnique(L10n.t('Pin'), pins.map((p) => p.id));
    checkUnique(L10n.t('Objektif'), objectives.map((o) => o.id));

    final total = objectives.fold<int>(0, (sum, o) => sum + o.points);
    if (total != 100) {
      problems.add(
        L10n.t('Total poin objektif harus 100 (sekarang {total}).', {
          'total': total,
        }),
      );
    }

    for (final o in objectives) {
      if (o is ActuatorWindowObjective) {
        final device = deviceById(o.deviceId);
        if (device == null || !device.kind.isActuator) {
          problems.add(
            L10n.t('Objektif {id}: perangkat keluaran {device} tidak ada.', {
              'id': o.id,
              'device': o.deviceId,
            }),
          );
        }
        if (o.fromSec > o.toSec || o.toSec > scenario.durationSec) {
          problems.add(
            L10n.t('Objektif {id}: rentang waktu tidak valid.', {'id': o.id}),
          );
        }
      } else if (o is EnvBoundObjective) {
        if (o.fromSec > o.toSec || o.toSec > scenario.durationSec) {
          problems.add(
            L10n.t('Objektif {id}: rentang waktu tidak valid.', {'id': o.id}),
          );
        }
      }
    }

    return problems;
  }
}
