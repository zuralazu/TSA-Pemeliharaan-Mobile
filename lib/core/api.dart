import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tunassiakanugrah/config/env.dart';

/// Galat dari backend, dengan pesan yang siap ditampilkan ke pengguna.
class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  bool get unauthenticated => statusCode == 401;

  @override
  String toString() => message;
}

/// Klien HTTP bersama: menambahkan base URL, token login, dan mengubah
/// respons gagal menjadi [ApiException].
class Api {
  Api._();

  static Future<Map<String, String>> _headers({bool json = true}) async {
    final token = (await SharedPreferences.getInstance()).getString('access_token');
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      // Kunci ganti akun cepat; hanya dikirim build debug.
      if (kDebugMode && (Env.devKunci?.isNotEmpty ?? false)) 'X-Dev-Kunci': Env.devKunci!,
    };
  }

  static Uri _uri(String path) => Uri.parse('${Env.baseUrl}/api/$path');

  static Future<Map<String, dynamic>> get(String path) async =>
      _decode(await http.get(_uri(path), headers: await _headers()));

  static Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) async =>
      _decode(await http.post(_uri(path), headers: await _headers(), body: jsonEncode(body ?? {})));

  static Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) async =>
      _decode(await http.put(_uri(path), headers: await _headers(), body: jsonEncode(body)));

  static Future<Map<String, dynamic>> delete(String path) async =>
      _decode(await http.delete(_uri(path), headers: await _headers()));

  /// POST multipart; [files] memetakan nama field ke path file lokal.
  static Future<Map<String, dynamic>> multipart(
    String path, {
    Map<String, String> fields = const {},
    Map<String, String> files = const {},
  }) async {
    final request = http.MultipartRequest('POST', _uri(path))
      ..headers.addAll(await _headers(json: false))
      ..fields.addAll(fields);
    for (final file in files.entries) {
      request.files.add(await http.MultipartFile.fromPath(file.key, file.value));
    }
    return _decode(await http.Response.fromStream(await request.send()));
  }

  static Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      body = decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    } catch (_) {
      body = {};
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return body;

    final errors = body['errors'];
    final message = errors is Map && errors.isNotEmpty
        ? (errors.values.first as List).first.toString()
        : (body['message']?.toString() ?? 'Terjadi kesalahan (${response.statusCode}).');
    throw ApiException(response.statusCode, message);
  }
}
