import '../../../../core/l10n/l10n.dart';

enum ArViewMode { model3d, marker, selfTest }

extension ArViewModeX on ArViewMode {
  String get title {
    switch (this) {
      case ArViewMode.model3d:
        return L10n.t('Lihat 3D');
      case ArViewMode.marker:
        return L10n.t('AR Marker');
      case ArViewMode.selfTest:
        return L10n.t('Tes Render');
    }
  }

  /// Jalur pustaka yang harus tersedia di aplikasi untuk mode ini.
  List<String> get requiredLibs {
    switch (this) {
      case ArViewMode.model3d:
      case ArViewMode.selfTest:
        return const ['/lib/model-viewer.min.js'];
      case ArViewMode.marker:
        return const ['/lib/aframe.min.js', '/lib/mindar-image-aframe.prod.js'];
    }
  }
}
