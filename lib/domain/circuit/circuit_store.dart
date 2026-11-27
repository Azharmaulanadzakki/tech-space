import 'circuit_models.dart';

/// Penyimpanan proyek rangkaian di perangkat. Berjalan tanpa internet.
abstract class CircuitStore {
  /// Terbaru di atas.
  Future<List<CircuitDoc>> loadAll(String userId);

  /// Membuat atau memperbarui proyek berdasarkan ID.
  Future<void> save(String userId, CircuitDoc doc);

  Future<void> delete(String userId, String docId);
}
