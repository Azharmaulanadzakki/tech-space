enum ArAssetKind { model, marker, image, pdf }

extension ArAssetKindX on ArAssetKind {
  String get label => switch (this) {
    ArAssetKind.model => 'model 3D (.glb)',
    ArAssetKind.marker => 'marker (.mind)',
    ArAssetKind.image => 'gambar marker',
    ArAssetKind.pdf => 'dokumen PDF',
  };

  String get folder => switch (this) {
    ArAssetKind.model => 'models',
    ArAssetKind.marker => 'markers',
    ArAssetKind.image => 'images',
    ArAssetKind.pdf => 'pdfs',
  };

  List<String> get extensions => switch (this) {
    ArAssetKind.model => const ['glb'],
    ArAssetKind.marker => const ['mind'],
    ArAssetKind.image => const ['png', 'jpg', 'jpeg', 'webp'],
    ArAssetKind.pdf => const ['pdf'],
  };

  int get maxBytes => switch (this) {
    ArAssetKind.model => 30 * 1024 * 1024,
    ArAssetKind.marker => 10 * 1024 * 1024,
    ArAssetKind.image => 5 * 1024 * 1024,
    ArAssetKind.pdf => 10 * 1024 * 1024,
  };

  String contentTypeFor(String ext) {
    switch (ext) {
      case 'glb':
        return 'model/gltf-binary';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      default:
        return 'application/octet-stream';
    }
  }
}
