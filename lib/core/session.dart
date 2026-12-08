import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tunassiakanugrah/core/api.dart';
import 'package:tunassiakanugrah/model/user.dart';

/// Data login yang disimpan di perangkat.
class Session {
  Session._();

  static const _kunci = ['user_data', 'access_token', 'login_timestamp'];

  static Future<User?> user() async {
    final json = (await SharedPreferences.getInstance()).getString('user_data');
    return json == null ? null : User.fromJson(jsonDecode(json));
  }

  static Future<void> save(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_data', jsonEncode(user.toJson()));
    await prefs.setString('access_token', user.accessToken ?? '');
    await prefs.setInt('login_timestamp', DateTime.now().millisecondsSinceEpoch);
  }

  /// Simpan ulang data user (mis. setelah profil berubah) tanpa mengubah token.
  static Future<void> update(Map<String, dynamic> userJson) async {
    final current = await user();
    await (await SharedPreferences.getInstance()).setString(
      'user_data',
      jsonEncode(User.fromJson({...userJson, 'access_token': current?.accessToken}).toJson()),
    );
  }

  /// Hapus data login dari perangkat; pengaturan lain (mis. intro) tetap.
  static Future<void> hapus() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in _kunci) {
      await prefs.remove(k);
    }
  }

  /// Logout: cabut token di server (abaikan bila offline), lalu hapus sesi lokal.
  static Future<void> keluar() async {
    try {
      await Api.post('logout').timeout(const Duration(seconds: 8));
    } catch (_) {}
    await hapus();
  }
}
