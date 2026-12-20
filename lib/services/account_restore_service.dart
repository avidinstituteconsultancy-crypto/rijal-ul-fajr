
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CloudProfileSummary {
  final String companionCode;
  final String name;
  final int age;
  final int createdAt;
  final bool hasSettings;
  final bool hasProfileImage;

  const CloudProfileSummary({
    required this.companionCode,
    required this.name,
    required this.age,
    required this.createdAt,
    required this.hasSettings,
    required this.hasProfileImage,
  });

  factory CloudProfileSummary.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? {};

    final settings = data['settings'];
    final image = data['profileImageBase64'];

    return CloudProfileSummary(
      companionCode: document.id,
      name: data['name'] as String? ?? 'Salah Companion',
      age: data['age'] is num
          ? (data['age'] as num).toInt().clamp(0, 120)
          : 0,
      createdAt: data['createdAt'] is num
          ? (data['createdAt'] as num).toInt()
          : 0,
      hasSettings: settings is Map,
      hasProfileImage: image is String && image.isNotEmpty,
    );
  }
}

class CloudAccountOverview {
  final String uid;
  final String email;
  final String displayName;
  final bool accountDocumentExists;
  final String? activeProfileCode;
  final Map<String, dynamic> preferences;
  final List<CloudProfileSummary> profiles;

  const CloudAccountOverview({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.accountDocumentExists,
    required this.activeProfileCode,
    required this.preferences,
    required this.profiles,
  });

  bool get hasExistingProfiles => profiles.isNotEmpty;

  bool get hasCloudBackup =>
      accountDocumentExists || profiles.isNotEmpty;
}

class AccountRestoreService {
  AccountRestoreService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<CloudAccountOverview> loadAccountOverview() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Please sign in before restoring your account.');
    }

    if (user.isAnonymous) {
      throw StateError(
        'A permanent Google account is required for cloud restoration.',
      );
    }

    final accountReference =
        _firestore.collection('user_accounts').doc(user.uid);

    final accountSnapshot = await accountReference.get();

    final profilesSnapshot =
        await accountReference.collection('profiles').get();

    final profiles = profilesSnapshot.docs
        .where((document) =>
            RegExp(r'^[0-9]{8}$').hasMatch(document.id))
        .map(CloudProfileSummary.fromFirestore)
        .toList();

    profiles.sort((a, b) => a.name.compareTo(b.name));

    final accountData = accountSnapshot.data() ?? {};

    final rawPreferences = accountData['preferences'];

    final preferences = rawPreferences is Map
        ? Map<String, dynamic>.from(rawPreferences)
        : <String, dynamic>{};

    return CloudAccountOverview(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      accountDocumentExists: accountSnapshot.exists,
      activeProfileCode:
          accountData['activeProfileCode'] as String?,
      preferences: preferences,
      profiles: profiles,
    );
  }
}
