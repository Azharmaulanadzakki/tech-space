import 'dart:math' as math;

import '../../core/l10n/l10n.dart';
import 'circuit_format.dart';
import 'circuit_models.dart';
import 'circuit_program.dart';

/// Hasil simulasi satu komponen.
class PartReading {
  const PartReading({
    this.current = 0,
    this.voltage = 0,
    this.power = 0,
    this.glow = 0,
    this.overload = false,
    this.note,
  });

  /// Ampere. Arah: pin 0 ke pin 1. Untuk baterai: arus keluar dari kutub positif.
  final double current;

  /// Volt di antara pin 0 dan pin 1.
  final double voltage;
  final double power;

  /// 0 sampai 1: terang LED atau lampu.
  final double glow;
  final bool overload;
  final String? note;

  bool get lit => glow > 0.02;
}

class CircuitSolution {
  const CircuitSolution({
    this.readings = const {},
    this.pinVoltages = const {},
    this.warnings = const [],
    this.solved = true,
  });

  static const empty = CircuitSolution();

  final Map<String, PartReading> readings;

  /// Kunci: "idKomponen:pin".
  final Map<String, double> pinVoltages;
  final List<String> warnings;

  /// False jika persamaan rangkaian tidak bisa diselesaikan.
  final bool solved;

  PartReading readingOf(String partId) =>
      readings[partId] ?? const PartReading();
}

/// Keadaan yang dibawa dari satu langkah waktu ke langkah berikutnya.
class SimState {
  const SimState({
    this.capVolts = const {},
    this.diodeOn = const {},
    this.time = 0,
    this.gpio = const {},
  });

  /// Tegangan tiap kapasitor (volt). Yang belum ada dianggap kosong (0 V).
  final Map<String, double> capVolts;

  /// Dioda dan LED yang sedang menghantar.
  final Map<String, bool> diodeOn;

  /// Waktu simulasi (detik).
  final double time;

  /// Keadaan pin GPIO ESP32 yang digerakkan program. Kunci: "idKomponen:pin".
  /// Pin yang tidak ada di sini dianggap masukan (mengambang).
  final Map<String, GpioDrive> gpio;
}

class StepResult {
  const StepResult(this.solution, this.next);

  final CircuitSolution solution;
  final SimState next;
}

/// Penyelesai rangkaian dengan analisis simpul.
/// Semua komponen diubah menjadi konduktansi dan sumber arus (model Norton),
/// lalu persamaan G·v = i diselesaikan dengan eliminasi Gauss.
/// Kapasitor memakai model pendamping backward Euler untuk simulasi waktu.
class CircuitSolver {
  const CircuitSolver._();

  static const double batteryInternalOhms = 1.0;
  static const double ledOnOhms = 10.0;
  static const double diodeVoltage = 0.7;
  static const double diodeOnOhms = 1.0;
  static const double diodeMaxAmps = 1.0;
  static const double switchClosedOhms = 0.05;
  static const double openSiemens = 1e-9;
  static const double leakSiemens = 1e-9;
  static const double ledMaxAmps = 0.030;
  static const double ledFullAmps = 0.020;
  static const double resistorMaxWatts = 0.25;
  static const double potMaxWatts = 0.25;
  static const double capMaxVolts = 25.0;
  static const double lampVolts = 6.0;
  static const double lampWatts = 0.6;
  static const double shortAmps = 2.0;

  /// Sumber daya papan ESP32: 3V3 dan VIN 5 V, dengan hambatan dalam kecil.
  static const double esp32SupplyVolts = 3.3;
  static const double esp32Supply5Volts = 5.0;
  static const double esp32SupplyOhms = 0.5;

  /// Pin GPIO mengeluarkan 3,3 V lewat hambatan seri khas ESP32.
  static const double gpioDriveOhms = 50.0;

  /// Pin masukan berhambatan tinggi, hanya untuk membaca tegangan.
  static const double gpioInputOhms = 1e6;

  /// Tegangan di atas ini dianggap HIGH saat dibaca program.
  static const double logicHighVolts = 1.65;

