
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'activity_screens.dart';
import 'quran_reader_screen.dart';

import '../services/prayer_service.dart';
import '../services/attendance_service.dart';

class SalahDashboardScreen extends StatefulWidget {
  final String profileCode;
  final String profileName;

  const SalahDashboardScreen({
    super.key,
    required this.profileCode,
    required this.profileName,
  });

  @override
  State<SalahDashboardScreen> createState() =>
      _SalahDashboardScreenState();
}

class _DashboardData {
  final SalahPrayerTimes schedule;
  final Set<SalahPrayer> completed;
  final String cityName;

  const _DashboardData({
    required this.schedule,
    required this.completed,
    required this.cityName,
  });

  int get score => completed.fold(
        0,
        (total, prayer) => total + prayer.points,
      );
}

class _SalahDashboardScreenState
    extends State<SalahDashboardScreen> {
  static const forest = Color(0xFF123C32);
  static const emerald = Color(0xFF16845B);
  static const gold = Color(0xFFD9AD59);
  static const cream = Color(0xFFFFF8E9);

  final _prayerService = PrayerTimeService();
  final _attendanceService = AttendanceService();

  late Future<_DashboardData> _dashboardFuture;

  SalahPrayer? _busyPrayer;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _loadDashboard();
  }

  Future<_DashboardData> _loadDashboard() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.isAnonymous) {
      throw StateError('Please sign in with Google.');
    }

    final profileDocument = await FirebaseFirestore.instance
        .collection('user_accounts')
        .doc(user.uid)
        .collection('profiles')
        .doc(widget.profileCode)
        .get();

    if (!profileDocument.exists) {
      throw StateError('Family profile was not found.');
    }

    final profileData = profileDocument.data() ?? {};
    final rawSettings = profileData['settings'];

    final settings = rawSettings is Map
        ? Map<String, dynamic>.from(rawSettings)
        : <String, dynamic>{};

    final schedule = _prayerService.calculateToday(settings);

    final completed = await _attendanceService.loadCompleted(
      widget.profileCode,
      schedule.dateKey,
    );

    return _DashboardData(
      schedule: schedule,
      completed: completed,
      cityName: settings['cityName']?.toString() ?? 'Lahore',
    );
  }

  void _refresh() {
    setState(() {
      _dashboardFuture = _loadDashboard();
    });
  }

  Future<void> _togglePrayer(
    SalahPrayer prayer,
    SalahPrayerTimes schedule,
  ) async {
    if (_busyPrayer != null) return;

    setState(() => _busyPrayer = prayer);

    try {
      final result = await _attendanceService.togglePrayer(
        profileCode: widget.profileCode,
        prayer: prayer,
        schedule: schedule,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.completed
                ? '${prayer.title} completed! +${prayer.points} points'
                : '${prayer.title} attendance updated.',
          ),
        ),
      );

      setState(() {
        _dashboardFuture = _loadDashboard();
        _busyPrayer = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _busyPrayer = null);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  String _formatTime(BuildContext context, DateTime dateTime) {
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(dateTime),
    );
  }

  (DateTime, DateTime) _window(
    SalahPrayer prayer,
    SalahPrayerTimes schedule,
  ) {
    switch (prayer) {
      case SalahPrayer.fajr:
        return (schedule.fajr, schedule.sunrise);

      case SalahPrayer.zuhr:
      case SalahPrayer.asr:
        return (schedule.zuhr, schedule.maghrib);

      case SalahPrayer.maghrib:
      case SalahPrayer.isha:
        return (schedule.maghrib, schedule.ishaEnd);
    }
  }

  Widget _prayerTile(
    BuildContext context,
    SalahPrayer prayer,
    _DashboardData data,
  ) {
    final schedule = data.schedule;
    final completed = data.completed.contains(prayer);
    final available =
        _attendanceService.canMarkNow(prayer, schedule);

    final range = _window(prayer, schedule);

    final String status = completed
        ? 'Completed'
        : available
            ? 'Attendance window is open'
            : schedule.now.isBefore(range.$1)
                ? 'Available at ${_formatTime(context, range.$1)}'
                : 'Attendance window closed';

    final isBusy = _busyPrayer == prayer;

    final IconData icon = switch (prayer) {
      SalahPrayer.fajr => Icons.wb_twilight,
      SalahPrayer.zuhr => Icons.wb_sunny_outlined,
      SalahPrayer.asr => Icons.sunny,
      SalahPrayer.maghrib => Icons.wb_sunny,
      SalahPrayer.isha => Icons.nightlight_round,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: completed ? emerald : Colors.black12,
          width: completed ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: forest,
            child: Icon(icon, color: gold),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prayer.title,
                  style: const TextStyle(
                    color: forest,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status,
                  style: TextStyle(
                    color: completed ? emerald : Colors.black54,
                    fontSize: 11,
                  ),
                ),
                Text(
                  '${prayer.points} points',
                  style: const TextStyle(
                    color: Colors.black45,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatTime(context, schedule.timeFor(prayer)),
                style: const TextStyle(
                  color: forest,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: available && !isBusy
                    ? () => _togglePrayer(prayer, schedule)
                    : null,
                icon: isBusy
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        completed
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                        color: completed ? emerald : Colors.black38,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  SalahPrayer? _nextPrayer(SalahPrayerTimes schedule) {
    for (final prayer in SalahPrayer.values) {
      if (schedule.timeFor(prayer).isAfter(schedule.now)) {
        return prayer;
      }
    }
    return null;
  }

  Widget _buildDashboard(_DashboardData data) {
    final next = _nextPrayer(data.schedule);

    return RefreshIndicator(
      onRefresh: () async => _refresh(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Assalamu Alaikum,',
            style: TextStyle(
              color: forest.withValues(alpha: 0.7),
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.profileName,
            style: const TextStyle(
              color: forest,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: emerald,
                size: 17,
              ),
              const SizedBox(width: 4),
              Text(
                data.cityName,
                style: const TextStyle(color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [forest, emerald],
              ),
              borderRadius: BorderRadius.circular(23),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Today's Salah Progress",
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${data.score}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 43,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        ' / 100',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ],
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: data.score / 100,
                    minHeight: 9,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation(gold),
                  ),
                ),
                const SizedBox(height: 13),
                Text(
                  '${data.completed.length} of 5 prayers completed',
                  style: const TextStyle(color: Colors.white),
                ),
                if (data.score == 100) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'MashaAllah! All five prayers completed!',
                    style: TextStyle(
                      color: gold,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 19),
          if (next != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.access_time, color: emerald),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Next prayer: ${next.title}',
                      style: const TextStyle(
                        color: forest,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    _formatTime(
                      context,
                      data.schedule.timeFor(next),
                    ),
                    style: const TextStyle(
                      color: emerald,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 23),
          const Text(
            'Your Five Daily Prayers',
            style: TextStyle(
              color: forest,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          ...SalahPrayer.values.map(
            (prayer) => _prayerTile(context, prayer, data),
          ),
          const SizedBox(height: 20),
          const Text(
            'Your attendance is saved to your private Firebase account.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black45,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 25),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: forest,
        foregroundColor: Colors.white,
        title: const Text('Rijal al-Fajr'),
        actions: [
          IconButton(
            tooltip: 'Holy Quran',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const QuranReaderScreen(),
                ),
              );
            },
            icon: const Icon(Icons.menu_book),
          ),
          PopupMenuButton<String>(
            tooltip: 'More sections',
            icon: const Icon(Icons.apps),
            onSelected: (value) {
              Widget destination;

              switch (value) {
                case 'calendar':
                  destination = CalendarScreen(
                    profileCode: widget.profileCode,
                  );
                  break;

                case 'progress':
                  destination = ProgressScreen(
                    profileCode: widget.profileCode,
                  );
                  break;

                case 'ramadan':
                  destination = RamadanScreen(
                    profileCode: widget.profileCode,
                  );
                  break;

                default:
                  return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => destination,
                ),
              );
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'calendar',
                child: Text('Prayer Calendar'),
              ),
              PopupMenuItem(
                value: 'progress',
                child: Text('Progress Analytics'),
              ),
              PopupMenuItem(
                value: 'ramadan',
                child: Text('Ramadan'),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<_DashboardData>(
        future: _dashboardFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: emerald,
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off,
                      color: forest,
                      size: 50,
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'Could not load your Salah dashboard.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _refresh,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: Text('No dashboard data found.'),
            );
          }

          return _buildDashboard(snapshot.data!);
        },
      ),
    );
  }
}
