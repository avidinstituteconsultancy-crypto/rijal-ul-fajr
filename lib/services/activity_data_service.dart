import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ActivityDataService {
  ActivityDataService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const Map<String, int> prayerPoints = {
    'FAJR': 30,
    'ZUHR': 20,
    'ASR': 10,
    'MAGHRIB': 10,
    'ISHA': 30,
  };

  DocumentReference<Map<String, dynamic>> profileRef(String code) {
    final user = _auth.currentUser;

    if (user == null || user.isAnonymous) {
      throw StateError('Please sign in with your Google account.');
    }

    if (!RegExp(r'^[0-9]{8}$').hasMatch(code)) {
      throw ArgumentError('Invalid Companion ID.');
    }

    return _firestore
        .collection('user_accounts')
        .doc(user.uid)
        .collection('profiles')
        .doc(code);
  }

  String dateKey(DateTime date) {
    final d = date.toLocal();

    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  int number(dynamic value, [int fallback = 0]) {
    return value is num ? value.toInt() : fallback;
  }

  // ============================================================
  // PROGRESS ANALYTICS
  // ============================================================

  Future<ProgressSnapshot> loadProgress({
    required String profileCode,
    required ProgressPeriod period,
  }) async {
    final profile = profileRef(profileCode);
    final today = DateTime.now();

    final start = switch (period) {
      ProgressPeriod.daily => today,
      ProgressPeriod.weekly => today.subtract(const Duration(days: 6)),
      ProgressPeriod.monthly => DateTime(today.year, today.month, 1),
      ProgressPeriod.yearly => DateTime(today.year, 1, 1),
    };

    final startKey = dateKey(start);
    final endKey = dateKey(today);

    final allDailyFuture = profile.collection('daily_progress').get();

    final dailyFuture = profile
        .collection('daily_progress')
        .where('localDate', isGreaterThanOrEqualTo: startKey)
        .where('localDate', isLessThanOrEqualTo: endKey)
        .get();

    final attendanceFuture = profile
        .collection('attendance')
        .where('localDate', isGreaterThanOrEqualTo: startKey)
        .where('localDate', isLessThanOrEqualTo: endKey)
        .get();

    final ramadanFuture = profile.collection('ramadan_attendance').get();

    final profileFuture = profile.get();

    final results = await Future.wait<Object>([
      allDailyFuture,
      dailyFuture,
      attendanceFuture,
      ramadanFuture,
      profileFuture,
    ]);

    final allDaily = results[0] as QuerySnapshot<Map<String, dynamic>>;
    final daily = results[1] as QuerySnapshot<Map<String, dynamic>>;
    final attendance = results[2] as QuerySnapshot<Map<String, dynamic>>;
    final ramadan = results[3] as QuerySnapshot<Map<String, dynamic>>;
    final profileDocument =
        results[4] as DocumentSnapshot<Map<String, dynamic>>;

    final completed = attendance.docs
        .where((doc) => doc.data()['completed'] == true)
        .toList();

    final counts = <String, int>{};
    final prayerScore = <String, int>{};

    for (final prayer in prayerPoints.keys) {
      final matching = completed.where(
        (doc) => doc.data()['prayerType'] == prayer,
      );

      counts[prayer] = matching.length;

      prayerScore[prayer] = matching.isEmpty ? 0 : prayerPoints[prayer]!;
    }

    final dailyMap = <String, int>{};

    for (final doc in daily.docs) {
      final data = doc.data();
      final key = data['localDate']?.toString() ?? doc.id;

      dailyMap[key] = number(data['totalScore']).clamp(0, 100).toInt();
    }

    final dayCount = switch (period) {
      ProgressPeriod.daily => 1,
      ProgressPeriod.weekly => 7,
      ProgressPeriod.monthly => today.day,
      ProgressPeriod.yearly =>
        today.difference(DateTime(today.year, 1, 1)).inDays + 1,
    };

    final totalPoints = completed.fold<int>(0, (runningTotal, doc) {
      final type = doc.data()['prayerType']?.toString() ?? '';
      return runningTotal + (prayerPoints[type] ?? 0);
    });

    final scoreTotal = dailyMap.values.fold<int>(
      0,
      (runningTotal, score) => runningTotal + score,
    );

    final allDailyRecords = allDaily.docs;

    final completedPrayersAllTime = allDailyRecords.fold<int>(
      0,
      (runningTotal, doc) =>
          runningTotal + number(doc.data()['completedCount']),
    );

    final allTimeScore = allDailyRecords.fold<int>(
      0,
      (runningTotal, doc) => runningTotal + number(doc.data()['totalScore']),
    );

    final recordedDates = allDailyRecords
        .map(
          (doc) => DateTime.tryParse(doc.data()['localDate']?.toString() ?? ''),
        )
        .whereType<DateTime>()
        .toList();

    final createdAt = profileDocument.data()?['createdAt'];

    final createdDate = createdAt is num
        ? DateTime.fromMillisecondsSinceEpoch(createdAt.toInt()).toLocal()
        : null;

    DateTime? firstDate;

    if (recordedDates.isNotEmpty) {
      recordedDates.sort();
      firstDate = recordedDates.first;
    }

    if (createdDate != null &&
        (firstDate == null || createdDate.isBefore(firstDate))) {
      firstDate = createdDate;
    }

    firstDate ??= today;

    final allTimeDays = math
        .max(today.difference(firstDate).inDays + 1, allDailyRecords.length)
        .toInt();

    final rozaDates = <String>{};
    final taraveehDates = <String>{};

    for (final doc in ramadan.docs) {
      final data = doc.data();

      if (data['completed'] != true) continue;

      final date = data['localDate']?.toString() ?? '';
      final type = data['activityType']?.toString();

      if (type == 'ROZA') {
        rozaDates.add(date);
      }

      if (type == 'TARAWEEH') {
        taraveehDates.add(date);
      }
    }

    final chartBars = _createBars(
      period: period,
      today: today,
      dailyScores: dailyMap,
      prayerScores: prayerScore,
    );

    return ProgressSnapshot(
      totalCompletedPrayers: completed.length,
      totalEarnedPoints: totalPoints,
      averageDailyScore: dayCount == 0 ? 0 : (scoreTotal / dayCount).floor(),
      fullyCompletedDays: dailyMap.values.where((score) => score >= 100).length,
      trackedDays: dailyMap.values.where((score) => score > 0).length,
      periodDays: dayCount,
      allTimeScore: allTimeScore,
      allTimeCompletedPrayers: completedPrayersAllTime,
      allTimeDays: allTimeDays,
      prayerCounts: counts,
      chartBars: chartBars,
      rozaDays: rozaDates.length,
      taraveehNights: taraveehDates.length,
    );
  }

  List<ProgressBar> _createBars({
    required ProgressPeriod period,
    required DateTime today,
    required Map<String, int> dailyScores,
    required Map<String, int> prayerScores,
  }) {
    final bars = <ProgressBar>[];

    if (period == ProgressPeriod.daily) {
      for (final entry in prayerPoints.entries) {
        bars.add(
          ProgressBar(
            label: entry.key.substring(0, 3),
            score: prayerScores[entry.key] ?? 0,
          ),
        );
      }
    } else if (period == ProgressPeriod.weekly) {
      final start = today.subtract(const Duration(days: 6));

      const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

      for (int i = 0; i < 7; i++) {
        final date = start.add(Duration(days: i));

        bars.add(
          ProgressBar(
            label: labels[date.weekday - 1],
            score: dailyScores[dateKey(date)] ?? 0,
          ),
        );
      }
    } else if (period == ProgressPeriod.monthly) {
      for (int startDay = 1; startDay <= today.day; startDay += 5) {
        final endDay = math.min(startDay + 4, today.day).toInt();

        final scores = <int>[];

        for (int day = startDay; day <= endDay; day++) {
          final date = DateTime(today.year, today.month, day);

          scores.add(dailyScores[dateKey(date)] ?? 0);
        }

        final average = scores.isEmpty
            ? 0
            : (scores.reduce((a, b) => a + b) / scores.length).floor();

        bars.add(ProgressBar(label: '$startDay-$endDay', score: average));
      }
    } else {
      const labels = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];

      for (int month = 1; month <= today.month; month++) {
        final monthDays = month == today.month
            ? today.day
            : DateTime(today.year, month + 1, 0).day;

        int total = 0;

        for (int day = 1; day <= monthDays; day++) {
          final date = DateTime(today.year, month, day);

          total += dailyScores[dateKey(date)] ?? 0;
        }

        bars.add(
          ProgressBar(
            label: labels[month - 1],
            score: monthDays == 0 ? 0 : (total / monthDays).floor(),
          ),
        );
      }
    }

    return bars;
  }

  // ============================================================
  // MONTHLY CALENDAR
  // ============================================================

  Future<CalendarMonthSnapshot> loadCalendarMonth({
    required String profileCode,
    required DateTime month,
  }) async {
    final profile = profileRef(profileCode);

    final first = DateTime(month.year, month.month, 1);

    final last = DateTime(month.year, month.month + 1, 0);

    final startKey = dateKey(first);
    final endKey = dateKey(last);

    final dailyFuture = profile
        .collection('daily_progress')
        .where('localDate', isGreaterThanOrEqualTo: startKey)
        .where('localDate', isLessThanOrEqualTo: endKey)
        .get();

    final attendanceFuture = profile
        .collection('attendance')
        .where('localDate', isGreaterThanOrEqualTo: startKey)
        .where('localDate', isLessThanOrEqualTo: endKey)
        .get();

    final ramadanFuture = profile
        .collection('ramadan_attendance')
        .where('localDate', isGreaterThanOrEqualTo: startKey)
        .where('localDate', isLessThanOrEqualTo: endKey)
        .get();

    final results = await Future.wait<Object>([
      dailyFuture,
      attendanceFuture,
      ramadanFuture,
    ]);

    final daily = results[0] as QuerySnapshot<Map<String, dynamic>>;
    final attendance = results[1] as QuerySnapshot<Map<String, dynamic>>;
    final ramadan = results[2] as QuerySnapshot<Map<String, dynamic>>;

    final days = <String, CalendarDaySummary>{};

    CalendarDaySummary getDay(String key) {
      return days.putIfAbsent(key, () => CalendarDaySummary());
    }

    for (final doc in daily.docs) {
      final data = doc.data();
      final key = data['localDate']?.toString() ?? doc.id;

      getDay(key)
        ..score = number(data['totalScore']).clamp(0, 100).toInt()
        ..completedCount = number(data['completedCount']);
    }

    for (final doc in attendance.docs) {
      final data = doc.data();

      if (data['completed'] != true) continue;

      final key = data['localDate']?.toString() ?? '';
      final prayer = data['prayerType']?.toString() ?? '';

      getDay(key).prayers[prayer] = true;
    }

    for (final doc in ramadan.docs) {
      final data = doc.data();

      if (data['completed'] != true) continue;

      final key = data['localDate']?.toString() ?? '';
      final type = data['activityType']?.toString() ?? '';

      if (type == 'ROZA') {
        getDay(key).roza = true;
      }

      if (type == 'TARAWEEH') {
        getDay(key).taraveeh = true;
      }
    }

    return CalendarMonthSnapshot(month: first, days: days);
  }

  // ============================================================
  // RAMADAN
  // ============================================================

  Future<RamadanSnapshot> loadRamadan({required String profileCode}) async {
    final profile = profileRef(profileCode);

    final profileData = (await profile.get()).data() ?? {};
    final rawSettings = profileData['settings'];

    final settings = rawSettings is Map
        ? Map<String, dynamic>.from(rawSettings)
        : <String, dynamic>{};

    final country = (settings['countryCode']?.toString() ?? 'PK').toUpperCase();

    final calendarDocuments = await profile
        .collection('ramadan_calendar_settings')
        .get();

    final candidates = <Map<String, dynamic>>[];

    for (final doc in calendarDocuments.docs) {
      final data = doc.data();

      if (data['countryCode']?.toString().toUpperCase() != country) {
        continue;
      }

      final startDate = DateTime.tryParse(data['startDate']?.toString() ?? '');

      if (startDate == null) continue;

      candidates.add({
        'date': startDate,
        'days': number(data['daysInRamadan'], 30).clamp(29, 30).toInt(),
        'year': number(data['gregorianYear'], startDate.year),
        'updatedAt': number(data['updatedAt']),
      });
    }

    candidates.sort((a, b) {
      final today = DateTime.now();

      final aDate = a['date'] as DateTime;
      final bDate = b['date'] as DateTime;

      final aDistance = aDate.difference(today).inDays.abs();
      final bDistance = bDate.difference(today).inDays.abs();

      return aDistance.compareTo(bDistance);
    });

    final saved = candidates.isEmpty ? null : candidates.first;

    final attendance = await profile.collection('ramadan_attendance').get();

    final attendanceMap = <String, bool>{};

    for (final doc in attendance.docs) {
      final data = doc.data();

      final date = data['localDate']?.toString() ?? '';
      final type = data['activityType']?.toString() ?? '';

      if (type != 'ROZA' && type != 'TARAWEEH') {
        continue;
      }

      attendanceMap['${date}_$type'] = data['completed'] == true;
    }

    final DateTime? savedStartDate = saved == null
        ? null
        : saved['date'] as DateTime;

    final int savedDays = saved == null ? 30 : saved['days'] as int;

    return RamadanSnapshot(
      countryCode: country,
      startDate: savedStartDate,
      days: savedDays,
      attendance: attendanceMap,
    );
  }

  // ============================================================
  // SAVE RAMADAN SETTINGS
  // ============================================================

  Future<void> saveRamadanCalendar({
    required String profileCode,
    required String countryCode,
    required DateTime startDate,
    required int days,
  }) async {
    if (days != 29 && days != 30) {
      throw ArgumentError('Ramadan must contain 29 or 30 days.');
    }

    final country = countryCode.toUpperCase();

    if (!RegExp(r'^[A-Z]{2}$').hasMatch(country)) {
      throw ArgumentError('Invalid country code.');
    }

    final year = startDate.year;
    final id = '${year}_$country';

    await profileRef(profileCode)
        .collection('ramadan_calendar_settings')
        .doc(id)
        .set({
          'gregorianYear': year,
          'countryCode': country,
          'startDate': dateKey(startDate),
          'daysInRamadan': days,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        }, SetOptions(merge: true));
  }

  // ============================================================
  // RAMADAN ATTENDANCE
  // ============================================================

  Future<void> setRamadanAttendance({
    required String profileCode,
    required DateTime date,
    required String activityType,
    required bool completed,
    required DateTime ramadanStart,
    required int days,
  }) async {
    if (activityType != 'ROZA' && activityType != 'TARAWEEH') {
      throw ArgumentError('Invalid Ramadan activity.');
    }

    if (days != 29 && days != 30) {
      throw ArgumentError('Invalid Ramadan length.');
    }

    final day = DateTime(date.year, date.month, date.day);

    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);

    final first = DateTime(
      ramadanStart.year,
      ramadanStart.month,
      ramadanStart.day,
    );

    final last = first.add(Duration(days: days - 1));

    if (day.isBefore(first) || day.isAfter(last) || day.isAfter(today)) {
      throw StateError('Future or outside-Ramadan dates cannot be marked.');
    }

    final key = dateKey(day);
    final id = '${key}_$activityType';

    await profileRef(profileCode).collection('ramadan_attendance').doc(id).set({
      'localDate': key,
      'activityType': activityType,
      'completed': completed,
      'markedAt': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));
  }
}

