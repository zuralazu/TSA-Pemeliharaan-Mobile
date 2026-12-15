/// Email untuk login aplikasi mobile.
String? validasiEmail(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Email tidak boleh kosong';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) return 'Masukkan email yang valid';
  return null;
}

/// Aturan username akun mobile; sama dengan aturan di backend sehingga akun
/// yang dibuat (register atau inspektor) selalu bisa dipakai login.
String? validasiUsername(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Username tidak boleh kosong';
  if (v.length < 3) return 'Username minimal 3 karakter';
  if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v)) {
    return 'Username hanya boleh mengandung huruf, angka, dan underscore';
  }
  return null;
}
