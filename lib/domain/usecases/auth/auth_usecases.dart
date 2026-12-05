import 'dart:typed_data';

import '../../../core/errors/failures.dart';
import '../../../core/l10n/l10n.dart';
import '../../entities/user_entity.dart';
import '../../repositories/ar_storage_repository.dart';
import '../../repositories/auth_repository.dart';

class WatchAuthStateUseCase {
  const WatchAuthStateUseCase(this._repository);
  final AuthRepository _repository;

  Stream<UserEntity?> call() => _repository.authStateChanges();
}

class SignInUseCase {
  const SignInUseCase(this._repository);
  final AuthRepository _repository;

  Future<UserEntity> call({required String email, required String password}) =>
      _repository.signIn(email: email, password: password);
}

class RegisterUseCase {
  const RegisterUseCase(this._repository);
  final AuthRepository _repository;

  Future<UserEntity> call({
    required String name,
    required String email,
    required String password,
  }) => _repository.register(name: name, email: email, password: password);
}

class UpdateProfileUseCase {
  const UpdateProfileUseCase(this._repository);
  final AuthRepository _repository;

  Future<UserEntity> call({required String name, String? photoUrl}) async {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) throw Failure(L10n.t('Nama wajib diisi.'));
    if (clean.length > 60) {
      throw Failure(L10n.t('Nama terlalu panjang (maksimal 60 karakter).'));
    }
    return _repository.updateProfile(name: clean, photoUrl: photoUrl);
  }
}

/// Mengunggah foto profil ke penyimpanan yang sama dengan aset AR.
class UploadProfilePhotoUseCase {
  const UploadProfilePhotoUseCase(this._storage);

  final ArStorageRepository _storage;

  static const _maxBytes = 2 * 1024 * 1024;

  Future<String> call({
    required Uint8List bytes,
    required String fileName,
    required String uid,
  }) async {
    final dot = fileName.lastIndexOf('.');
    final ext = dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
    if (!const ['png', 'jpg', 'jpeg', 'webp'].contains(ext)) {
      throw Failure(L10n.t('Foto profil harus berformat PNG, JPG, atau WebP.'));
    }
    if (bytes.isEmpty) throw Failure(L10n.t('File kosong.'));
    if (bytes.length > _maxBytes) {
      throw Failure(
        L10n.t('Ukuran foto {n} MB melebihi batas 2 MB.', {
          'n': (bytes.length / (1024 * 1024)).toStringAsFixed(1),
        }),
      );
    }
    if (!_looksLikeImage(bytes, ext)) {
      throw Failure(L10n.t('Isi file bukan gambar yang valid.'));
    }

    final contentType = ext == 'png'
        ? 'image/png'
        : ext == 'webp'
        ? 'image/webp'
        : 'image/jpeg';
    return _storage.upload(
      bytes: bytes,
      objectPath:
          'images/profiles/${uid}_${DateTime.now().millisecondsSinceEpoch}.$ext',
      contentType: contentType,
    );
  }

  static bool _looksLikeImage(Uint8List b, String ext) {
    if (b.length < 12) return false;
    switch (ext) {
      case 'png':
        return b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47;
      case 'webp':
        return b[0] == 0x52 &&
            b[1] == 0x49 &&
            b[2] == 0x46 &&
            b[3] == 0x46 &&
            b[8] == 0x57 &&
            b[9] == 0x45 &&
            b[10] == 0x42 &&
            b[11] == 0x50;
      default:
        return b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF;
    }
  }
}

class SignOutUseCase {
  const SignOutUseCase(this._repository);
  final AuthRepository _repository;

  Future<void> call() => _repository.signOut();
}

class SendPasswordResetUseCase {
  const SendPasswordResetUseCase(this._repository);
  final AuthRepository _repository;

  Future<void> call(String email) => _repository.sendPasswordReset(email);
}
