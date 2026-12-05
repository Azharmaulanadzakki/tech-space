import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/failures.dart';
import '../../core/l10n/l10n.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote);

  final AuthRemoteDataSource _remote;

  static const _timeout = Duration(seconds: 15);

  @override
  Stream<UserEntity?> authStateChanges() => _remote.authStateChanges();

  @override
  Future<UserEntity> signIn({
    required String email,
    required String password,
  }) => _guard(() => _remote.signIn(email, password));

  @override
  Future<UserEntity> register({
    required String name,
    required String email,
    required String password,
  }) => _guard(() => _remote.register(name, email, password));

  @override
  Future<UserEntity> updateProfile({required String name, String? photoUrl}) =>
      _guard(() => _remote.updateProfile(name: name, photoUrl: photoUrl));

  @override
  Future<void> signOut() => _guard(_remote.signOut);

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _remote.sendPasswordReset(email));

  /// Semua error teknis diubah menjadi [Failure] berpesan ramah.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(_timeout);
    } on Failure {
      // Pesan yang sudah ramah (misalnya akun dinonaktifkan) diteruskan apa adanya.
      rethrow;
    } on TimeoutException {
      throw Failure(
        L10n.t('Koneksi terlalu lama. Periksa internet lalu coba lagi.'),
      );
    } on FirebaseAuthException catch (e) {
      throw Failure(_authMessage(e.code));
    } on FirebaseException catch (e) {
      throw Failure(_databaseMessage(e.code));
    } catch (_) {
      throw Failure(L10n.t('Terjadi kesalahan tak terduga. Coba lagi.'));
    }
  }

  String _authMessage(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'wrong-password':
      case 'user-not-found':
        return L10n.t('Email atau password salah.');
      case 'invalid-email':
        return L10n.t('Format email tidak valid.');
      case 'email-already-in-use':
        return L10n.t('Email sudah terdaftar. Silakan login.');
      case 'weak-password':
        return L10n.t('Password terlalu lemah (minimal 6 karakter).');
      case 'user-disabled':
        return L10n.t('Akun ini dinonaktifkan. Hubungi admin.');
      case 'too-many-requests':
        return L10n.t('Terlalu banyak percobaan. Coba lagi beberapa saat.');
      case 'network-request-failed':
        return L10n.t('Tidak ada koneksi internet.');
      case 'operation-not-allowed':
        return L10n.t(
          'Login Email/Password belum diaktifkan di Firebase Console.',
        );
      default:
        return L10n.t('Autentikasi gagal ({code}).', {'code': code});
    }
  }

  String _databaseMessage(String code) {
    switch (code) {
      case 'permission-denied':
        return L10n.t('Akses ditolak oleh Firestore. Periksa Security Rules.');
      case 'unavailable':
        return L10n.t('Server tidak dapat dijangkau. Periksa internet kamu.');
      default:
        return L10n.t('Terjadi kesalahan database ({code}).', {'code': code});
    }
  }
}
