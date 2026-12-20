
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FamilyProfileRecord {
  final String code;
  final String name;
  final int age;
  final int createdAt;
  final String? imageBase64;

  const FamilyProfileRecord({
    required this.code,
    required this.name,
    required this.age,
    required this.createdAt,
    this.imageBase64,
  });

  factory FamilyProfileRecord.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    return FamilyProfileRecord(
      code: doc.id,
      name: data['name'] as String? ?? 'Family Member',
      age: data['age'] is num
          ? (data['age'] as num).toInt()
          : 0,
      createdAt: data['createdAt'] is num
          ? (data['createdAt'] as num).toInt()
          : 0,
      imageBase64: data['profileImageBase64'] as String?,
    );
  }
}

class FamilyProfileManagementService {
  FamilyProfileManagementService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  User get _user {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      throw StateError('Please sign in with Google.');
    }

    return user;
  }

  DocumentReference<Map<String, dynamic>> get _account =>
      _firestore.collection('user_accounts').doc(_user.uid);

  Stream<List<FamilyProfileRecord>> watchProfiles() {
    return _account.collection('profiles').snapshots().map(
      (snapshot) {
        final profiles = snapshot.docs
            .where((doc) => RegExp(r'^[0-9]{8}$').hasMatch(doc.id))
            .map(FamilyProfileRecord.fromDocument)
            .toList();

        profiles.sort((a, b) => a.name.compareTo(b.name));
        return profiles;
      },
    );
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchAccount() {
    return _account.snapshots();
  }

  Future<void> selectActiveProfile(String code) async {
    if (!RegExp(r'^[0-9]{8}$').hasMatch(code)) {
      throw ArgumentError('Invalid Companion ID.');
    }

    await _account.set(
      {
        'activeProfileCode': code,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> updateProfile({
    required String code,
    required String name,
    required int age,
    Uint8List? imageBytes,
  }) async {
    final cleanName = name.trim();

    if (cleanName.isEmpty || cleanName.length > 60) {
      throw ArgumentError('Please enter a valid name.');
    }

    if (age < 0 || age > 120) {
      throw ArgumentError('Please enter a valid age.');
    }

    if (imageBytes != null && imageBytes.length > 450 * 1024) {
      throw ArgumentError(
        'Photo is too large. Please choose a smaller image.',
      );
    }

    final profileRef = _account.collection('profiles').doc(code);

    final data = <String, dynamic>{
      'name': cleanName,
      'age': age,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (imageBytes != null) {
      data['profileImageBase64'] = base64Encode(imageBytes);
    }

    await profileRef.update(data);

    final publicRef =
        _firestore.collection('public_profiles').doc(code);

    final publicSnapshot = await publicRef.get();

    if (publicSnapshot.exists &&
        publicSnapshot.data()?['ownerUid'] == _user.uid) {
      await publicRef.update({
        'displayName': cleanName,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> deleteProfile(String code) async {
    final profileRef = _account.collection('profiles').doc(code);

    final accountSnapshot = await _account.get();
    final profilesSnapshot = await _account.collection('profiles').get();

    final remainingProfiles = profilesSnapshot.docs
        .where((document) => document.id != code)
        .toList();

    if (!profilesSnapshot.docs.any((document) => document.id == code)) {
      throw StateError('This family profile no longer exists.');
    }

    // Remove all Android-compatible nested records before
    // deleting the parent profile.
    const collections = [
      'attendance',
      'daily_progress',
      'alarms',
      'companions',
      'ramadan_attendance',
      'ramadan_calendar_settings',
    ];

    for (final collectionName in collections) {
      final records = await profileRef.collection(collectionName).get();

      for (var start = 0; start < records.docs.length; start += 400) {
        final batch = _firestore.batch();
        final end = (start + 400).clamp(0, records.docs.length);

        for (final document in records.docs.sublist(start, end)) {
          batch.delete(document.reference);
        }

        await batch.commit();
      }
    }

    // Remove the public leaderboard card only if this account owns it.
    final publicRef =
        _firestore.collection('public_profiles').doc(code);

    final publicSnapshot = await publicRef.get();

    if (publicSnapshot.exists &&
        publicSnapshot.data()?['ownerUid'] == _user.uid) {
      await publicRef.delete();
    }

    await profileRef.delete();

    if (accountSnapshot.data()?['activeProfileCode'] == code) {
      await _account.set(
        {
          'activeProfileCode': remainingProfiles.isEmpty
              ? FieldValue.delete()
              : remainingProfiles.first.id,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }
  }
}
