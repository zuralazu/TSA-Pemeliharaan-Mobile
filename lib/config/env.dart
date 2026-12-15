import 'package:flutter_dotenv/flutter_dotenv.dart';

class Env {
  static String get baseUrl => dotenv.env['LOCAL_SERVER']!;

  /// Kunci ganti akun cepat (khusus build debug); lihat lib/dev/ganti_akun_dev.dart.
  static String? get devKunci => dotenv.isInitialized ? dotenv.env['DEV_MASUK_KUNCI'] : null;
}
