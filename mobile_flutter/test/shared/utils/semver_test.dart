import 'package:flutter_test/flutter_test.dart';
import 'package:mupy/core/l10n/locale_helper.dart';
import 'package:mupy/shared/utils/semver.dart';

void main() {
  group('compareSemver', () {
    test('compares major, minor, patch, and strips v/build suffixes', () {
      expect(compareSemver('1.0.0', '1.0.0'), 0);
      expect(compareSemver('v1.2.3', '1.2.3+45'), 0);
      expect(compareSemver('1.9.9', '2.0.0'), -1);
      expect(compareSemver('2.0.1', '2.0.0'), 1);
      expect(compareSemver('1.2', '1.2.0'), 0);
      expect(compareSemver('1.10.0', '1.2.0'), 1);
    });
  });

  group('normalizeAuthLocale', () {
    test('normalizes vi* tags to vi and all others to en', () {
      expect(normalizeAuthLocale('vi'), 'vi');
      expect(normalizeAuthLocale('vi-VN'), 'vi');
      expect(normalizeAuthLocale('VI_vn'), 'vi');
      expect(normalizeAuthLocale('en-US'), 'en');
      expect(normalizeAuthLocale('fr'), 'en');
      expect(normalizeAuthLocale(null), 'en');
    });
  });
}
