import 'circuit_models.dart';
import 'circuit_program.dart';
import 'circuit_solver.dart';

/// Mesin simulasi: menjalankan program blok ESP32, menghitung rangkaian,
/// lalu membaca kembali tegangan pin sebagai masukan untuk langkah berikutnya.
///
/// Dipakai cubit dan tes, sehingga perilaku yang diuji sama dengan yang
/// berjalan di layar.
class CircuitSimulator {
  CircuitSimulator(this.doc, {this.substep = 0.005}) {
    _sync();
  }

  CircuitDoc doc;

  /// Satu langkah waktu (detik).
  final double substep;

  final Map<String, ProgramRunner> _runners = {};
  SimState _state = const SimState();

  SimState get state => _state;

  Map<String, GpioDrive> get gpio => _state.gpio;

  double get time => _state.time;

  /// Penafsir program untuk satu papan, berguna saat menampilkan status.
  ProgramRunner? runnerOf(String partId) => _runners[partId];

  /// Menyamakan penafsir dengan dokumen: papan baru dibuatkan, papan yang
  /// dihapus dibuang, dan program yang berubah dimulai dari awal.
  void _sync() {
    final ids = <String>{
      for (final p in doc.parts)
        if (p.kind == PartKind.esp32) p.id,
    };
    _runners.removeWhere((id, _) => !ids.contains(id));

    for (final p in doc.parts) {
      if (p.kind != PartKind.esp32) continue;
      final runner = _runners.putIfAbsent(
        p.id,
        () => ProgramRunner(p.program),
      );
      if (!blocksEqual(runner.program, p.program)) runner.program = p.program;
    }
  }

  /// Mengganti dokumen, misalnya setelah pengguna menambah komponen.
  void setDoc(CircuitDoc next) {
    doc = next;
    _sync();
  }

  /// Mengosongkan kapasitor, mengulang program, dan memulai waktu dari nol.
  void reset() {
    _state = const SimState();
    for (final runner in _runners.values) {
      runner.reset();
    }
  }

  /// Satu langkah waktu.
  StepResult step() {
    _sync();

    final drives = <String, GpioDrive>{};
    for (final entry in _runners.entries) {
      final runner = entry.value;
      runner.advance(substep * 1000);
      for (final d in runner.drives.entries) {
        drives['${entry.key}:${d.key}'] = d.value;
      }
    }

    final result = CircuitSolver.step(
      doc,
      SimState(
        capVolts: _state.capVolts,
        diodeOn: _state.diodeOn,
        time: _state.time,
        gpio: drives,
      ),
      substep,
    );
    _state = result.next;

    // Tegangan pin dibaca setelah rangkaian dihitung, lalu dipakai blok JIKA
    // pada langkah berikutnya.
    for (final p in doc.parts) {
      if (p.kind != PartKind.esp32) continue;
      final runner = _runners[p.id];
      if (runner == null) continue;
      final gnd = result.solution.pinVoltages['${p.id}:$esp32GroundPin'] ?? 0;
      for (final pin in esp32GpioPins) {
        final v = result.solution.pinVoltages['${p.id}:$pin'];
        if (v == null) continue;
        runner.setInput(pin, v - gnd > CircuitSolver.logicHighVolts);
      }
    }

    return result;
  }

  /// Menjalankan [steps] langkah waktu dan mengembalikan hasil terakhir.
  StepResult advance(int steps) {
    var count = steps < 1 ? 1 : steps;
    var result = step();
    for (var i = 1; i < count; i++) {
      result = step();
    }
    return result;
  }
}
