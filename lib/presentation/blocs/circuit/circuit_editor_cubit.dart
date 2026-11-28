import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/l10n.dart';
import '../../../domain/circuit/circuit_models.dart';
import '../../../domain/circuit/circuit_program.dart';
import '../../../domain/circuit/circuit_simulator.dart';
import '../../../domain/circuit/circuit_solver.dart';
import '../../../domain/circuit/circuit_store.dart';

enum EditorStatus { loading, ready, failure }

class CircuitEditorState extends Equatable {
  const CircuitEditorState({
    this.status = EditorStatus.loading,
    this.doc,
    this.selectedPartId,
    this.selectedWireId,
    this.pendingPin,
    this.simulating = false,
    this.solution,
    this.simTime = 0,
    this.simSpeed = 1,
    this.gpio = const {},
    this.canUndo = false,
    this.canRedo = false,
    this.saved = true,
    this.notice,
    this.noticeIsError = false,
    this.error,
  });

  final EditorStatus status;
  final CircuitDoc? doc;
  final String? selectedPartId;
  final String? selectedWireId;

  /// Pin pertama yang sudah diketuk, menunggu pin tujuan.
  final PinRef? pendingPin;
  final bool simulating;
  final CircuitSolution? solution;

  /// Waktu simulasi (detik) dan kecepatannya (1, 2, atau 5).
  final double simTime;
  final int simSpeed;

  /// Keadaan pin GPIO ESP32 saat simulasi, kunci "idKomponen:pin".
  final Map<String, GpioDrive> gpio;
  final bool canUndo;
  final bool canRedo;
  final bool saved;

  /// Pesan sementara untuk snackbar: hilang pada emit berikutnya.
  final String? notice;
  final bool noticeIsError;
  final String? error;

  PlacedPart? get selectedPart {
    final id = selectedPartId;
    return id == null ? null : doc?.partById(id);
  }

  bool get hasCapacitor =>
      doc?.parts.any((p) => p.kind == PartKind.capacitor) ?? false;

  bool get hasEsp32 => doc?.parts.any((p) => p.kind == PartKind.esp32) ?? false;

  /// Ada papan ESP32 yang menjalankan program blok, jadi butuh pewaktu.
  bool get hasRunningProgram =>
      doc?.parts.any((p) => p.kind == PartKind.esp32 && p.program.isNotEmpty) ??
      false;

  /// Pewaktu hanya perlu berjalan jika ada kapasitor atau program ESP32.
  bool get needsClock => hasCapacitor || hasRunningProgram;

  /// Papan ESP32 pertama, tempat panel program ditampilkan.
  PlacedPart? get esp32Part {
    for (final p in doc?.parts ?? const <PlacedPart>[]) {
      if (p.kind == PartKind.esp32) return p;
    }
    return null;
  }

  GpioDrive driveOf(String partId, int pin) =>
      gpio['$partId:$pin'] ?? GpioDrive.input;

  CircuitEditorState copyWith({
    EditorStatus? status,
    CircuitDoc? doc,
    String? selectedPartId,
    String? selectedWireId,
    bool clearSelection = false,
    PinRef? pendingPin,
    bool clearPending = false,
    bool? simulating,
    CircuitSolution? solution,
    bool clearSolution = false,
    double? simTime,
    int? simSpeed,
    Map<String, GpioDrive>? gpio,
    bool? canUndo,
    bool? canRedo,
    bool? saved,
    String? notice,
    bool noticeIsError = false,
    String? error,
  }) {
    return CircuitEditorState(
      status: status ?? this.status,
      doc: doc ?? this.doc,
      selectedPartId: clearSelection
          ? selectedPartId
          : (selectedPartId ?? this.selectedPartId),
      selectedWireId: clearSelection
          ? selectedWireId
          : (selectedWireId ?? this.selectedWireId),
      pendingPin: clearPending ? null : (pendingPin ?? this.pendingPin),
      simulating: simulating ?? this.simulating,
      solution: clearSolution ? null : (solution ?? this.solution),
      simTime: simTime ?? this.simTime,
      simSpeed: simSpeed ?? this.simSpeed,
      gpio: gpio ?? this.gpio,
      canUndo: canUndo ?? this.canUndo,
      canRedo: canRedo ?? this.canRedo,
      saved: saved ?? this.saved,
      notice: notice,
      noticeIsError: noticeIsError,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
    status,
    doc,
    selectedPartId,
    selectedWireId,
    pendingPin,
    simulating,
    solution,
    simTime,
    simSpeed,
    gpio,
    canUndo,
    canRedo,
    saved,
    notice,
    noticeIsError,
    error,
  ];
}

class CircuitEditorCubit extends Cubit<CircuitEditorState> {
  CircuitEditorCubit({
    required CircuitStore store,
    required String userId,
    required String docId,
  }) : _store = store,
       _userId = userId,
       _docId = docId,
       super(const CircuitEditorState());

