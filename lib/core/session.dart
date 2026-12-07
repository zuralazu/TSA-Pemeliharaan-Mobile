import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tunassiakanugrah/model/user.dart';

/// Data login yang disimpan di perangkat.
class Session {
  Session._();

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
}
