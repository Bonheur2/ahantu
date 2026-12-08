import 'package:ahantu_tracker/api.dart';
import 'package:ahantu_tracker/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeBaseUrl', () {
    test('adds https and strips trailing slashes', () {
      expect(normalizeBaseUrl('my-app.onrender.com/'), 'https://my-app.onrender.com');
      expect(normalizeBaseUrl('  https://x.io///  '), 'https://x.io');
    });

    test('keeps http for local development', () {
      expect(normalizeBaseUrl('http://192.168.1.5:3000'), 'http://192.168.1.5:3000');
    });

    test('empty stays empty', () {
      expect(normalizeBaseUrl('   '), '');
    });
  });

  group('normalizeCode', () {
    test('drops the dash and spaces, upper-cases', () {
      expect(normalizeCode('rc2x-grkh'), 'RC2XGRKH');
      expect(normalizeCode(' ab cd-23 45 '), 'ABCD2345');
    });
  });

  group('timeAgo', () {
    test('formats recent and older times', () {
      expect(timeAgo(null), '-');
      expect(timeAgo(DateTime.now()), 'just now');
      expect(timeAgo(DateTime.now().subtract(const Duration(seconds: 30))), '30s ago');
      expect(timeAgo(DateTime.now().subtract(const Duration(minutes: 5))), '5 min ago');
      expect(timeAgo(DateTime.now().subtract(const Duration(hours: 3))), '3 hr ago');
    });
  });
}
