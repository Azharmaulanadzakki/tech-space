import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/l10n/l10n.dart';

class PdfMaterialView extends StatelessWidget {
  const PdfMaterialView({super.key, required this.url});

  final String url;

  Future<void> _openPdf(BuildContext context) async {
    final uri = Uri.tryParse(url.trim());

    if (uri == null ||
        !uri.hasScheme ||
        !{'http', 'https'}.contains(uri.scheme)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('URL PDF tidak valid.'))),
      );
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.platformDefault,
        webOnlyWindowName: '_blank',
      );

      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr('PDF gagal dibuka. Periksa URL atau akses file.'),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('Gagal membuka PDF: {e}', {'e': e})),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (url.trim().isEmpty) {
      return Center(child: Text(context.tr('URL PDF belum tersedia.')));
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.picture_as_pdf, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              context.tr('Materi PDF'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('Buka dokumen untuk membaca materi.'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _openPdf(context),
              icon: const Icon(Icons.open_in_new),
              label: Text(context.tr('Buka PDF')),
            ),
          ],
        ),
      ),
    );
  }
}
