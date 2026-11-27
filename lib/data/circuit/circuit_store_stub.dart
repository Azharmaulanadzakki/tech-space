import '../../domain/circuit/circuit_models.dart';
import '../../domain/circuit/circuit_store.dart';

/// Versi web: proyek hanya disimpan di memori selama tab terbuka.
class PlatformCircuitStore implements CircuitStore {
  static final Map<String, Map<String, CircuitDoc>> _memory = {};

  Map<String, CircuitDoc> _of(String userId) =>
      _memory.putIfAbsent(userId, () => <String, CircuitDoc>{});

  @override
  Future<List<CircuitDoc>> loadAll(String userId) async {
    final list = _of(userId).values.toList()
      ..sort(
        (a, b) => (b.updatedAt?.millisecondsSinceEpoch ?? 0).compareTo(
          a.updatedAt?.millisecondsSinceEpoch ?? 0,
        ),
      );
    return list;
  }

  @override
  Future<void> save(String userId, CircuitDoc doc) async {
    _of(userId)[doc.id] = doc;
  }

  @override
  Future<void> delete(String userId, String docId) async {
    _of(userId).remove(docId);
  }
}