  final CircuitStore _store;
  final String _userId;
  final String _docId;

  static const _maxHistory = 60;

  /// Satu langkah waktu simulasi (detik). Satu detak pewaktu (50 ms nyata)
  /// menjalankan 10 langkah per kecepatan, jadi 1x sama dengan waktu nyata.
  static const double _substep = 0.005;

  final List<CircuitDoc> _undo = [];
  final List<CircuitDoc> _redo = [];
  Timer? _saveTimer;
  Timer? _simTimer;
  bool _dirty = false;

  /// Mesin simulasi: program ESP32, kapasitor, dan waktu. Null saat berhenti.
  CircuitSimulator? _engine;

  Map<String, GpioDrive> get _gpio => _engine?.gpio ?? const {};

  /// Satu langkah waktu saat simulasi berjalan; null jika sedang berhenti.
  CircuitSolution? _stepSolution(CircuitDoc doc) {
    final engine = _engine;
    if (!state.simulating || engine == null) return null;
    engine.setDoc(doc);
    return engine.step().solution;
  }

  // ---------- memuat dan menyimpan ----------

  Future<void> load() async {
    try {
      final all = await _store.loadAll(_userId);
      CircuitDoc? found;
      for (final d in all) {
        if (d.id == _docId) found = d;
      }
      if (isClosed) return;

      if (found == null) {
        emit(
          state.copyWith(
            status: EditorStatus.failure,
            error: L10n.t('Proyek tidak ditemukan.'),
          ),
        );
      } else {
        emit(state.copyWith(status: EditorStatus.ready, doc: found));
      }
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: EditorStatus.failure,
          error: L10n.t('Gagal membuka proyek.'),
        ),
      );
    }
  }

  void _scheduleSave() {
    _dirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 800), () {
      unawaited(_flush());
    });
  }

  Future<void> _flush() async {
    final doc = state.doc;
    if (doc == null || !_dirty) return;
    _dirty = false;

    try {
      await _store.save(_userId, doc);
      if (!isClosed) emit(state.copyWith(saved: true));
    } catch (_) {
      _dirty = true;
      if (!isClosed)
        emit(state.copyWith(error: L10n.t('Gagal menyimpan proyek.')));
    }
  }

  Future<void> saveNow() {
    _saveTimer?.cancel();
    return _flush();
  }

  // ---------- perubahan dokumen ----------

  void _remember(CircuitDoc current) {
    _undo.add(current);
    if (_undo.length > _maxHistory) _undo.removeAt(0);
    _redo.clear();
  }

  void _apply(
    CircuitDoc next, {
    bool history = true,
    String? selectPart,
    String? selectWire,
    bool clearSelection = false,
    String? notice,
  }) {
    final current = state.doc;
    if (current == null) return;
    if (history) _remember(current);

    final stamped = next.touch(DateTime.now());
    _scheduleSave();

    emit(
      state.copyWith(
        doc: stamped,
        selectedPartId: selectPart,
        selectedWireId: selectWire,
        clearSelection:
            clearSelection || selectPart != null || selectWire != null,
        clearPending: true,
        solution: _stepSolution(stamped),
        clearSolution: !state.simulating,
        gpio: _gpio,
        canUndo: _undo.isNotEmpty,
        canRedo: _redo.isNotEmpty,
        saved: false,
        notice: notice,
      ),
    );
  }

  static double _snap(double v) => CircuitDoc.snap(v);

  /// Menambah komponen di dekat ([cx], [cy]), digeser jika menimpa yang lain.
  void addPart(PartKind kind, double cx, double cy) {
    final doc = state.doc;
    if (doc == null || state.simulating) return;

    var x = _snap(cx);
    var y = _snap(cy);
    for (var i = 0; i < 12; i++) {
      final clash = doc.parts.any(
        (p) => (p.x - x).abs() < 60 && (p.y - y).abs() < 40,
      );
      if (!clash) break;
      x += CircuitDoc.grid * 2;
      y += CircuitDoc.grid;
    }

    final part = PlacedPart.create(
      id: doc.nextPartId(),
      kind: kind,
      x: x,
      y: y,
    );
    _apply(doc.addPart(part), selectPart: part.id);
  }

  void rotateSelected() {
    final doc = state.doc;
    final part = state.selectedPart;
    if (doc == null || part == null || state.simulating) return;
    _apply(
      doc.replacePart(part.copyWith(rotation: (part.rotation + 1) % 4)),
      selectPart: part.id,
    );
  }

  void duplicateSelected() {
    final doc = state.doc;
    final part = state.selectedPart;
    if (doc == null || part == null || state.simulating) return;

    final copy = PlacedPart(
      id: doc.nextPartId(),
      kind: part.kind,
      x: part.x + 40,
      y: part.y + 40,
      rotation: part.rotation,
      value: part.value,
      variant: part.variant,
    );
    _apply(doc.addPart(copy), selectPart: copy.id);
  }

  void deleteSelected() {
    final doc = state.doc;
    if (doc == null || state.simulating) return;

    final partId = state.selectedPartId;
    final wireId = state.selectedWireId;
    if (partId != null) {
      _apply(doc.removePart(partId), clearSelection: true);
    } else if (wireId != null) {
      _apply(doc.removeWire(wireId), clearSelection: true);
    }
  }

  void setValue(double value) {
    final doc = state.doc;
    final part = state.selectedPart;
    if (doc == null || part == null || state.simulating) return;
    if (!value.isFinite) return;

    final limited = switch (part.kind) {
      PartKind.battery => math.max(0.5, math.min(value, 48.0)),
      PartKind.resistor => math.max(1.0, math.min(value, 10000000.0)),
      PartKind.potentiometer => math.max(100.0, math.min(value, 1000000.0)),
      PartKind.capacitor => math.max(0.1, math.min(value, 10000.0)),
      _ => value,
    };
    _apply(doc.replacePart(part.copyWith(value: limited)), selectPart: part.id);
  }

  void setVariant(int variant) {
    final doc = state.doc;
    final part = state.selectedPart;
    if (doc == null || part == null || state.simulating) return;
    _apply(
      doc.replacePart(part.copyWith(variant: variant)),
      selectPart: part.id,
    );
  }

  /// Menggeser wiper potensiometer 0 sampai 100. Boleh saat simulasi berjalan.
  /// Riwayat undo dicatat sekali lewat [beginDrag] di awal geseran.
  void setWiper(int percent) {
    final doc = state.doc;
    final part = state.selectedPart;
    if (doc == null || part == null || part.kind != PartKind.potentiometer)
      return;

    final v = math.max(0, math.min(100, percent));
    if (v == part.variant) return;
    _apply(
      doc.replacePart(part.copyWith(variant: v)),
      history: false,
      selectPart: part.id,
    );
  }

  /// Dipakai saat simulasi: tidak masuk riwayat undo.
  void toggleSwitch(String partId) {
    final doc = state.doc;
    final part = doc?.partById(partId);
    if (doc == null || part == null || part.kind != PartKind.toggleSwitch)
      return;
    _apply(
      doc.replacePart(part.copyWith(variant: part.isClosed ? 0 : 1)),
      history: false,
      selectPart: partId,
    );
  }

  /// Mengganti seluruh program blok pada satu papan ESP32.
  void setProgram(String partId, List<ProgramBlock> program) {
    final doc = state.doc;
    final part = doc?.partById(partId);
    if (doc == null || part == null || part.kind != PartKind.esp32) return;
    if (blocksEqual(part.program, program)) return;

    _apply(
      doc.replacePart(part.copyWith(program: program)),
      selectPart: partId,
    );
  }

  /// Menyalakan atau mematikan latar breadboard.
  void setBoard(BoardKind board) {
    final doc = state.doc;
    if (doc == null || doc.board == board) return;
    _apply(doc.withBoard(board), history: true);
  }

  // ---------- menyeret komponen ----------

  void beginDrag() {
    final doc = state.doc;
    if (doc == null || state.simulating) return;
    _remember(doc);
    emit(state.copyWith(canUndo: true, canRedo: false));
  }

  void dragPart(String partId, double x, double y) {
    final doc = state.doc;
    final part = doc?.partById(partId);
    if (doc == null || part == null || state.simulating) return;

    final sx = _snap(x);
    final sy = _snap(y);
    if (sx == part.x && sy == part.y) return;

    emit(
      state.copyWith(
        doc: doc.replacePart(part.copyWith(x: sx, y: sy)),
        selectedPartId: partId,
        clearSelection: true,
        saved: false,
      ),
    );
  }

  void endDrag() => _scheduleSave();

  // ---------- ketukan ----------

  void tapPin(PinRef pin) {
    final doc = state.doc;
    if (doc == null || state.simulating) return;

    final pending = state.pendingPin;
    if (pending == null) {
      emit(state.copyWith(pendingPin: pin, clearSelection: true));
      return;
    }
    if (pending == pin) {
      emit(state.copyWith(clearPending: true));
      return;
    }

    final issue = doc.wireIssue(pending, pin);
    if (issue != null) {
      emit(
        state.copyWith(clearPending: true, notice: issue, noticeIsError: true),
      );
      return;
    }

    final next = doc.addWire(pending, pin);
    _apply(next, selectWire: next.wires.last.id);
  }

  void tapPart(String partId) {
    final doc = state.doc;
    final part = doc?.partById(partId);
    if (doc == null || part == null) return;

    if (state.simulating && part.kind == PartKind.toggleSwitch) {
      toggleSwitch(partId);
      return;
    }
    emit(
      state.copyWith(
        selectedPartId: partId,
        clearSelection: true,
        clearPending: true,
      ),
    );
  }

  void tapWire(String wireId) {
    if (state.simulating) return;
    emit(
      state.copyWith(
        selectedWireId: wireId,
        clearSelection: true,
        clearPending: true,
      ),
    );
  }

  void clearSelection() {
    emit(state.copyWith(clearSelection: true, clearPending: true));
  }

  // ---------- simulasi ----------

  void setSimulating(bool on) {
    final doc = state.doc;
    if (doc == null) return;

    _simTimer?.cancel();
    _simTimer = null;

    if (!on) {
      _engine = null;
      emit(
        state.copyWith(
          simulating: false,
          clearSolution: true,
          simTime: 0,
          gpio: const {},
        ),
      );
      return;
    }

    final engine = CircuitSimulator(doc, substep: _substep);
    _engine = engine;
    final first = engine.step();

    emit(
      state.copyWith(
        simulating: true,
        solution: first.solution,
        simTime: engine.time,
        gpio: engine.gpio,
        clearPending: true,
      ),
    );

    // Pewaktu hanya perlu jika ada kapasitor atau program ESP32. Selain itu
    // hasilnya tunak dan cukup dihitung sekali.
    if (state.needsClock) {
      _simTimer = Timer.periodic(
        const Duration(milliseconds: 50),
        (_) => _tick(),
      );
    }
  }

  void _tick() {
    final doc = state.doc;
    final engine = _engine;
    if (doc == null || !state.simulating || engine == null) {
      _simTimer?.cancel();
      return;
    }

    engine.setDoc(doc);
    final r = engine.advance(10 * state.simSpeed);
    emit(
      state.copyWith(
        solution: r.solution,
        simTime: engine.time,
        gpio: engine.gpio,
      ),
    );
  }

  void setSimSpeed(int speed) {
    if (speed != 1 && speed != 2 && speed != 5) return;
    emit(state.copyWith(simSpeed: speed));
  }

  /// Mengosongkan semua kapasitor, mengulang program, dan memulai waktu dari nol.
  void resetSimTime() {
    final doc = state.doc;
    final engine = _engine;
    if (doc == null || !state.simulating || engine == null) return;

    engine.setDoc(doc);
    engine.reset();
    final r = engine.step();
    emit(
      state.copyWith(
        solution: r.solution,
        simTime: engine.time,
        gpio: engine.gpio,
      ),
    );
  }

  // ---------- riwayat ----------

  void _afterHistory(CircuitDoc doc) {
    _scheduleSave();
    emit(
      state.copyWith(
        doc: doc,
        clearSelection: true,
        clearPending: true,
        solution: _stepSolution(doc),
        clearSolution: !state.simulating,
        gpio: _gpio,
        canUndo: _undo.isNotEmpty,
        canRedo: _redo.isNotEmpty,
        saved: false,
      ),
    );
  }

  void undo() {
    final current = state.doc;
    if (current == null || _undo.isEmpty || state.simulating) return;
    _redo.add(current);
    _afterHistory(_undo.removeLast());
  }

  void redo() {
    final current = state.doc;
    if (current == null || _redo.isEmpty || state.simulating) return;
    _undo.add(current);
    _afterHistory(_redo.removeLast());
  }

  void rename(String name) {
    final doc = state.doc;
    final clean = name.trim();
    if (doc == null || clean.isEmpty) return;
    _apply(doc.rename(clean), history: false);
  }

  @override
  Future<void> close() async {
    _saveTimer?.cancel();
    _simTimer?.cancel();
    await _flush();
    return super.close();
  }
}
