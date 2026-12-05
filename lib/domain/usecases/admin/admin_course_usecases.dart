import 'dart:math';
import 'dart:typed_data';

import '../../../core/errors/failures.dart';
import '../../../core/utils/media_links.dart';
import '../../entities/admin_entities.dart';
import '../../entities/course.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/ar_storage_repository.dart';

class GetAdminCoursesUseCase {
  const GetAdminCoursesUseCase(this._admin);

  final AdminRepository _admin;

  Future<List<AdminCourseRow>> call() async {
    final courses = await _admin.getAllCourses();
    final materials = await _admin.getAllMaterials();

    final total = <String, int>{};
    final published = <String, int>{};
    for (final m in materials) {
      total[m.courseId] = (total[m.courseId] ?? 0) + 1;
      if (m.isPublished) {
        published[m.courseId] = (published[m.courseId] ?? 0) + 1;
      }
    }

    return [
      for (final c in courses)
        AdminCourseRow(
          course: c,
          materialCount: total[c.id] ?? 0,
          publishedMaterialCount: published[c.id] ?? 0,
        ),
    ];
  }
}

class GetAdminCourseDetailUseCase {
  const GetAdminCourseDetailUseCase(this._admin);

  final AdminRepository _admin;

  Future<AdminCourseDetail> call(String courseId) async {
    final course = await _admin.getCourse(courseId);
    final materials = await _admin.getMaterials(courseId);
    final tests = await _admin.getTests(courseId);

    final infos = <AdminTestInfo>[];
    for (final t in tests) {
      infos.add(
        AdminTestInfo(
          test: t,
          questionCount: await _admin.countQuestions(t.id),
        ),
      );
    }

    return AdminCourseDetail(
      course: course,
      materials: materials,
      tests: infos,
    );
  }
}

/// Data awal untuk form course: course yang diedit, atau course kosong
/// (urutan otomatis, belum dipublikasikan) jika [courseId] null.
class GetCourseFormUseCase {
  const GetCourseFormUseCase(this._admin);

  final AdminRepository _admin;

  Future<Course> call(String? courseId) async {
    if (courseId != null) return _admin.getCourse(courseId);

    final courses = await _admin.getAllCourses();
    final nextOrder = courses.isEmpty
        ? 1
        : courses.map((c) => c.order).reduce(max) + 1;

    return Course(
      id: '',
      title: '',
      description: '',
      thumbnailUrl: '',
      level: SaveCourseUseCase.levels.first,
      duration: 30,
      order: nextOrder,
      isPublished: false,
    );
  }
}

class SaveCourseUseCase {
  const SaveCourseUseCase(this._admin);

  final AdminRepository _admin;

  static const levels = ['Dasar', 'Menengah', 'Lanjut'];

  Future<String> call(Course course) async {
    final title = course.title.trim();
    if (title.isEmpty) throw const Failure('Judul course wajib diisi.');
    if (course.duration < 1) throw const Failure('Durasi minimal 1 menit.');
    if (course.order < 1) throw const Failure('Urutan minimal 1.');

    final thumb = course.thumbnailUrl.trim();
    if (thumb.isNotEmpty && !isValidHttpUrl(thumb)) {
      throw const Failure(
        'URL thumbnail tidak valid. Gunakan alamat yang diawali https://',
      );
    }

    final objectives = [
      for (final o in course.objectives)
        if (o.trim().isNotEmpty) o.trim(),
    ];

    return _admin.saveCourse(
      Course(
        id: course.id,
        title: title,
        description: course.description.trim(),
        thumbnailUrl: thumb,
        level: levels.contains(course.level) ? course.level : levels.first,
        duration: course.duration,
        order: course.order,
        objectives: objectives,
        hasGame: course.hasGame,
        missionIds: course.hasGame ? course.missionIds : const [],
        weights: course.weights,
        isPublished: course.isPublished,
      ),
    );
  }
}

/// Mengunggah gambar sampul course ke penyimpanan aset.
class UploadCourseCoverUseCase {
  const UploadCourseCoverUseCase(this._storage);

  final ArStorageRepository _storage;

  static const _maxBytes = 3 * 1024 * 1024;

  Future<String> call({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final dot = fileName.lastIndexOf('.');
    final ext = dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
    if (!const ['png', 'jpg', 'jpeg', 'webp'].contains(ext)) {
      throw const Failure('Sampul course harus berformat PNG, JPG, atau WebP.');
    }
    if (bytes.isEmpty) throw const Failure('File kosong.');
    if (bytes.length > _maxBytes) {
      throw Failure(
        'Ukuran sampul ${(bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB '
        'melebihi batas 3 MB.',
      );
    }
    if (!_looksLikeImage(bytes, ext)) {
      throw const Failure('Isi file bukan gambar yang valid.');
    }

    final contentType = ext == 'png'
        ? 'image/png'
        : ext == 'webp'
        ? 'image/webp'
        : 'image/jpeg';
    return _storage.upload(
      bytes: bytes,
      objectPath:
          'images/courses/${DateTime.now().millisecondsSinceEpoch}_cover.$ext',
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

class SetCoursePublishedUseCase {
  const SetCoursePublishedUseCase(this._admin);

  final AdminRepository _admin;

  Future<void> call(String courseId, bool published) =>
      _admin.setCoursePublished(courseId, published);
}

/// Course hanya bisa dihapus jika sudah tidak punya materi dan test.
class DeleteCourseUseCase {
  const DeleteCourseUseCase(this._admin);

  final AdminRepository _admin;

  Future<void> call(String courseId) async {
    final materials = await _admin.getMaterials(courseId);
    if (materials.isNotEmpty) {
      throw Failure(
        'Course masih punya ${materials.length} materi. '
        'Hapus materinya dulu, atau sembunyikan course saja.',
      );
    }

    final tests = await _admin.getTests(courseId);
    if (tests.isNotEmpty) {
      throw Failure(
        'Course masih punya ${tests.length} test. '
        'Hapus testnya dulu, atau sembunyikan course saja.',
      );
    }

    await _admin.deleteCourse(courseId);
  }
}
