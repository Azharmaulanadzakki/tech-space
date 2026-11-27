import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../domain/circuit/circuit_models.dart';
import '../../domain/circuit/circuit_store.dart';

/// Proyek disimpan sebagai satu berkas JSON per akun. Semua operasi
/// diserialkan supaya baca-ubah-tulis tidak saling menimpa.
class PlatformCircuitStore implements CircuitStore {
  Future<void> _tail = Future<void>.value();

  Future<T> _locked<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stack) {
        completer.completeError(error, stack);
      }
    });
    return completer.future;
  }

  Future<File> _file(String userId) async {
    final dir = await getApplicationDocumentsDirectory();
    final safe = userId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return File('${dir.path}/circuit_projects_$safe.json');
  }

  Future<List<CircuitDoc>> _read(String userId) async {
    final file = await _file(userId);
    if (!await file.exists()) return [];

    try {
      final decoded = jsonDecode(await file.readAsString());
      final raw = decoded is Map ? decoded['projects'] : null;
      if (raw is! List)
        throw const FormatException('Bentuk berkas tidak dikenal');

      final out = <CircuitDoc>[];
      for (final item in raw) {
        final doc = CircuitDoc.tryFromJson(item);
        if (doc != null) out.add(doc);
      }
      return out;
    } on FormatException {
      // Berkas rusak disimpan sebagai cadangan, bukan dihapus diam-diam.
      final backup = File(
        '${file.path}.corrupt-${DateTime.now().millisecondsSinceEpoch}',
      );
      await file.rename(backup.path);
      return [];
    }
  }

  Future<void> _write(String userId, List<CircuitDoc> docs) async {
    final file = await _file(userId);
    final temp = File('${file.path}.tmp');
    final text = jsonEncode({
      'version': 1,
      'projects': [for (final d in docs) d.toJson()],
    });

    // Tulis ke berkas sementara dulu, supaya berkas lama tidak setengah tertimpa.
    await temp.writeAsString(text, flush: true);
    await temp.rename(file.path);
  }

  static int _byNewest(CircuitDoc a, CircuitDoc b) {
    final ta = a.updatedAt?.millisecondsSinceEpoch ?? 0;
    final tb = b.updatedAt?.millisecondsSinceEpoch ?? 0;
    return tb.compareTo(ta);
  }

  @override
  Future<List<CircuitDoc>> loadAll(String userId) => _locked(() async {
    final list = await _read(userId);
    list.sort(_byNewest);
    return list;
  });

  @override
  Future<void> save(String userId, CircuitDoc doc) => _locked(() async {
    final list = await _read(userId);
    final index = list.indexWhere((d) => d.id == doc.id);
    if (index >= 0) {
      list[index] = doc;
    } else {
      list.add(doc);
    }
    await _write(userId, list);
  });

  @override
  Future<void> delete(String userId, String docId) => _locked(() async {
    final list = await _read(userId);
    final kept = list.where((d) => d.id != docId).toList();
    if (kept.length != list.length) await _write(userId, kept);
  });
}
