import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import 'ar_view_mode.dart';

bool get isArPlatformSupported => false;

Future<String?> launchSceneViewer({
  required String modelUrl,
  required String title,
}) async => L10n.t('AR hanya tersedia di aplikasi Android.');

class ArViewerScreen extends StatelessWidget {
  const ArViewerScreen({super.key, this.itemId, required this.mode});

  final String? itemId;
  final ArViewMode mode;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(mode.title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            context.tr('Fitur ini hanya tersedia di aplikasi Android.'),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
