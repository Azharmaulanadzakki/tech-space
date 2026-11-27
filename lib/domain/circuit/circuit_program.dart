/// Program blok untuk ESP32: urutan perintah yang dijalankan mengikuti waktu
/// simulasi. Blok disusun bertingkat seperti puzzle: [RepeatBlock] dan
/// [IfPinBlock] boleh berisi blok lain.
///
/// Semua kelas di sini murni domain: tidak bergantung pada Flutter, tidak
/// menyentuh penyelesai rangkaian, dan aman disimpan sebagai JSON.
library;

import 'dart:math' as math;

import '../../core/l10n/l10n.dart';

/// Keadaan sebuah pin GPIO saat simulasi berjalan.
enum GpioDrive {
  /// Pin mengambang (masukan). Rangkaian luar yang menentukan tegangannya.
  input,

  /// Pin ditarik ke 0 V.
  low,

  /// Pin ditarik ke 3,3 V.
  high,
}

extension GpioDriveX on GpioDrive {
  String get label => switch (this) {
    GpioDrive.input => 'Masuk',
    GpioDrive.low => 'LOW',
    GpioDrive.high => 'HIGH',
  };
}

/// Batas kedalaman blok bertingkat, supaya berkas rusak tidak membuat
/// rekursi tak berujung saat dibaca.
const int programMaxDepth = 4;

/// Batas jumlah blok dalam satu program.
const int programMaxBlocks = 60;

sealed class ProgramBlock {
  const ProgramBlock();

  Map<String, dynamic> toJson();

  /// Keterangan satu baris untuk daftar blok di layar.
  String get label;

  /// Null jika bentuk JSON tidak dikenal.
  static ProgramBlock? tryFromJson(Object? json, {int depth = 0}) {
    if (json is! Map || depth > programMaxDepth) return null;
    final type = json['type'];

    switch (type) {
      case 'set':
        final pin = json['pin'];
        final high = json['high'];
        if (pin is! int || pin < 0 || high is! bool) return null;
        return SetPinBlock(pin: pin, high: high);

      case 'wait':
        final ms = json['ms'];
        if (ms is! int) return null;
        return WaitBlock(ms: ms.clamp(0, 60000));

      case 'repeat':
        final times = json['times'];
        if (times is! int) return null;
        return RepeatBlock(
          times: times.clamp(0, 999),
          body: _parseBody(json['body'], depth),
        );

      case 'if':
        final pin = json['pin'];
        final high = json['high'];
        if (pin is! int || pin < 0 || high is! bool) return null;
        return IfPinBlock(
          pin: pin,
          high: high,
          thenBody: _parseBody(json['then'], depth),
          elseBody: _parseBody(json['else'], depth),
        );
    }
    return null;
  }

  static List<ProgramBlock> _parseBody(Object? raw, int depth) {
    final out = <ProgramBlock>[];
    if (raw is! List) return out;
    for (final item in raw) {
      if (out.length >= programMaxBlocks) break;
      final block = ProgramBlock.tryFromJson(item, depth: depth + 1);
      if (block != null) out.add(block);
    }
    return out;
  }

  /// Membaca daftar blok dari JSON, melewati bagian yang rusak.
  static List<ProgramBlock> listFromJson(Object? raw) =>
      _parseBody(raw, 0);

  static List<dynamic> listToJson(List<ProgramBlock> blocks) =>
      [for (final b in blocks) b.toJson()];
}

/// Menetapkan satu pin GPIO menjadi HIGH atau LOW.
final class SetPinBlock extends ProgramBlock {
  const SetPinBlock({required this.pin, required this.high});

  final int pin;
  final bool high;

  SetPinBlock copyWith({int? pin, bool? high}) =>
      SetPinBlock(pin: pin ?? this.pin, high: high ?? this.high);

  @override
  Map<String, dynamic> toJson() => {
    'type': 'set',
    'pin': pin,
    'high': high,
  };

  @override
  String get label => 'Pin ${pin + 1} ${high ? 'HIGH' : 'LOW'}';

  @override
  bool operator ==(Object other) =>
      other is SetPinBlock && other.pin == pin && other.high == high;

  @override
  int get hashCode => Object.hash(SetPinBlock, pin, high);
}

/// Menunggu sejumlah milidetik waktu simulasi.
final class WaitBlock extends ProgramBlock {
  const WaitBlock({required this.ms});

  final int ms;

  WaitBlock copyWith({int? ms}) => WaitBlock(ms: ms ?? this.ms);

  @override
  Map<String, dynamic> toJson() => {'type': 'wait', 'ms': ms};

  @override
  String get label => L10n.t('Tunggu {ms} ms', {'ms': ms});

  @override
  bool operator ==(Object other) => other is WaitBlock && other.ms == ms;

  @override
  int get hashCode => Object.hash(WaitBlock, ms);
}

/// Mengulang blok di dalamnya. [times] 0 berarti terus-menerus.
final class RepeatBlock extends ProgramBlock {
  const RepeatBlock({required this.times, this.body = const []});

  final int times;
  final List<ProgramBlock> body;

  RepeatBlock copyWith({int? times, List<ProgramBlock>? body}) =>
      RepeatBlock(times: times ?? this.times, body: body ?? this.body);

  @override
  Map<String, dynamic> toJson() => {
    'type': 'repeat',
    'times': times,
    'body': ProgramBlock.listToJson(body),
  };

  @override
  String get label => times == 0
      ? L10n.t('Ulangi terus ({n} blok)', {'n': body.length})
      : L10n.t('Ulangi {n} kali ({m} blok)', {
          'n': times,
          'm': body.length,
        });

