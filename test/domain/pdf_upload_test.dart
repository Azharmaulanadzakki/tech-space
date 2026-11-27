import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:smk_tkj_lms/core/config/supabase_config.dart';
import 'package:smk_tkj_lms/core/errors/failures.dart';
import 'package:smk_tkj_lms/core/utils/pdf_links.dart';
import 'package:smk_tkj_lms/domain/entities/ar_asset_kind.dart';
import 'package:smk_tkj_lms/domain/repositories/ar_storage_repository.dart';
import 'package:smk_tkj_lms/domain/usecases/ar/ar_upload_usecase.dart';

class FakeStorage implements ArStorageRepository {
  String? path;
  String? contentType;
  int uploads = 0;

  @override
  Future<String> upload({
    required Uint8List bytes,
    required String objectPath,
    required String contentType,
  }) async {
    uploads++;
    path = objectPath;
    this.contentType = contentType;
    return 'https://contoh.supabase.co/$objectPath';
  }
}

Uint8List pdfBytes([int extra = 20]) => Uint8List.fromList([
  0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34, // %PDF-1.4
  ...List<int>.filled(extra, 0x20),
]);

void main() {
  late FakeStorage storage;
  late UploadArAssetUseCase upload;

  setUp(() {
    storage = FakeStorage();
    upload = UploadArAssetUseCase(storage);
  });

  group('unggah PDF', () {
    test(
      'PDF valid diunggah ke folder pdfs dengan tipe application/pdf',
      () async {
        final url = await upload(
          bytes: pdfBytes(),
          fileName: 'Modul IoT (1).PDF',
          kind: ArAssetKind.pdf,
        );

        expect(storage.path, startsWith('pdfs/'));
        expect(storage.path, endsWith('_modul-iot-1.pdf'));
        expect(storage.contentType, 'application/pdf');
        expect(url, startsWith('https://contoh.supabase.co/pdfs/'));
      },
    );

    test(
      'ekstensi selain .pdf ditolak sebelum menyentuh penyimpanan',
      () async {
        await expectLater(
          upload(
            bytes: pdfBytes(),
            fileName: 'modul.docx',
            kind: ArAssetKind.pdf,
          ),
          throwsA(isA<Failure>()),
        );
        expect(storage.uploads, 0);
      },
    );

    test('file berekstensi .pdf tetapi isinya bukan PDF ditolak', () async {
      final fake = Uint8List.fromList([
        0x50,
        0x4B,
        0x03,
        0x04,
        0,
        0,
        0,
        0,
        0,
        0,
      ]); // zip
      await expectLater(
        upload(bytes: fake, fileName: 'palsu.pdf', kind: ArAssetKind.pdf),
        throwsA(isA<Failure>()),
      );
      expect(storage.uploads, 0);
    });

    test('lebih dari 10 MB ditolak', () async {
      final big = Uint8List(10 * 1024 * 1024 + 1)
        ..setRange(0, 4, [0x25, 0x50, 0x44, 0x46]);
      await expectLater(
        upload(bytes: big, fileName: 'besar.pdf', kind: ArAssetKind.pdf),
        throwsA(isA<Failure>()),
      );
      expect(storage.uploads, 0);
    });

    test('tepat 10 MB masih diterima', () async {
      final exact = Uint8List(10 * 1024 * 1024)
        ..setRange(0, 5, [0x25, 0x50, 0x44, 0x46, 0x2D]);
      await upload(bytes: exact, fileName: 'pas.pdf', kind: ArAssetKind.pdf);
      expect(storage.uploads, 1);
    });

    test('file kosong ditolak', () async {
      await expectLater(
        upload(
          bytes: Uint8List(0),
          fileName: 'kosong.pdf',
          kind: ArAssetKind.pdf,
        ),
        throwsA(isA<Failure>()),
      );
    });
  });

  test('unggah model GLB tetap berfungsi (tidak ada regresi)', () async {
    final glb = Uint8List.fromList([0x67, 0x6C, 0x54, 0x46, 2, 0, 0, 0, 0, 0]);
    await upload(bytes: glb, fileName: 'a.glb', kind: ArAssetKind.model);
    expect(storage.path, startsWith('models/'));
    expect(storage.contentType, 'model/gltf-binary');
  });

  group('pdf_links', () {
    test('mengenali berkas milik aplikasi dan membersihkan nama', () {
      final own = SupabaseConfig.publicUrl('pdfs/1792637675945_modul-iot.pdf');
      expect(isOwnPdfUrl(own), isTrue);
      expect(pdfFileLabel(own), 'modul-iot.pdf');

      expect(isOwnPdfUrl('https://drive.google.com/file/d/abc/view'), isFalse);
      expect(pdfFileLabel(''), 'file.pdf');
    });
  });
}
