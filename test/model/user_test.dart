import 'package:flutter_test/flutter_test.dart';
import 'package:tunassiakanugrah/model/user.dart';

void main() {
  test('parses the login payload with company identity and round-trips it', () {
    final user = User.fromJson({
      'id': 7,
      'username': 'su-acme',
      'email': 'su@acme.test',
      'role': 'supervisor_umum',
      'access_token': 'token',
      'perusahaan': {
        'nama_instansi': 'PT Acme',
        'lokasi_instansi': 'Bandung',
        'nama_kontak': 'Ayu',
        'no_hp': '0812',
        'foto_instansi_url': 'https://api.test/storage/foto_instansi/a.png',
      },
    });

    expect(user.isSupervisorUmum, isTrue);
    expect(user.roleLabel, 'Supervisor Umum');
    expect(user.perusahaan?.namaInstansi, 'PT Acme');

    final copy = User.fromJson(user.toJson());
    expect(copy.accessToken, 'token');
    expect(copy.perusahaan?.fotoUrl, 'https://api.test/storage/foto_instansi/a.png');
  });

  test('internal TSA inspektor has no company', () {
    final user = User.fromJson({'id': '220401', 'username': 'inspektor', 'email': 'i@tsa.test', 'role': 'inspektor'});

    expect(user.id, 220401);
    expect(user.isSupervisorUmum, isFalse);
    expect(user.perusahaan, isNull);
  });
}