// ============================================================
// DATA MODELS
// ============================================================

enum ProgressPeriod { daily, weekly, monthly, yearly }

class ProgressBar {
  final String label;
  final int score;

  const ProgressBar({required this.label, required this.score});
}

class ProgressSnapshot {
  final int totalCompletedPrayers;
  final int totalEarnedPoints;
  final int averageDailyScore;
  final int fullyCompletedDays;
  final int trackedDays;
  final int periodDays;
  final int allTimeScore;
  final int allTimeCompletedPrayers;
  final int allTimeDays;
  final Map<String, int> prayerCounts;
  final List<ProgressBar> chartBars;
  final int rozaDays;
  final int taraveehNights;

  const ProgressSnapshot({
    required this.totalCompletedPrayers,
    required this.totalEarnedPoints,
    required this.averageDailyScore,
    required this.fullyCompletedDays,
    required this.trackedDays,
    required this.periodDays,
    required this.allTimeScore,
    required this.allTimeCompletedPrayers,
    required this.allTimeDays,
    required this.prayerCounts,
    required this.chartBars,
    required this.rozaDays,
    required this.taraveehNights,
  });
}

class CalendarDaySummary {
  int score = 0;
  int completedCount = 0;
  bool roza = false;
  bool taraveeh = false;

  final Map<String, bool> prayers = {};
}

class CalendarMonthSnapshot {
  final DateTime month;
  final Map<String, CalendarDaySummary> days;

  const CalendarMonthSnapshot({required this.month, required this.days});
}

class RamadanSnapshot {
  final String countryCode;
  final DateTime? startDate;
  final int days;
  final Map<String, bool> attendance;

  const RamadanSnapshot({
    required this.countryCode,
    required this.startDate,
    required this.days,
    required this.attendance,
  });
}
