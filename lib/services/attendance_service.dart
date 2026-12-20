
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'prayer_service.dart';

class AttendanceUpdateResult {
  final bool completed;
  final int totalScore;
  final int completedCount;

  const AttendanceUpdateResult({
    required this.completed,
    required this.totalScore,
    required this.completedCount,
  });
}

class AttendanceService {
  AttendanceService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DocumentReference<Map<String, dynamic>> _profileReference(
    String profileCode,
  ) {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      throw StateError('Please sign in with Google first.');
    }

    if (!RegExp(r'^[0-9]{8}$').hasMatch(profileCode)) {
      throw ArgumentError('Invalid Companion ID.');
    }

    return _firestore
        .collection('user_accounts')
        .doc(user.uid)
        .collection('profiles')
        .doc(profileCode);
  }

  String _attendanceId(String date, SalahPrayer prayer) =>
      '${date}_${prayer.firestoreName}';

  /// Reads attendance using the same document IDs as Android.
  Future<Set<SalahPrayer>> loadCompleted(
    String profileCode,
    String date,
  ) async {
    final collection =
        _profileReference(profileCode).collection('attendance');

    final results = await Future.wait(
      SalahPrayer.values.map(
        (prayer) => collection.doc(_attendanceId(date, prayer)).get(),
      ),
    );

    final completed = <SalahPrayer>{};

    for (var i = 0; i < results.length; i++) {
      if (results[i].data()?['completed'] == true) {
        completed.add(SalahPrayer.values[i]);
      }
    }

    return completed;
  }

  /// Original attendance windows:
  /// Fajr: Fajr -> Sunrise
  /// Zuhr/Asr: Zuhr -> Maghrib
  /// Maghrib/Isha: Maghrib -> configured Isha cutoff.
  bool canMarkNow(
    SalahPrayer prayer,
    SalahPrayerTimes schedule,
  ) {
    late DateTime start;
    late DateTime end;

    switch (prayer) {
      case SalahPrayer.fajr:
        start = schedule.fajr;
        end = schedule.sunrise;
        break;
      case SalahPrayer.zuhr:
      case SalahPrayer.asr:
        start = schedule.zuhr;
        end = schedule.maghrib;
        break;
      case SalahPrayer.maghrib:
      case SalahPrayer.isha:
        start = schedule.maghrib;
        end = schedule.ishaEnd;
        break;
    }

    return !schedule.now.isBefore(start) &&
        schedule.now.isBefore(end);
  }

  Future<AttendanceUpdateResult> togglePrayer({
    required String profileCode,
    required SalahPrayer prayer,
    required SalahPrayerTimes schedule,
  }) async {
    if (!canMarkNow(prayer, schedule)) {
      throw StateError(
        'This prayer cannot be changed outside its attendance window.',
      );
    }

    final profileRef = _profileReference(profileCode);
    final attendanceRef = profileRef.collection('attendance');
    final dailyRef =
        profileRef.collection('daily_progress').doc(schedule.dateKey);

    return _firestore.runTransaction<AttendanceUpdateResult>(
      (transaction) async {
        // Read all five prayer records before writing.
        final snapshots =
            <SalahPrayer, DocumentSnapshot<Map<String, dynamic>>>{};

        for (final item in SalahPrayer.values) {
          snapshots[item] = await transaction.get(
            attendanceRef.doc(_attendanceId(schedule.dateKey, item)),
          );
        }

        final dailySnapshot = await transaction.get(dailyRef);

        final completed = <SalahPrayer>{};

        for (final item in SalahPrayer.values) {
          if (snapshots[item]?.data()?['completed'] == true) {
            completed.add(item);
          }
        }

        // Toggle the requested prayer.
        final newCompleted = !completed.contains(prayer);

        if (newCompleted) {
          completed.add(prayer);
        } else {
          completed.remove(prayer);
        }

        final score = completed.fold<int>(
          0,
          (total, item) => total + item.points,
        );

        final now = DateTime.now().millisecondsSinceEpoch;

        // Use Android's attendance field names.
        transaction.set(
          attendanceRef.doc(_attendanceId(schedule.dateKey, prayer)),
          {
            'localDate': schedule.dateKey,
            'prayerType': prayer.firestoreName,
            'completed': newCompleted,
            'awardedPoints': newCompleted ? prayer.points : 0,
            'markedAt': now,
          },
          SetOptions(merge: true),
        );

        final oldDaily = dailySnapshot.data() ?? {};

        // Use Android's daily_progress field names.
        transaction.set(
          dailyRef,
          {
            'localDate': schedule.dateKey,
            'completedCount': completed.length,
            'totalScore': score,
            'celebrationShown':
                oldDaily['celebrationShown'] == true,
          },
          SetOptions(merge: true),
        );

        return AttendanceUpdateResult(
          completed: newCompleted,
          totalScore: score,
          completedCount: completed.length,
        );
      },
    );
  }
}