  @override
  bool operator ==(Object other) =>
      other is RepeatBlock &&
      other.times == times &&
      blocksEqual(other.body, body);

  @override
  int get hashCode => Object.hash(RepeatBlock, times, body.length);
}

/// Menjalankan salah satu cabang menurut keadaan pin saat itu.
final class IfPinBlock extends ProgramBlock {
  const IfPinBlock({
    required this.pin,
    required this.high,
    this.thenBody = const [],
    this.elseBody = const [],
  });

  final int pin;
  final bool high;
  final List<ProgramBlock> thenBody;
  final List<ProgramBlock> elseBody;

  IfPinBlock copyWith({
    int? pin,
    bool? high,
    List<ProgramBlock>? thenBody,
    List<ProgramBlock>? elseBody,
  }) => IfPinBlock(
    pin: pin ?? this.pin,
    high: high ?? this.high,
    thenBody: thenBody ?? this.thenBody,
    elseBody: elseBody ?? this.elseBody,
  );

  @override
  Map<String, dynamic> toJson() => {
    'type': 'if',
    'pin': pin,
    'high': high,
    'then': ProgramBlock.listToJson(thenBody),
    'else': ProgramBlock.listToJson(elseBody),
  };

  @override
  String get label => L10n.t(
    'Jika pin {n} {level} ({a}/{b} blok)',
    {
      'n': pin + 1,
      'level': high ? 'HIGH' : 'LOW',
      'a': thenBody.length,
      'b': elseBody.length,
    },
  );

  @override
  bool operator ==(Object other) =>
      other is IfPinBlock &&
      other.pin == pin &&
      other.high == high &&
      blocksEqual(other.thenBody, thenBody) &&
      blocksEqual(other.elseBody, elseBody);

  @override
  int get hashCode =>
      Object.hash(IfPinBlock, pin, high, thenBody.length, elseBody.length);
}

/// Perbandingan daftar blok secara mendalam.
bool blocksEqual(List<ProgramBlock> a, List<ProgramBlock> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

class _Frame {
  _Frame(this.blocks, this.repeatLeft);

  final List<ProgramBlock> blocks;
  int index = 0;

  /// Sisa pengulangan. -1 berarti terus-menerus.
  int repeatLeft;
}

/// Penafsir program blok. Tidak memblokir: setiap [advance] hanya memakai
/// waktu simulasi yang diberikan, jadi bisa disinkronkan dengan pewaktu.
class ProgramRunner {
  ProgramRunner([List<ProgramBlock> program = const []])
    : _program = program;

  List<ProgramBlock> _program;
  final List<_Frame> _stack = [];
  final Map<int, bool> _inputs = {};
  final Map<int, GpioDrive> _drives = {};

  double _waitMs = 0;
  bool _finished = false;

  /// Batas blok yang dieksekusi dalam satu [advance], mencegah program tanpa
  /// blok tunggu mengunci layar.
  static const int _stepLimit = 5000;

  List<ProgramBlock> get program => _program;

  set program(List<ProgramBlock> value) {
    if (blocksEqual(_program, value)) return;
    _program = value;
    reset();
  }

  Map<int, GpioDrive> get drives => Map.unmodifiable(_drives);

  bool get finished => _finished;

  bool get running => !_finished && _program.isNotEmpty;

  /// Milidetik tunggu yang masih tersisa.
  double get waitingMs => _waitMs;

  void reset() {
    _stack.clear();
    _drives.clear();
    _waitMs = 0;
    _finished = false;
  }

  /// Keadaan pin masuk, ditulis dari hasil hitung rangkaian.
  void setInput(int pin, bool high) => _inputs[pin] = high;

  bool inputOf(int pin) => _inputs[pin] ?? false;

  GpioDrive driveOf(int pin) => _drives[pin] ?? GpioDrive.input;

  /// Memajukan waktu program sebesar [dtMs] milidetik.
  void advance(double dtMs) {
    if (_program.isEmpty) {
      _finished = true;
      return;
    }
    if (_finished || dtMs <= 0) return;

    if (_stack.isEmpty) _push(_program, 1);

    var remaining = dtMs;
    var guard = 0;
    while (remaining > 1e-9 && !_finished && guard++ < _stepLimit) {
      if (_waitMs > 0) {
        final use = math.min(_waitMs, remaining);
        _waitMs -= use;
        remaining -= use;
        continue;
      }
      if (!_executeNext()) break;
    }
  }

  void _push(List<ProgramBlock> blocks, int repeatLeft) {
    if (blocks.isEmpty) return;
    _stack.add(_Frame(blocks, repeatLeft));
  }

  /// Menjalankan satu blok. False jika program sudah selesai.
  bool _executeNext() {
    while (_stack.isNotEmpty) {
      final frame = _stack.last;

      if (frame.index >= frame.blocks.length) {
        if (frame.repeatLeft < 0) {
          frame.index = 0;
          return true;
        }
        if (frame.repeatLeft > 1) {
          frame.repeatLeft--;
          frame.index = 0;
          return true;
        }
        _stack.removeLast();
        continue;
      }

      final block = frame.blocks[frame.index++];
      switch (block) {
        case SetPinBlock b:
          _drives[b.pin] = b.high ? GpioDrive.high : GpioDrive.low;
          return true;
        case WaitBlock b:
          _waitMs = b.ms.toDouble();
          return true;
        case RepeatBlock b:
          _push(b.body, b.times == 0 ? -1 : b.times);
          return true;
        case IfPinBlock b:
          _push(inputOf(b.pin) == b.high ? b.thenBody : b.elseBody, 1);
          return true;
      }
    }

    _finished = true;
    return false;
  }
}
