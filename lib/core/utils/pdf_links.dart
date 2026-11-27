import '../config/supabase_config.dart';

/// True jika [url] menunjuk ke berkas di bucket penyimpanan aplikasi ini.
bool isOwnPdfUrl(String url) {
  final prefix =
      '${SupabaseConfig.baseUrl}/storage/v1/object/public/${SupabaseConfig.bucket}/';
  return url.trim().startsWith(prefix);
}

/// Nama berkas yang enak dibaca dari sebuah alamat. Awalan waktu dibuang.
String pdfFileLabel(String url) {
  try {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.pathSegments.isEmpty) return 'file.pdf';

    var name = Uri.decodeComponent(uri.pathSegments.last);
    name = name.replaceFirst(RegExp(r'^\d{10,}_'), '');
    return name.isEmpty ? 'file.pdf' : name;
  } catch (_) {
    return 'file.pdf';
  }
}
