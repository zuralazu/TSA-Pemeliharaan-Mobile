// lib/model/user.dart

/// Identitas perusahaan pelanggan (milik akun supervisor umum).
class Perusahaan {
  final String? namaInstansi;
  final String? lokasiInstansi;
  final String? namaKontak;
  final String? noHp;
  final String? fotoUrl;

  const Perusahaan({this.namaInstansi, this.lokasiInstansi, this.namaKontak, this.noHp, this.fotoUrl});

  factory Perusahaan.fromJson(Map<String, dynamic> json) => Perusahaan(
        namaInstansi: json['nama_instansi'],
        lokasiInstansi: json['lokasi_instansi'],
        namaKontak: json['nama_kontak'],
        noHp: json['no_hp'],
        fotoUrl: json['foto_instansi_url'],
      );

  Map<String, dynamic> toJson() => {
        'nama_instansi': namaInstansi,
        'lokasi_instansi': lokasiInstansi,
        'nama_kontak': namaKontak,
        'no_hp': noHp,
        'foto_instansi_url': fotoUrl,
      };
}

class User {
  static const supervisorUmum = 'supervisor_umum';
  static const inspektor = 'inspektor';

  final int id;
  final String username;
  final String email;
  final String role;
  final String? noHp;
  final String? accessToken;

  /// Perusahaan pemilik akun; null untuk inspektor internal PT TSA.
  final Perusahaan? perusahaan;

  User({
    required this.id,
    required this.username,
    required this.email,
    required this.role,
    this.noHp,
    this.accessToken,
    this.perusahaan,
  });

  bool get isSupervisorUmum => role == supervisorUmum;

  String get roleLabel => isSupervisorUmum ? 'Supervisor Umum' : 'Inspektor';

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: int.parse(json['id'].toString()),
      username: json['username'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      noHp: json['no_hp'],
      accessToken: json['access_token'] as String?,
      perusahaan: json['perusahaan'] is Map<String, dynamic> ? Perusahaan.fromJson(json['perusahaan']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'role': role,
      'no_hp': noHp,
      'access_token': accessToken,
      'perusahaan': perusahaan?.toJson(),
    };
  }
}
