import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/utils/format.dart';

void main() {
  group('formatDistance', () {
    test('affiche les mètres sous 1000 m', () {
      expect(formatDistance(0), '0 m');
      expect(formatDistance(105), '105 m');
      expect(formatDistance(999), '999 m');
    });

    test('affiche les kilomètres à partir de 1000 m', () {
      expect(formatDistance(1000), '1.0 km');
      expect(formatDistance(1560), '1.6 km');
    });
  });

  group('formatAgo', () {
    final now = DateTime(2026, 12, 24, 12, 0);

    test("affiche l'instant pour une date future ou très récente", () {
      expect(formatAgo(now.add(const Duration(minutes: 1)), now: now), "à l'instant");
      expect(formatAgo(now.subtract(const Duration(seconds: 30)), now: now), "à l'instant");
    });

    test('affiche les minutes, heures, jours, semaines et mois', () {
      expect(formatAgo(now.subtract(const Duration(minutes: 5)), now: now), 'il y a 5 min');
      expect(formatAgo(now.subtract(const Duration(hours: 2)), now: now), 'il y a 2 h');
      expect(formatAgo(now.subtract(const Duration(days: 3)), now: now), 'il y a 3 j');
      expect(formatAgo(now.subtract(const Duration(days: 14)), now: now), 'il y a 2 sem.');
      expect(formatAgo(now.subtract(const Duration(days: 60)), now: now), 'il y a 2 mois');
    });
  });
}
