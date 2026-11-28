import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/l10n.dart';
import '../../../domain/circuit/circuit_models.dart';
import '../../../domain/circuit/circuit_store.dart';
import '../../../domain/circuit/circuit_templates.dart';

enum CircuitListStatus { loading, ready, failure }

class CircuitHomeState extends Equatable {
  const CircuitHomeState({
    this.status = CircuitListStatus.loading,
    this.projects = const [],
    this.error,
  });

  final CircuitListStatus status;
  final List<CircuitDoc> projects;
  final String? error;

  @override
  List<Object?> get props => [status, projects, error];
}

class CircuitHomeCubit extends Cubit<CircuitHomeState> {
  CircuitHomeCubit(this._store) : super(const CircuitHomeState());

  final CircuitStore _store;

  String _newId() => 'c${DateTime.now().millisecondsSinceEpoch}';

  Future<void> load(String userId) async {
    try {
      final projects = await _store.loadAll(userId);
      if (isClosed) return;
      emit(
        CircuitHomeState(status: CircuitListStatus.ready, projects: projects),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        CircuitHomeState(
          status: CircuitListStatus.failure,
          error: L10n.t('Gagal memuat proyek. Coba lagi.'),
        ),
      );
    }
  }

  /// Membuat proyek kosong. Mengembalikan ID, atau null jika gagal.
  Future<String?> createBlank(String userId) async {
    try {
      final doc = CircuitDoc(
        id: _newId(),
        name: L10n.t('Rangkaian {n}', {'n': state.projects.length + 1}),
        updatedAt: DateTime.now(),
      );
      await _store.save(userId, doc);
      return doc.id;
    } catch (_) {
      return null;
    }
  }

  Future<String?> createFromTemplate(String userId, CircuitTemplate t) async {
    try {
      final doc = t.build(_newId(), t.title).touch(DateTime.now());
      await _store.save(userId, doc);
      return doc.id;
    } catch (_) {
      return null;
    }
  }

  Future<void> delete(String userId, String docId) async {
    try {
      await _store.delete(userId, docId);
    } catch (_) {}
    await load(userId);
  }

  Future<void> rename(String userId, CircuitDoc doc, String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    try {
      await _store.save(userId, doc.rename(clean).touch(DateTime.now()));
    } catch (_) {}
    await load(userId);
  }
}
