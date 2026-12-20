
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileService {
  ProfileService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final Random _random = Random.secure();

  Future<String> createProfile({
    required String name,
    required int age,
  }) async {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      throw StateError('Please sign in with Google first.');
    }

    final cleanName = name.trim();

    if (cleanName.isEmpty) {
      throw ArgumentError('Please enter a profile name.');
    }

    if (age < 0 || age > 120) {
      throw ArgumentError('Please enter a valid age.');
    }

    final accountRef =
        _firestore.collection('user_accounts').doc(user.uid);

    for (int attempt = 0; attempt < 20; attempt++) {
      final code =
          (10000000 + _random.nextInt(90000000)).toString();

      final profileRef =
          accountRef.collection('profiles').doc(code);

      final publicRef =
          _firestore.collection('public_profiles').doc(code);

      final now = DateTime.now().millisecondsSinceEpoch;

      final settings = <String, dynamic>{
        'countryCode': 'PK',
        'languageCode': 'en',
        'cityName': 'Punjab (Lahore)',
        'latitude': 31.5204,
        'longitude': 74.3587,
        'timeZone': 'Asia/Karachi',
        'calculationMethod': 'KARACHI',
        'asrMethod': 'HANAFI',
        'highLatitudeRule': 'MIDDLE_OF_THE_NIGHT',
        'ishaEndPolicy': 'ISLAMIC_MIDNIGHT',
        'timeFormat24h': false,
        'fajrOffsetMin': 0,
        'sunriseOffsetMin': 0,
        'zuhrOffsetMin': 0,
        'asrOffsetMin': 0,
        'maghribOffsetMin': 0,
        'ishaOffsetMin': 0,
        'sect': 'SUNNI',
        'useManualTimes': false,
        'manualFajrMinutes': 300,
        'manualSunriseMinutes': 375,
        'manualZuhrMinutes': 750,
        'manualAsrMinutes': 975,
        'manualMaghribMinutes': 1125,
        'manualIshaMinutes': 1215,
      };

      final created = await _firestore.runTransaction<bool>(
        (transaction) async {
          final publicSnapshot = await transaction.get(publicRef);
          final privateSnapshot = await transaction.get(profileRef);

          if (publicSnapshot.exists || privateSnapshot.exists) {
            return false;
          }

          // Private family profile: same structure as Android.
          transaction.set(profileRef, {
            'name': cleanName,
            'age': age,
            'createdAt': now,
            'companionCode': code,
            'updatedAt': FieldValue.serverTimestamp(),
            'settings': settings,
          });

          // Public profile: aggregate leaderboard information only.
          transaction.set(publicRef, {
            'ownerUid': user.uid,
            'companionCode': code,
            'displayName': cleanName,
            'allTimeScore': 0,
            'totalCompletedPrayers': 0,
            'trackedDays': 0,
            'todayScore': 0,
            'updatedAt': FieldValue.serverTimestamp(),
          });

          // Save the selected profile for account restoration.
          transaction.set(
            accountRef,
            {
              'schemaVersion': 1,
              'email': user.email ?? '',
              'displayName': user.displayName ?? '',
              'activeProfileCode': code,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );

          return true;
        },
      );

      if (created) return code;
    }

    throw StateError(
      'Could not generate a unique Companion ID. Please try again.',
    );
  }
}
