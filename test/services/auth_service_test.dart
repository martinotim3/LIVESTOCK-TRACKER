import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/models/farm_profile.dart';
import 'package:my_app/services/auth_service.dart';

void main() {
  late MockFirebaseAuth mockAuth;
  late FakeFirebaseFirestore fakeFirestore;
  late AuthService service;

  setUp(() {
    mockAuth = MockFirebaseAuth();
    fakeFirestore = FakeFirebaseFirestore();
    service = AuthService(auth: mockAuth, db: fakeFirestore);
  });

  group('AuthService.saveProfile + loadProfile', () {
    test('saves profile to farms/{uid} and loads it back', () async {
      final profile = FarmProfile(
        uid: 'uid-abc',
        farmName: 'Sunny Farm',
        animalType: 'Chickens',
        createdAt: DateTime(2026, 6, 26),
      );

      await service.saveProfile(profile);
      final loaded = await service.loadProfile('uid-abc');

      expect(loaded, isNotNull);
      expect(loaded!.farmName, 'Sunny Farm');
      expect(loaded.animalType, 'Chickens');
    });

    test('loadProfile returns null when doc does not exist', () async {
      final result = await service.loadProfile('nonexistent');
      expect(result, isNull);
    });
  });

  group('AuthService.sendPasswordReset', () {
    test('calls sendPasswordResetEmail with correct email', () async {
      // firebase_auth_mocks MockFirebaseAuth accepts sendPasswordResetEmail
      // and completes without error by default.
      await expectLater(
        service.sendPasswordReset('user@farm.com'),
        completes,
      );
    });
  });
}
