import '../l10n/l10n.dart';

class Validators {
  Validators._();

  static String? requiredField(String? value, {String field = 'Kolom'}) {
    if (value == null || value.trim().isEmpty) {
      return L10n.t('{field} wajib diisi', {'field': L10n.t(field)});
    }
    return null;
  }

  static String? email(String? value) {
    final required = requiredField(value, field: 'Email');
    if (required != null) return required;
    final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim());
    return valid ? null : L10n.t('Format email tidak valid');
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return L10n.t('Password wajib diisi');
    if (value.length < 6) return L10n.t('Password minimal 6 karakter');
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) {
      return L10n.t('Konfirmasi password wajib diisi');
    }
    if (value != original) return L10n.t('Password tidak sama');
    return null;
  }
}