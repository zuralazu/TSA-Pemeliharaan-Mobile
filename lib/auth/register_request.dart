import 'package:http/http.dart' as http;

/// Registrasi perusahaan baru (akun supervisor umum) ke `POST /api/register`.
Future<http.MultipartRequest> buildCompanyRegistrationRequest({
  required Uri uri,
  required String username,
  required String email,
  required String password,
  required String passwordConfirmation,
  required String companyName,
  required String companyPhone,
  required String companyAddress,
  required String contactName,
  required String logoPath,
}) async {
  final request = http.MultipartRequest('POST', uri)
    ..headers['Accept'] = 'application/json'
    ..fields.addAll({
      'username': username,
      'email': email,
      'password': password,
      'password_confirmation': passwordConfirmation,
      'nama_instansi': companyName,
      'no_hp': companyPhone,
      'lokasi_instansi': companyAddress,
      'nama_kontak': contactName,
    })
    ..files.add(await http.MultipartFile.fromPath('foto_instansi', logoPath));

  return request;
}
