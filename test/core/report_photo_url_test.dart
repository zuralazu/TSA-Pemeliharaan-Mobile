import 'package:flutter_test/flutter_test.dart';
import 'package:tunassiakanugrah/core/utils/report_photo_url.dart';

void main() {
  group('reportPhotoUrl', () {
    test('keeps empty and absolute photo values unchanged', () {
      expect(reportPhotoUrl('', 'https://api.example.test'), '');
      expect(
        reportPhotoUrl(
          'https://cdn.example.test/report.jpg',
          'https://api.example.test',
        ),
        'https://cdn.example.test/report.jpg',
      );
    });

    test('serves relative paths from the backend public storage', () {
      expect(
        reportPhotoUrl('foto_laporan/report.jpg', 'https://api.example.test'),
        'https://api.example.test/storage/foto_laporan/report.jpg',
      );
      expect(
        reportPhotoUrl('/storage/foto_laporan/report.jpg', 'https://api.example.test'),
        'https://api.example.test/storage/foto_laporan/report.jpg',
      );
    });
  });
}
