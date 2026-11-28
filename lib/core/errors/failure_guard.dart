import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../l10n/l10n.dart';
import 'failures.dart';

/// Membungkus operasi Firebase: timeout dan error teknis
/// diubah menjadi [Failure] dengan pesan yang ramah.
Future<T> guardFirebase<T>(
  Future<T> Function() action, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  try {
    return await action().timeout(timeout);
  } on Failure {
    rethrow;
  } on TimeoutException {
    throw Failure(
      L10n.t('Koneksi terlalu lama. Periksa internet lalu coba lagi.'),
    );
  } on FirebaseException catch (e) {
    switch (e.code) {
      case 'permission-denied':
        throw Failure(
          L10n.t('Akses ditolak oleh Firestore. Periksa Security Rules.'),
        );
      case 'unavailable':
        throw Failure(
          L10n.t('Server tidak dapat dijangkau. Periksa internet kamu.'),
        );
      default:
        throw Failure(
          L10n.t('Terjadi kesalahan database ({code}).', {'code': e.code}),
        );
    }
  } catch (_) {
    throw Failure(L10n.t('Terjadi kesalahan tak terduga. Coba lagi.'));
  }
}
