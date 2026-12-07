/// URL foto laporan. Backend menyimpan foto di disk "public" (mis.
/// `foto_laporan/abc.jpg`) yang diakses lewat `/storage/...`.
String reportPhotoUrl(String photo, String baseUrl) {
  if (photo.isEmpty) return '';
  if (photo.startsWith('http')) return photo;
  final path = photo.replaceFirst(RegExp(r'^/*(storage/)?'), '');
  return '$baseUrl/storage/$path';
}