  /// Arus di bawah ini hanya derau numerik dari kebocoran, bukan arus nyata.
  static const double noiseAmps = 1e-6;

  /// Keadaan tunak (steady state): kapasitor dianggap terputus.
  static CircuitSolution solve(CircuitDoc doc) =>
      _run(doc, const SimState(), 0).solution;

  /// Satu langkah waktu [dt] detik dari keadaan [state].
  static StepResult step(CircuitDoc doc, SimState state, double dt) =>
      _run(doc, state, dt);

  static bool _isDiodeLike(PartKind k) =>
      k == PartKind.led || k == PartKind.diode;

  static double _vf(PlacedPart p) =>
      p.kind == PartKind.led ? p.ledColor.forwardVoltage : diodeVoltage;

  static double _ron(PlacedPart p) =>
      p.kind == PartKind.led ? ledOnOhms : diodeOnOhms;

  /// Hambatan pin A ke wiper dan wiper ke pin B.
  static (double, double) _potHalves(PlacedPart p) {
    final total = math.max(p.value, 1.0);
    final pos = math.max(0, math.min(100, p.variant)) / 100;
    return (math.max(total * pos, 0.01), math.max(total * (1 - pos), 0.01));
  }

  static StepResult _run(CircuitDoc doc, SimState state, double dt) {
    if (doc.parts.isEmpty) return StepResult(CircuitSolution.empty, state);

    // 1. Pin yang disambung kabel menjadi satu simpul (union-find).
    final keyIndex = <String, int>{};
    for (final p in doc.parts) {
      for (var pin = 0; pin < p.kind.pinCount; pin++) {
        keyIndex['${p.id}:$pin'] = keyIndex.length;
      }
    }
    final parent = List<int>.generate(keyIndex.length, (i) => i);
    int find(int i) {
      while (parent[i] != i) {
        parent[i] = parent[parent[i]];
        i = parent[i];
      }
      return i;
    }

    for (final w in doc.wires) {
      final a = keyIndex[w.a.key];
      final b = keyIndex[w.b.key];
      if (a == null || b == null) continue;
      parent[find(a)] = find(b);
    }

    final netOfRoot = <int, int>{};
    final netOfKey = List<int>.filled(keyIndex.length, 0);
    for (var i = 0; i < keyIndex.length; i++) {
      netOfKey[i] = netOfRoot.putIfAbsent(find(i), () => netOfRoot.length);
    }
    final netCount = netOfRoot.length;
    int netOf(String partId, int pin) => netOfKey[keyIndex['$partId:$pin']!];

    // 2. Acuan 0 volt: kutub negatif baterai pertama, lalu pin GND ESP32,
    //    atau pin pertama jika tidak ada keduanya.
    var groundNet = netOfKey[0];
    var grounded = false;
    for (final p in doc.parts) {
      if (p.kind == PartKind.battery) {
        groundNet = netOf(p.id, 1);
        grounded = true;
        break;
      }
    }
    if (!grounded) {
      for (final p in doc.parts) {
        if (p.kind == PartKind.esp32) {
          groundNet = netOf(p.id, esp32GroundPin);
          break;
        }
      }
    }
    final nodeIndex = List<int>.filled(netCount, -1);
    var n = 0;
    for (var net = 0; net < netCount; net++) {
      if (net != groundNet) nodeIndex[net] = n++;
    }

    // 3. Satu kali penyelesaian dengan keadaan dioda dan LED tertentu.
    List<double>? attempt(Map<String, bool> on) {
      final g = List.generate(n, (_) => List<double>.filled(n, 0));
      final cur = List<double>.filled(n, 0);

      void conduct(int netA, int netB, double s) {
        final a = nodeIndex[netA];
        final b = nodeIndex[netB];
        if (a >= 0) g[a][a] += s;
        if (b >= 0) g[b][b] += s;
        if (a >= 0 && b >= 0) {
          g[a][b] -= s;
          g[b][a] -= s;
        }
      }

      void inject(int net, double amps) {
        final i = nodeIndex[net];
        if (i >= 0) cur[i] += amps;
      }

      /// Sumber tegangan nyata: hambatan seri [ohms] dengan tegangan [volts]
      /// di antara [netA] dan [netB].
      void source(int netA, int netB, double volts, double ohms) {
        final s = 1 / ohms;
        conduct(netA, netB, s);
        inject(netA, s * volts);
        inject(netB, -s * volts);
      }

      // Kebocoran kecil ke acuan mencegah matriks singular pada simpul mengambang.
      for (var i = 0; i < n; i++) {
        g[i][i] += leakSiemens;
      }

      for (final p in doc.parts) {
        final a = netOf(p.id, 0);
        final b = netOf(p.id, 1);
        switch (p.kind) {
          case PartKind.battery:
            {
              final s = 1 / batteryInternalOhms;
              conduct(a, b, s);
              inject(a, s * p.value);
              inject(b, -s * p.value);
            }
          case PartKind.resistor:
            conduct(a, b, 1 / math.max(p.value, 0.001));
          case PartKind.led || PartKind.diode:
            {
              if (on[p.id] == true) {
                final s = 1 / _ron(p);
                final vf = _vf(p);
                conduct(a, b, s);
                inject(a, s * vf);
                inject(b, -s * vf);
              } else {
                conduct(a, b, openSiemens);
              }
            }
          case PartKind.toggleSwitch:
            conduct(a, b, p.isClosed ? 1 / switchClosedOhms : openSiemens);
          case PartKind.lamp:
            conduct(a, b, lampWatts / (lampVolts * lampVolts));
          case PartKind.potentiometer:
            {
              final w = netOf(p.id, 2);
              final (raw, rwb) = _potHalves(p);
              conduct(a, w, 1 / raw);
              conduct(w, b, 1 / rwb);
            }
          case PartKind.capacitor:
            {
              if (dt > 0) {
                final gc = math.max(p.value, 0.001) * 1e-6 / dt;
                final v0 = state.capVolts[p.id] ?? 0.0;
                conduct(a, b, gc);
                inject(a, gc * v0);
                inject(b, -gc * v0);
              } else {
                conduct(a, b, openSiemens);
              }
            }
          case PartKind.esp32:
            {
              final gnd = netOf(p.id, esp32GroundPin);
              for (var pin = 0; pin < esp32Pins.length; pin++) {
                final net = netOf(p.id, pin);
                switch (esp32Pins[pin].role) {
                  case Esp32Role.supply3v3:
                    source(net, gnd, esp32SupplyVolts, esp32SupplyOhms);
                  case Esp32Role.supply5v:
                    source(net, gnd, esp32Supply5Volts, esp32SupplyOhms);
                  case Esp32Role.ground:
                    // Semua pin GND tersambung di dalam papan.
                    if (pin != esp32GroundPin) {
                      conduct(net, gnd, 1 / 0.05);
                    }
                  case Esp32Role.gpio:
                    switch (state.gpio['${p.id}:$pin'] ?? GpioDrive.input) {
                      case GpioDrive.input:
                        conduct(net, gnd, 1 / gpioInputOhms);
                      case GpioDrive.low:
                        conduct(net, gnd, 1 / gpioDriveOhms);
                      case GpioDrive.high:
                        source(net, gnd, esp32SupplyVolts, gpioDriveOhms);
                    }
                }
              }
            }
        }
      }

      final x = _gauss(g, cur);
      if (x == null) return null;

      final volts = List<double>.filled(netCount, 0);
      for (var net = 0; net < netCount; net++) {
        final idx = nodeIndex[net];
        volts[net] = idx >= 0 ? x[idx] : 0;
      }
      return volts;
    }

    // 4. Cari keadaan dioda dan LED yang konsisten: menghantar hanya jika
    //    tegangan maju tercapai.
    final diodeOn = <String, bool>{
      for (final p in doc.parts)
        if (_isDiodeLike(p.kind)) p.id: state.diodeOn[p.id] ?? true,
    };
    List<double>? solved;
    for (var iter = 0; iter < 25; iter++) {
      solved = attempt(diodeOn);
      if (solved == null) break;

      var changed = false;
      for (final p in doc.parts) {
        if (!_isDiodeLike(p.kind)) continue;
        final vd = solved[netOf(p.id, 0)] - solved[netOf(p.id, 1)];
        final vf = _vf(p);
        final on = diodeOn[p.id] == true;
        if (on && vd < vf - 1e-6) {
          diodeOn[p.id] = false;
          changed = true;
        } else if (!on && vd > vf + 1e-6) {
          diodeOn[p.id] = true;
          changed = true;
        }
      }
      if (!changed) break;
    }

    final volts = solved;
    if (volts == null) {
      return StepResult(
        CircuitSolution(
          solved: false,
          warnings: [
            L10n.t('Rangkaian tidak dapat dihitung. Periksa sambungan kabel.'),
          ],
        ),
        state,
      );
    }

    // 5. Bacaan tiap komponen.
    final readings = <String, PartReading>{};
    final warnings = <String>{};
    var anyCurrent = false;
    final hasCapacitor = doc.parts.any((p) => p.kind == PartKind.capacitor);

    /// Sumber daya yang benar-benar tersambung ke rangkaian.
    final anySource = doc.parts.any(
      (p) =>
          p.kind == PartKind.battery ||
          (p.kind == PartKind.esp32 &&
              (doc.isPinConnected(PinRef(p.id, esp32Pin3v3)) ||
                  doc.isPinConnected(PinRef(p.id, esp32GroundPin)))),
    );

    for (final p in doc.parts) {
      final dv = volts[netOf(p.id, 0)] - volts[netOf(p.id, 1)];

      switch (p.kind) {
        case PartKind.battery:
          {
            final amps = (p.value - dv) / batteryInternalOhms;
            if (amps.abs() > 1e-6) anyCurrent = true;
            final shorted = amps > shortAmps;
            if (shorted) {
              warnings.add(
                L10n.t('Korsleting! Kutub baterai tersambung tanpa hambatan yang cukup.'),
              );
            }
            readings[p.id] = PartReading(
              current: amps,
              voltage: dv,
              power: dv * amps,
              overload: shorted,
              note: shorted ? L10n.t('Korsleting: arus terlalu besar.') : null,
            );
          }
        case PartKind.resistor:
          {
            final amps = dv / math.max(p.value, 0.001);
            final watts = dv * amps;
            final hot = watts > resistorMaxWatts;
            if (hot) warnings.add(L10n.t('Resistor kepanasan: daya melebihi 0,25 W.'));
            readings[p.id] = PartReading(
              current: amps,
              voltage: dv,
              power: watts,
              overload: hot,
              note: hot
                  ? L10n.t('Daya melebihi 0,25 W, resistor bisa terbakar.')
                  : null,
            );
          }
        case PartKind.led:
          {
            final on = diodeOn[p.id] == true;
            // Wajib memakai model yang sama dengan perhitungan simpul:
            // tegangan maju sesuai warna LED dan hambatan seri LED.
            final raw = on ? math.max(0.0, (dv - _vf(p)) / _ron(p)) : 0.0;
            final amps = raw < noiseAmps ? 0.0 : raw;
            final burn = amps > ledMaxAmps;
            final reversed = !on && dv < -0.5;
            String? note;
            if (burn) {
              note =
                  L10n.t('Arus melebihi 30 mA, LED bisa terbakar. Tambahkan resistor.');
              warnings.add(
                L10n.t('LED melebihi arus aman. Tambahkan resistor pembatas arus.'),
              );
            } else if (reversed) {
              note = L10n.t('LED terpasang terbalik.');
              warnings.add(
                L10n.t('LED terpasang terbalik: sambungkan anoda ke sisi positif.'),
              );
            }
            readings[p.id] = PartReading(
              current: amps,
              voltage: dv,
              power: math.max(0.0, dv * amps),
              glow: math.max(0.0, math.min(1.0, amps / ledFullAmps)),
              overload: burn,
              note: note,
            );
          }
        case PartKind.diode:
          {
            final on = diodeOn[p.id] == true;
            final raw = on ? math.max(0.0, (dv - _vf(p)) / _ron(p)) : 0.0;
            final amps = raw < noiseAmps ? 0.0 : raw;
            final burn = amps > diodeMaxAmps;
            String? note;
            if (burn) {
              note = L10n.t('Arus melebihi 1 A, dioda bisa terbakar.');
              warnings.add(
                L10n.t('Dioda melebihi arus 1 A. Tambahkan resistor pembatas arus.'),
              );
            } else if (!on && dv < -0.5) {
              note = L10n.t('Dioda menahan arus (bias mundur).');
            }
            readings[p.id] = PartReading(
              current: amps,
              voltage: dv,
              power: math.max(0.0, dv * amps),
              overload: burn,
              note: note,
            );
          }
        case PartKind.toggleSwitch:
          {
            final amps = p.isClosed ? dv / switchClosedOhms : 0.0;
            readings[p.id] = PartReading(
              current: amps,
              voltage: dv,
              power: dv * amps,
              note: p.isClosed ? null : L10n.t('Saklar terbuka: arus terputus.'),
            );
          }
        case PartKind.lamp:
          {
            final ohms = lampVolts * lampVolts / lampWatts;
            final amps = dv / ohms;
            final watts = dv * amps;
            final over = watts > lampWatts * 1.5;
            if (over)
              warnings.add(
                L10n.t('Lampu terlalu terang: tegangan melebihi rating 6 V.'),
              );
            readings[p.id] = PartReading(
              current: amps,
              voltage: dv,
              power: watts,
              glow: math.max(0.0, math.min(1.0, watts / lampWatts)),
              overload: over,
              note: over
                  ? L10n.t('Tegangan terlalu tinggi, filamen bisa putus.')
                  : null,
            );
          }
        case PartKind.potentiometer:
          {
            final (raw, rwb) = _potHalves(p);
            final v0 = volts[netOf(p.id, 0)];
            final vw = volts[netOf(p.id, 2)];
            final v1 = volts[netOf(p.id, 1)];
            final watts =
                (v0 - vw) * (v0 - vw) / raw + (vw - v1) * (vw - v1) / rwb;
            final hot = watts > potMaxWatts;
            if (hot)
              warnings.add(L10n.t('Potensiometer kepanasan: daya melebihi 0,25 W.'));
            readings[p.id] = PartReading(
              current: (v0 - vw) / raw,
              voltage: v0 - v1,
              power: watts,
              overload: hot,
              note: hot
                  ? L10n.t('Daya melebihi 0,25 W, potensiometer bisa terbakar.')
                  : L10n.t('Tegangan wiper: {v} terhadap acuan 0 V.', {
                      'v': formatVolts(vw),
                    }),
            );
          }
        case PartKind.capacitor:
          {
            final farads = math.max(p.value, 0.001) * 1e-6;
            final before = state.capVolts[p.id] ?? 0.0;
            final amps = dt > 0 ? farads / dt * (dv - before) : 0.0;
            final over = dv.abs() > capMaxVolts;
            if (over) warnings.add(L10n.t('Kapasitor melebihi tegangan 25 V.'));
            readings[p.id] = PartReading(
              current: amps,
              voltage: dv,
              power: dv * amps,
              overload: over,
              note: over
                  ? L10n.t('Tegangan melebihi 25 V, kapasitor bisa rusak.')
                  : null,
            );
          }
        case PartKind.esp32:
          {
            final gndV = volts[netOf(p.id, esp32GroundPin)];
            var supplyAmps = 0.0;
            var outputPins = 0;
            var highPins = 0;
            for (var pin = 0; pin < esp32Pins.length; pin++) {
              final role = esp32Pins[pin].role;
              final pinVolts = volts[netOf(p.id, pin)] - gndV;
              if (role == Esp32Role.supply3v3) {
                supplyAmps += (esp32SupplyVolts - pinVolts) / esp32SupplyOhms;
              } else if (role == Esp32Role.supply5v) {
                supplyAmps += (esp32Supply5Volts - pinVolts) / esp32SupplyOhms;
              } else if (role == Esp32Role.gpio) {
                final drive = state.gpio['${p.id}:$pin'] ?? GpioDrive.input;
                if (drive != GpioDrive.input) {
                  outputPins++;
                  if (drive == GpioDrive.high) highPins++;
                }
              }
            }

            final shorted = supplyAmps.abs() > shortAmps;
            if (supplyAmps.abs() > 1e-6) anyCurrent = true;
            if (shorted) {
              warnings.add(
                L10n.t('Korsleting pada pin daya ESP32! Periksa sambungan 3V3 dan GND.'),
              );
            }
            readings[p.id] = PartReading(
              current: supplyAmps,
              voltage: esp32SupplyVolts,
              power: (esp32SupplyVolts * supplyAmps).abs(),
              overload: shorted,
              note: shorted
                  ? L10n.t('Arus pin daya terlalu besar, papan bisa rusak.')
                  : outputPins == 0
                  ? L10n.t('Belum ada pin keluaran. Susun program blok lalu jalankan.')
                  : L10n.t('{a} pin keluaran aktif, {b} berlogika HIGH.', {
                'a': outputPins,
                'b': highPins,
              }),
            );
          }
      }
    }

    // Papan yang menjalankan program boleh saja sedang mematikan semua
    // keluarannya, jadi bukan berarti rangkaiannya salah.
    final hasProgram = doc.parts.any(
      (p) => p.kind == PartKind.esp32 && p.program.isNotEmpty,
    );

    // Rangkaian RC yang sudah penuh terisi memang tidak mengalirkan arus.
    if (anySource && !anyCurrent && !hasCapacitor && !hasProgram) {
      warnings.add(
        L10n.t('Belum ada arus mengalir: rangkaian belum tertutup atau saklar terbuka.'),
      );
    }

    final pinVoltages = <String, double>{
      for (final p in doc.parts)
        for (var pin = 0; pin < p.kind.pinCount; pin++)
          '${p.id}:$pin': volts[netOf(p.id, pin)],
    };

    final nextCaps = <String, double>{
      for (final p in doc.parts)
        if (p.kind == PartKind.capacitor)
          p.id: volts[netOf(p.id, 0)] - volts[netOf(p.id, 1)],
    };

    return StepResult(
      CircuitSolution(
        readings: readings,
        pinVoltages: pinVoltages,
        warnings: warnings.toList(),
      ),
      SimState(
        capVolts: nextCaps,
        diodeOn: Map.of(diodeOn),
        time: state.time + dt,
        gpio: state.gpio,
      ),
    );
  }

  /// Eliminasi Gauss dengan pivot parsial. Null jika matriks singular.
  static List<double>? _gauss(List<List<double>> a, List<double> b) {
    final n = b.length;

    for (var col = 0; col < n; col++) {
      var pivot = col;
      var best = a[col][col].abs();
      for (var r = col + 1; r < n; r++) {
        final v = a[r][col].abs();
        if (v > best) {
          best = v;
          pivot = r;
        }
      }
      if (best < 1e-18) return null;

      if (pivot != col) {
        final rowA = a[pivot];
        a[pivot] = a[col];
        a[col] = rowA;
        final tb = b[pivot];
        b[pivot] = b[col];
        b[col] = tb;
      }

      for (var r = col + 1; r < n; r++) {
        final f = a[r][col] / a[col][col];
        if (f == 0) continue;
        for (var c = col; c < n; c++) {
          a[r][c] -= f * a[col][c];
        }
        b[r] -= f * b[col];
      }
    }

    final x = List<double>.filled(n, 0);
    for (var r = n - 1; r >= 0; r--) {
      var s = b[r];
      for (var c = r + 1; c < n; c++) {
        s -= a[r][c] * x[c];
      }
      x[r] = s / a[r][r];
    }
    return x;
  }
}
