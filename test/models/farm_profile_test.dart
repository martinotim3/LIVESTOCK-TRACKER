import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/models/farm_profile.dart';

void main() {
  group('FarmProfile', () {
    final createdAt = DateTime(2026, 6, 26, 10, 0, 0);

    final profile = FarmProfile(
      uid: 'uid-123',
      farmName: 'Green Acres',
      animalType: 'Goats',
      createdAt: createdAt,
    );

    test('toMap includes all fields', () {
      final map = profile.toMap();
      expect(map['farmName'], 'Green Acres');
      expect(map['animalType'], 'Goats');
      expect(map['createdAt'], createdAt.toIso8601String());
    });

    test('fromMap roundtrip preserves all fields', () {
      final map = profile.toMap();
      final restored = FarmProfile.fromMap('uid-123', map);
      expect(restored.uid, 'uid-123');
      expect(restored.farmName, 'Green Acres');
      expect(restored.animalType, 'Goats');
      expect(restored.createdAt, createdAt);
    });

    test('uid not included in toMap (stored as doc ID)', () {
      final map = profile.toMap();
      expect(map.containsKey('uid'), isFalse);
    });
  });
}
